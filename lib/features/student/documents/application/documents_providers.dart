import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/documents.dart';
import '../domain/documents_repository.dart';
import 'documents_repository_provider.dart';

export 'documents_repository_provider.dart';

/// Открытие ссылки в другом приложении (eGov mobile); в тестах подменяется.
final externalLinkProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// «Ждут вашей подписи» и все документы.
class DocumentsOverview {
  const DocumentsOverview({required this.waiting, required this.others});
  final List<UtsDocument> waiting;
  final List<UtsDocument> others;
  bool get isEmpty => waiting.isEmpty && others.isEmpty;
}

final documentsProvider = FutureProvider.autoDispose<DocumentsOverview>((
  ref,
) async {
  final repository = ref.watch(documentsRepositoryProvider);
  final pending = await _allPages(repository, 'pending');
  final all = await _allPages(repository, 'all');
  final waiting = {for (final d in pending) d.id};
  return DocumentsOverview(
    waiting: pending,
    others: [
      for (final d in all)
        if (!waiting.contains(d.id)) d,
    ],
  );
}, retry: (_, _) => null);

/// Сервер отдаёт по 20 документов. Предел страниц — защита от бесконечного цикла.
Future<List<UtsDocument>> _allPages(
  DocumentsRepository repository,
  String scope,
) async {
  const maxPages = 10;
  final items = <String, UtsDocument>{};
  for (var page = 1; page <= maxPages; page++) {
    final next = await repository.list(scope: scope, page: page);
    for (final document in next.items) {
      items[document.id] = document;
    }
    if (next.items.isEmpty || items.length >= next.total) break;
  }
  return items.values.toList();
}

final documentProvider = FutureProvider.autoDispose.family<UtsDocument, String>(
  (ref, id) => ref.watch(documentsRepositoryProvider).get(id),
  retry: (_, _) => null,
);

final documentCatalogProvider =
    FutureProvider.autoDispose<List<DocumentTemplate>>(
      (ref) => ref.watch(documentsRepositoryProvider).catalog(),
      retry: (_, _) => null,
    );

final templateFormProvider = FutureProvider.autoDispose
    .family<TemplateForm, String>(
      (ref, id) => ref.watch(documentsRepositoryProvider).form(id),
      retry: (_, _) => null,
    );

final ecpStateProvider = FutureProvider.autoDispose<EcpState>(
  (ref) => ref.watch(documentsRepositoryProvider).ecpState(),
  retry: (_, _) => null,
);

/// Операция подписи: ключ — id документа, а для привязки ЭЦП — пустая строка.
///
/// Не `autoDispose`: пока операция жива, новую не создаём (сервер ограничивает
/// число попыток), даже если пользователь закрыл экран и открыл снова.
final signingProvider =
    NotifierProvider.family<SigningController, SigningProgress, String>(
      SigningController.new,
    );

class SigningProgress {
  const SigningProgress({this.session, this.starting = false, this.failure});

  final SigningSession? session;
  final bool starting;
  final DocumentFailure? failure;

  bool get isActive => session != null && !session!.state.isFinal;
}

class SigningController extends Notifier<SigningProgress> {
  SigningController(this.documentId);

  /// Пустая строка — привязка ЭЦП.
  final String documentId;

  static const pollEvery = Duration(seconds: 2);

  /// Сколько ещё спрашивать после срока операции, если сервер не отвечает.
  static const _grace = Duration(minutes: 1);

  Timer? _timer;
  bool _polling = false;

  String? get _document => documentId.isEmpty ? null : documentId;

  @override
  SigningProgress build() {
    ref.onDispose(_stop);
    return const SigningProgress();
  }

  /// Начинает операцию (или оставляет уже идущую) и открывает eGov mobile.
  Future<void> start() async {
    if (state.starting) return;
    if (!state.isActive) {
      _stop();
      state = const SigningProgress(starting: true);
      try {
        final session = await ref
            .read(documentsRepositoryProvider)
            .startSigning(documentId: _document);
        if (!ref.mounted) return;
        state = SigningProgress(session: session);
        _timer = Timer.periodic(pollEvery, (_) => unawaited(check()));
      } on DocumentFailure catch (failure) {
        if (ref.mounted) state = SigningProgress(failure: failure);
        return;
      }
    }
    await openEgov(state.session?.mobileLink);
  }

  /// Только `https`: ссылку отдаёт сервер, но открываем мы её вне приложения.
  Future<bool> openEgov(String? link) async {
    final uri = link == null ? null : Uri.tryParse(link);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    try {
      return await ref.read(externalLinkProvider)(uri);
    } catch (_) {
      return false;
    }
  }

  /// Спрашивает состояние; при возврате в приложение вызывается сразу.
  Future<void> check() async {
    final session = state.session;
    if (_polling || session == null || session.state.isFinal) return;
    _polling = true;
    try {
      final next = await ref
          .read(documentsRepositoryProvider)
          .signingState(session.id, documentId: _document);
      if (!ref.mounted || state.session?.id != session.id) return;
      final updated = session.updatedWith(next);
      state = SigningProgress(session: updated);
      if (updated.state.isFinal) _finish();
    } on DocumentFailure catch (failure) {
      if (!ref.mounted || state.session?.id != session.id) return;
      // The operation is gone (for example the server restarted): start over.
      if (failure.kind == DocumentFailureKind.notFound) {
        _stop();
        state = SigningProgress(failure: failure);
        _finish();
      }
      // Otherwise (no network and so on) the next tick asks again, but not after
      // the operation itself has run out.
      else if (session.expiresAt case final expiresAt?
          when DateTime.now().isAfter(expiresAt.add(_grace))) {
        state = SigningProgress(
          session: session.updatedWith(
            SigningSession(id: session.id, state: SigningState.expired),
          ),
        );
        _finish();
      }
    } finally {
      _polling = false;
    }
  }

  void _finish() {
    _stop();
    ref.invalidate(documentsProvider);
    if (_document case final id?) {
      ref.invalidate(documentProvider(id));
    } else {
      ref.invalidate(ecpStateProvider);
    }
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }
}
