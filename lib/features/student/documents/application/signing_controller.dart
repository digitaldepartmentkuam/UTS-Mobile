import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/document_models.dart';
import '../domain/documents_failure.dart';
import 'documents_providers.dart';

/// Начатая подпись этой учётной записи, `null` — ничего не начато.
///
/// Операция записывается на устройство: после закрытия приложения она
/// продолжается. Пока она жива, вторая не начинается.
final signingProvider =
    AsyncNotifierProvider<SigningController, SigningSession?>(
      SigningController.new,
      retry: (_, _) => null,
    );

class SigningController extends AsyncNotifier<SigningSession?> {
  Future<SigningOperation>? _starting;
  Future<SigningOperation?>? _polling;

  @override
  Future<SigningSession?> build() async {
    final account = ref.read(documentsAccountProvider)();
    if (account == null) return null;
    try {
      return await ref.watch(signingSessionStoreProvider).read(account);
    } catch (error) {
      debugPrint('DOCUMENTS: signing store read failed: ${error.runtimeType}');
      return null;
    }
  }

  /// Начинает подпись документа или, при `documentId == null`, привязку ЭЦП.
  ///
  /// Живую операцию той же цели продолжает; если жива другая, бросает
  /// [SigningBusy]. Если узнать её состояние не удалось, новая не начинается.
  Future<SigningOperation> begin({String? documentId, String title = ''}) =>
      _starting ??= _begin(
        documentId,
        title,
      ).whenComplete(() => _starting = null);

  Future<SigningOperation> _begin(String? documentId, String title) async {
    final active = await future;
    if (active != null) {
      final operation = await poll();
      if (operation != null) {
        final same = active.documentId == documentId;
        if (!operation.status.isFinished) {
          if (same) return operation;
          throw const SigningBusy();
        }
        if (same && operation.status == SigningStatus.signed) return operation;
      }
    }
    // Всё берётся до запроса: за это время студент может выйти.
    final account = ref.read(documentsAccountProvider)();
    final store = ref.read(signingSessionStoreProvider);
    final operation = await ref
        .read(documentsRepositoryProvider)
        .startSigning(documentId);
    if (operation.status.isFinished) {
      if (ref.mounted) _refresh(documentId);
      return operation;
    }
    final session = SigningSession(
      documentId: documentId,
      title: title,
      operation: operation,
    );
    if (account != null) {
      await _store(() => store.write(account, session));
    }
    if (ref.mounted) state = AsyncData(session);
    return operation;
  }

  /// Спрашивает состояние. `null` — начатой операции нет.
  Future<SigningOperation?> poll() =>
      _polling ??= _poll().whenComplete(() => _polling = null);

  Future<SigningOperation?> _poll() async {
    final session = state.value;
    if (session == null) return null;
    final account = ref.read(documentsAccountProvider)();
    final store = ref.read(signingSessionStoreProvider);
    SigningOperation next;
    try {
      next = await ref
          .read(documentsRepositoryProvider)
          .fetchSigning(session.documentId, session.operation.id);
    } on DocumentsFailure catch (failure) {
      if (failure.kind != DocumentsFailureKind.operationNotFound &&
          failure.kind != DocumentsFailureKind.notFound) {
        rethrow;
      }
      // Операции больше нет: можно начать заново.
      next = SigningOperation(
        id: session.operation.id,
        status: SigningStatus.expired,
      );
    }
    final updated = session.withOperation(next);
    if (next.status.isFinished) {
      if (account != null) await _store(() => store.clear(account));
      if (ref.mounted) {
        state = const AsyncData(null);
        _refresh(session.documentId);
      }
    } else if (ref.mounted) {
      state = AsyncData(updated);
    }
    return updated.operation;
  }

  /// После подписи документ и числа перечитываются с сервера.
  void _refresh(String? documentId) {
    if (documentId == null) {
      ref.invalidate(ecpStateProvider);
    } else {
      ref.invalidate(documentProvider(documentId));
      ref.invalidate(documentSectionProvider);
      ref.invalidate(documentsSummaryProvider);
    }
  }

  Future<void> _store(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      // Подпись продолжается и без записи, пока приложение открыто.
      debugPrint('DOCUMENTS: signing store failed: ${error.runtimeType}');
    }
  }
}
