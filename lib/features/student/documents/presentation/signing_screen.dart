import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../application/signing_controller.dart';
import '../domain/document_models.dart';
import '../domain/documents_failure.dart';
import 'documents_labels.dart';
import 'widgets/document_elements.dart';

/// Открывает ссылку в другом приложении. Отдельно, чтобы подменять в тестах.
final signingLinkLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Подпись документа или привязка ЭЦП (`documentId == null`) через eGov mobile.
///
/// Закрывается с `true`, когда подпись засчитана. Ключ и пароль ЭЦП приложение
/// не спрашивает и не видит.
class SigningScreen extends ConsumerStatefulWidget {
  const SigningScreen({super.key, this.documentId, this.title = ''});

  final String? documentId;
  final String title;

  @override
  ConsumerState<SigningScreen> createState() => _SigningScreenState();
}

class _SigningScreenState extends ConsumerState<SigningScreen>
    with WidgetsBindingObserver {
  static const _pollEvery = Duration(seconds: 2);
  static const _pauseAfterLimit = Duration(seconds: 60);

  SigningOperation? _operation;
  Uint8List? _qr;
  Object? _error;
  Timer? _timer;
  bool _preparing = true;
  bool _consent = false;
  bool _starting = false;
  bool _polling = false;
  bool _offline = false;
  bool _linkFailed = false;

  bool get _binding => widget.documentId == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_prepare());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    // Студент вернулся из eGov mobile: спросить сразу.
    if (state == AppLifecycleState.resumed) unawaited(_poll());
  }

  /// Продолжает начатую операцию, а чужую живую проверяет.
  Future<void> _prepare() async {
    final session = await ref.read(signingProvider.future);
    if (!mounted) return;
    if (session != null) {
      if (session.documentId == widget.documentId) {
        _accept(session.operation);
        await _poll();
      } else {
        try {
          await ref.read(signingProvider.notifier).poll();
        } catch (_) {
          // Состояние неизвестно: считаем её живой.
        }
      }
    }
    if (mounted) setState(() => _preparing = false);
  }

  void _accept(SigningOperation operation) {
    final image = operation.image;
    if (_qr == null && image != null) {
      try {
        _qr = base64Decode(image.split(',').last.trim());
      } on FormatException {
        // Остаются ссылки.
      }
    }
    _operation = operation;
  }

  void _schedule([Duration delay = _pollEvery]) {
    _timer?.cancel();
    final operation = _operation;
    if (!mounted || operation == null || operation.status.isFinished) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    _timer = Timer(delay, () => unawaited(_poll()));
  }

  Future<void> _poll() async {
    final current = _operation;
    if (_polling || current == null || current.status.isFinished) return;
    _polling = true;
    var delay = _pollEvery;
    try {
      final next = await ref.read(signingProvider.notifier).poll();
      if (!mounted) return;
      setState(() {
        _offline = false;
        // Записи уже нет: операция закончилась без этого экрана.
        _accept(
          next ??
              SigningOperation(id: current.id, status: SigningStatus.expired),
        );
      });
      if (_operation!.status == SigningStatus.signed) _finish();
    } catch (error) {
      if (!mounted) return;
      if (documentsFailureKind(error) == DocumentsFailureKind.rateLimited) {
        delay = _pauseAfterLimit;
      } else {
        setState(() => _offline = true);
      }
    } finally {
      _polling = false;
      _schedule(delay);
    }
  }

  void _finish() {
    final route = ModalRoute.of(context);
    if (route?.isCurrent != true) return;
    if (!_binding) {
      showDocumentsMessage(context, context.l10n.documentsSigningSigned);
    }
    Navigator.of(context).pop(true);
  }

  Future<void> _start() async {
    if (_starting) return;
    setState(() {
      _starting = true;
      _error = null;
      _qr = null;
      _linkFailed = false;
      _offline = false;
    });
    try {
      final operation = await ref
          .read(signingProvider.notifier)
          .begin(documentId: widget.documentId, title: widget.title);
      if (!mounted) return;
      setState(() => _accept(operation));
      if (operation.status == SigningStatus.signed) return _finish();
      _schedule();
      if (operation.mobileLink case final link?) await _open(link);
    } on SigningBusy {
      // Экран сам предложит вернуться к начатой подписи.
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
      if (error is DocumentsFailure &&
          error.isStale &&
          widget.documentId != null) {
        ref.invalidate(documentProvider(widget.documentId!));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _open(String link) async {
    var opened = false;
    try {
      final uri = Uri.tryParse(link);
      // Ссылку прислал сервер, но открывается она вне приложения.
      opened =
          uri != null &&
          uri.isScheme('https') &&
          uri.host.isNotEmpty &&
          await ref.read(signingLinkLauncherProvider)(uri);
    } catch (_) {
      // Приложения нет: остаётся QR.
    }
    if (mounted) setState(() => _linkFailed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final session = ref.watch(signingProvider).value;
    final operation = _operation;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(_binding ? l.documentsBindingTitle : l.documentsSigningTitle),
      ),
      body: _preparing
          ? const AppStateView.loading(compact: false)
          : ListView(
              padding: documentsPagePadding(context),
              children: [
                if (widget.title.isNotEmpty)
                  DocumentsHero(
                    icon: Icons.description_outlined,
                    title: widget.title,
                  ),
                if (operation != null)
                  ...operation.status.isFinished
                      ? _result(operation)
                      : _active(operation)
                else if (session != null &&
                    session.documentId != widget.documentId)
                  ..._busy(session)
                else
                  ..._agreement(),
              ],
            ),
    );
  }

  List<Widget> _busy(SigningSession session) {
    final l = context.l10n;
    return [
      AppStateView(
        key: const Key('documents-signing-busy'),
        icon: Icons.pending_actions_outlined,
        title: l.documentsSigningBusy,
        description: session.documentId == null
            ? l.documentsBindingTitle
            : session.title,
        actionLabel: l.documentsSigningContinue,
        onAction: () => Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(
            builder: (_) => SigningScreen(
              documentId: session.documentId,
              title: session.title,
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _agreement() {
    final l = context.l10n;
    final owner = _binding ? null : ref.watch(ecpStateProvider).value?.ownerName;
    return [
      if (_error case final error?)
        DocumentsNotice(title: documentsErrorText(l, error), isError: true),
      StudentGlassCard(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (owner != null)
                    _Line(
                      Icons.person_outline,
                      l.documentsSigningOwner(owner),
                    ),
                  if (!_binding)
                    _Line(Icons.gavel_outlined, l.documentsSigningReal),
                  _Line(
                    Icons.visibility_outlined,
                    _binding ? l.documentsBindingSees : l.documentsSigningSees,
                  ),
                ],
              ),
            ),
            CheckboxListTile(
              key: const Key('documents-signing-consent'),
              contentPadding: const EdgeInsets.fromLTRB(6, 0, 14, 6),
              value: _consent,
              onChanged: _starting
                  ? null
                  : (value) => setState(() => _consent = value ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primary,
              title: Text(l.documentsSigningConsent),
            ),
          ],
        ),
      ),
      DocumentsButton(
        key: const Key('documents-signing-start'),
        label: l.documentsOpenEgov,
        icon: Icons.open_in_new,
        busy: _starting,
        onPressed: _consent ? _start : null,
      ),
    ];
  }

  List<Widget> _active(SigningOperation operation) {
    final l = context.l10n;
    final scanned = operation.status == SigningStatus.scanned;
    final expires = operation.expiresAt;
    final qr = _qr;
    return [
      StudentGlassCard(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              DocumentsIconTile(
                scanned ? Icons.phonelink_ring_outlined : Icons.draw_outlined,
                size: 64,
              ),
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Text(
                  scanned
                      ? l.documentsSigningScanned
                      : l.documentsSigningWaiting,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (expires != null)
                Text(
                  l.documentsUntil(documentsMoment(context, ref, expires)),
                  textAlign: TextAlign.center,
                  style: documentsSecondaryStyle,
                ),
              Text(
                _offline ? l.documentsSigningOffline : l.documentsSigningLater,
                textAlign: TextAlign.center,
                style: _offline
                    ? documentsSecondaryStyle.copyWith(
                        color: AppColors.warningText,
                      )
                    : documentsSecondaryStyle,
              ),
            ],
          ),
        ),
      ),
      if (_linkFailed)
        DocumentsNotice(
          title: qr == null
              ? l.documentsSigningLinkFailed
              : l.documentsSigningOpenFailed,
        ),
      if (operation.mobileLink case final link?)
        DocumentsButton(
          label: l.documentsOpenEgov,
          icon: Icons.open_in_new,
          onPressed: () => _open(link),
        ),
      if (operation.businessLink case final link?)
        DocumentsButton(
          label: l.documentsOpenEgovBusiness,
          primary: false,
          onPressed: () => _open(link),
        ),
      if (qr != null)
        StudentGlassCard(
          child: ExpansionTile(
            // Приложение не открылось: QR нужен сразу.
            key: ValueKey('documents-qr-$_linkFailed'),
            initiallyExpanded: _linkFailed || operation.mobileLink == null,
            shape: const Border(),
            leading: const DocumentsIconTile(Icons.qr_code_2),
            title: Text(l.documentsSigningQr),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(12),
                constraints: const BoxConstraints(maxWidth: 280),
                child: Image.memory(
                  qr,
                  semanticLabel: l.documentsSigningQr,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _result(SigningOperation operation) {
    final l = context.l10n;
    final signed = operation.status == SigningStatus.signed;
    return [
      AppStateView(
        key: Key('documents-signing-${operation.status.name}'),
        tone: signed ? AppStateTone.success : AppStateTone.error,
        icon: switch (operation.status) {
          SigningStatus.signed => Icons.check_circle_outline,
          SigningStatus.expired => Icons.timer_off_outlined,
          _ => Icons.cancel_outlined,
        },
        title: switch (operation.status) {
          SigningStatus.signed =>
            _binding ? l.documentsBindingSigned : l.documentsSigningSigned,
          SigningStatus.cancelled => l.documentsSigningCancelled,
          SigningStatus.expired => l.documentsSigningExpired,
          _ => l.documentsSigningFailed,
        },
        // Причину сервер присылает по-русски, её показываем как есть.
        description: operation.error,
        actionLabel: signed ? l.attendanceDone : l.documentsSigningAgain,
        onAction: signed
            ? () => Navigator.of(context).pop(true)
            // Согласие берётся на каждую подпись заново.
            : () => setState(() {
                _operation = null;
                _qr = null;
                _consent = false;
                _error = null;
                _linkFailed = false;
              }),
      ),
    ];
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        DocumentsIconTile(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(height: 1.35, color: AppColors.text),
          ),
        ),
      ],
    ),
  );
}
