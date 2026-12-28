import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../domain/documents.dart';
import 'document_ui.dart';

/// Подпись ЭЦП через eGov mobile. Если ЭЦП ещё не привязана к учётной записи,
/// сначала идёт привязка теми же шагами.
class SigningScreen extends ConsumerStatefulWidget {
  const SigningScreen({super.key, required this.documentId});
  final String documentId;

  @override
  ConsumerState<SigningScreen> createState() => _SigningScreenState();
}

class _SigningScreenState extends ConsumerState<SigningScreen> {
  late final AppLifecycleListener _lifecycle;

  /// К чему дано согласие: к привязке ЭЦП или к подписи документа. Согласие на
  /// одно не переносится на другое.
  String? _agreedTo;

  @override
  void initState() {
    super.initState();
    // Polling pauses in the background: ask at once on return from eGov mobile.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(
          ref.read(signingProvider(widget.documentId).notifier).check(),
        );
        unawaited(ref.read(signingProvider('').notifier).check());
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ecp = ref.watch(ecpStateProvider);
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l.docSign)),
      body: ecp.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => documentError(
          context,
          error,
          onRetry: () => ref.invalidate(ecpStateProvider),
        ),
        data: _content,
      ),
    );
  }

  Widget _content(EcpState ecp) {
    final l = context.l10n;
    if (!ecp.enabled) {
      return AppStateView(
        compact: false,
        icon: Icons.lock_outline,
        title: l.docEcpDisabled,
      );
    }
    if (ecp.binding == EcpBindingState.pending) {
      return AppStateView(
        compact: false,
        icon: Icons.hourglass_empty,
        title: l.docBindPending,
        description: ecp.text,
        actionLabel: l.retry,
        onAction: () => ref.invalidate(ecpStateProvider),
      );
    }
    final binding = ecp.binding != EcpBindingState.confirmed;
    final key = binding ? '' : widget.documentId;
    final progress = ref.watch(signingProvider(key));
    final controller = ref.read(signingProvider(key).notifier);
    final session = progress.session;
    final theme = Theme.of(context);
    final signed = !binding && session?.state == SigningState.signed;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        Text(
          binding ? l.docBindTitle : l.docSigningTitle,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(binding ? l.docBindExplain : l.docSignWarning),
        if (binding &&
            (ecp.binding == EcpBindingState.rejected ||
                ecp.binding == EcpBindingState.mismatch) &&
            ecp.text != null) ...[
          const SizedBox(height: 8),
          Text(ecp.text!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (!signed && !progress.isActive) ...[
          CheckboxListTile(
            key: const Key('signing-consent'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _agreedTo == key,
            onChanged: (value) =>
                setState(() => _agreedTo = value == true ? key : null),
            title: Text(
              binding ? l.docConsentBind : l.docConsent(ecp.ownerName ?? '—'),
            ),
          ),
          FilledButton(
            key: const Key('signing-start'),
            onPressed: _agreedTo == key && !progress.starting
                ? controller.start
                : null,
            child: Text(l.docStartEgov),
          ),
        ],
        if (progress.starting) const LinearProgressIndicator(),
        if (progress.failure != null) ...[
          const SizedBox(height: 8),
          Text(
            documentErrorText(context, progress.failure),
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        if (session != null) ..._session(session, controller, binding),
        if (signed)
          FilledButton(
            key: const Key('signing-done'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.docDone),
          ),
      ],
    );
  }

  List<Widget> _session(
    SigningSession session,
    SigningController controller,
    bool binding,
  ) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final image = _qr(session.image);
    return [
      const SizedBox(height: 16),
      Text(
        switch (session.state) {
          SigningState.waiting => l.docStateWaiting,
          SigningState.scanned => l.docStateScanned,
          SigningState.signed => l.docStateSigned,
          SigningState.cancelled => l.docStateCancelled,
          SigningState.expired => l.docStateExpired,
          SigningState.failed => session.error ?? l.docStateFailed,
        },
        key: const Key('signing-state'),
        style: theme.textTheme.titleMedium,
      ),
      if (!session.state.isFinal) ...[
        const SizedBox(height: 8),
        const LinearProgressIndicator(),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('signing-open-egov'),
          onPressed: () => controller.openEgov(session.mobileLink),
          child: Text(l.docOpenEgov),
        ),
        if (session.businessLink != null)
          TextButton(
            onPressed: () => controller.openEgov(session.businessLink),
            child: Text(l.docOpenBusiness),
          ),
        if (image != null) ...[
          const SizedBox(height: 8),
          Text(l.docScanQr, textAlign: TextAlign.center),
          Center(
            child: Image.memory(
              image,
              width: 220,
              height: 220,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ],
      ],
    ];
  }

  // One buffer per QR, so the image does not flicker on every poll.
  String? _qrSource;
  Uint8List? _qrBytes;

  Uint8List? _qr(String? base64Image) {
    if (base64Image == _qrSource) return _qrBytes;
    _qrSource = base64Image;
    try {
      _qrBytes = base64Image == null
          ? null
          : base64Decode(base64Image.split(',').last);
    } on FormatException {
      _qrBytes = null;
    }
    return _qrBytes;
  }
}
