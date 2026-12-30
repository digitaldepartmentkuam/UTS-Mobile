import 'dart:async';

// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/card_list.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../application/signing_controller.dart';
import '../domain/document_models.dart';
import '../domain/documents_failure.dart';
import 'document_pdf.dart';
import 'documents_labels.dart';
import 'ecp_screen.dart';
import 'signing_screen.dart';
import 'widgets/document_elements.dart';
import 'widgets/document_reason_dialog.dart';

enum _Busy { sign, share, open, change, resubmit }

/// Документ: состояние, одно главное действие, подписанты, код и PDF.
class DocumentScreen extends ConsumerStatefulWidget {
  const DocumentScreen({
    super.key,
    required this.id,
    required this.onResubmit,
    this.signOnOpen = false,
  });

  final String id;

  /// «Подать заново» по тому же шаблону.
  final Future<void> Function(BuildContext context, String templateId)
  onResubmit;

  /// Сразу после подачи заявления вести к подписи.
  final bool signOnOpen;

  @override
  ConsumerState<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends ConsumerState<DocumentScreen>
    with WidgetsBindingObserver {
  late bool _signOnOpen = widget.signOnOpen;
  _Busy? _busy;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // За это время документ могли подписать или вернуть с отказом.
    if (state == AppLifecycleState.resumed && _busy == null) {
      ref.invalidate(documentProvider(widget.id));
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(documentProvider(widget.id));
    try {
      await ref.read(documentProvider(widget.id).future);
    } catch (_) {
      // The provider state already shows the failure.
    }
  }

  void _reloadLists() {
    ref
      ..invalidate(documentProvider(widget.id))
      ..invalidate(documentSectionProvider)
      ..invalidate(documentsSummaryProvider);
  }

  Future<void> _run(_Busy kind, Future<void> Function() action) async {
    if (_busy != null) return;
    setState(() => _busy = kind);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      showDocumentsMessage(context, documentsErrorText(context.l10n, error));
      if (error is DocumentsFailure && error.isStale) _reloadLists();
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _sign(StudentDocument document) => _run(_Busy.sign, () async {
    final navigator = Navigator.of(context);
    final session = await ref.read(signingProvider.future);
    if (session?.documentId != document.id) {
      ref.invalidate(ecpStateProvider);
      final ecp = await ref.read(ecpStateProvider.future);
      if (!mounted) return;
      if (!ecp.enabled) {
        showDocumentsMessage(context, context.l10n.documentsSignOff);
        return;
      }
      if (!ecp.canSign) {
        final bound = await navigator.push<bool>(
          MaterialPageRoute(builder: (_) => const EcpScreen(forDocument: true)),
        );
        if (bound != true || !mounted) return;
      }
    }
    if (!mounted) return;
    await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => SigningScreen(
          documentId: document.id,
          title: documentTitle(context.l10n, document),
        ),
      ),
    );
    if (mounted) _reloadLists();
  });

  Future<Uint8List> _download(StudentDocument document) {
    final repository = ref.read(documentsRepositoryProvider);
    return document.hasCard
        ? repository.downloadSigned(document.id)
        : repository.downloadOriginal(document.id);
  }

  Future<void> _open(StudentDocument document) => _run(
    _Busy.open,
    () => openDocumentPdf(
      context,
      ref,
      download: () => _download(document),
      title: documentTitle(context.l10n, document),
      fileName: document.fileName,
      // В оригинале подписей нет, отдавать его как документ нельзя.
      canShare: document.hasCard,
    ),
  );

  Future<void> _share(StudentDocument document) => _run(
    _Busy.share,
    () => shareDocumentPdf(
      context,
      ref,
      download: () => _download(document),
      fileName: document.fileName,
    ),
  );

  Future<void> _close(StudentDocument document, {required bool reject}) async {
    final l = context.l10n;
    final reason = await askDocumentReason(
      context,
      title: reject ? l.documentsRejectTitle : l.documentsWithdrawTitle,
      action: reject ? l.documentsReject : l.documentsWithdraw,
      reasonRequired: reject,
    );
    if (reason == null || !mounted) return;
    await _run(_Busy.change, () async {
      final repository = ref.read(documentsRepositoryProvider);
      if (reject) {
        await repository.reject(document.id, reason: reason);
      } else {
        await repository.withdraw(
          document.id,
          reason: reason.isEmpty ? null : reason,
        );
      }
      if (mounted) _reloadLists();
    });
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) showDocumentsMessage(context, context.l10n.documentsCodeCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(documentProvider(widget.id));
    final document = state.hasError ? null : state.value;
    if (_signOnOpen && document != null) {
      _signOnOpen = false;
      if (document.canSign) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_sign(document));
        });
      }
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(
          document?.kind == DocumentKind.certificate
              ? l.documentsGroupCertificates
              : l.documentsTitle,
        ),
        actions: [
          if (document != null && (document.canWithdraw || document.canReject))
            PopupMenuButton<bool>(
              key: const Key('documents-menu'),
              tooltip: l.documentsActions,
              enabled: _busy == null,
              icon: const Icon(Icons.more_vert),
              onSelected: (reject) => _close(document, reject: reject),
              itemBuilder: (_) => [
                if (document.canReject)
                  PopupMenuItem(value: true, child: Text(l.documentsReject)),
                if (document.canWithdraw)
                  PopupMenuItem(value: false, child: Text(l.documentsWithdraw)),
              ],
            ),
        ],
      ),
      body: state.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => DocumentsErrorView(
          error: error,
          onRetry: () => ref.invalidate(documentProvider(widget.id)),
        ),
        data: (document) => RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: documentsPagePadding(context),
            children: _content(document),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(StudentDocument document) {
    final l = context.l10n;
    final signatures = [...document.signatures]
      ..sort((a, b) => a.stepOrder.compareTo(b.stepOrder));
    return [
      _summary(document),
      ?_mainAction(document),
      if (signatures.isNotEmpty)
        DocumentsSteps(
          title: l.documentsSigners,
          done: signatures.where((item) => item.signedAt != null).length,
          steps: [
            for (final signature in signatures) _signer(document, signature),
          ],
        ),
      CardList(
        dividerIndent: DocumentsRow.textIndent,
        children: [
          if (document.code.isNotEmpty)
            DocumentsValue(
              icon: Icons.tag_rounded,
              label: l.documentsCode,
              value: document.code,
              trailing: IconButton(
                key: const Key('documents-copy-code'),
                tooltip: l.documentsCopyCode,
                color: AppColors.primary,
                icon: const Icon(Icons.copy_outlined, size: 20),
                onPressed: () => _copyCode(document.code),
              ),
            ),
          ListTile(
            key: const Key('documents-open-pdf'),
            contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
            horizontalTitleGap: 12,
            leading: const DocumentsIconTile(Icons.picture_as_pdf_outlined),
            title: Text(l.documentsOpenPdf),
            trailing: _busy == _Busy.open
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right_rounded),
            onTap: _busy == null ? () => _open(document) : null,
          ),
        ],
      ),
    ];
  }

  Widget _summary(StudentDocument document) {
    final l = context.l10n;
    final closed = document.closed;
    final closedAt = closed?.at;
    final created = document.createdAt;
    final validUntil = documentsDay(context, document.validUntil);
    return DocumentsHero(
      icon: documentKindIcon(document.kind),
      color: documentStatusColor(document),
      title: documentTitle(l, document),
      status: documentStatusLabel(l, document),
      statusKey: const Key('documents-status'),
      lines: [
        if (document.canSign &&
            document.isAuthor &&
            document.kind == DocumentKind.application)
          l.documentsNotSentYet,
        if (closed?.reason case final reason?) l.documentsClosedReason(reason),
        if (closed != null)
          [
            if (closed.byName.isNotEmpty) closed.byName,
            if (closedAt != null) documentsMoment(context, ref, closedAt),
          ].join(', '),
        if (validUntil != null && !document.isClosed)
          l.documentsValidUntil(validUntil),
        // Дата нужна, чтобы различать одинаковые заявления.
        if (created != null && closed == null)
          [
            if (!document.isAuthor && document.authorName.isNotEmpty)
              document.authorName,
            documentsMoment(context, ref, created),
          ].join(', '),
      ],
    );
  }

  /// Одно главное действие. Право на него присылает сервер.
  Widget? _mainAction(StudentDocument document) {
    final l = context.l10n;
    if (document.canSign) {
      final ecp = ref.watch(ecpStateProvider);
      if (!ecp.isLoading && ecp.value?.enabled == false) {
        return DocumentsNotice(title: l.documentsSignOff);
      }
      final resumes =
          ref.watch(signingProvider).value?.documentId == document.id;
      return DocumentsButton(
        key: const Key('documents-sign'),
        label: resumes ? l.documentsSignResume : l.documentsSign,
        icon: Icons.draw_outlined,
        busy: _busy == _Busy.sign,
        onPressed: _busy == null ? () => _sign(document) : null,
      );
    }
    if (document.hasCard) {
      return DocumentsButton(
        key: const Key('documents-share'),
        label: l.commonShare,
        icon: Icons.share_outlined,
        busy: _busy == _Busy.share,
        onPressed: _busy == null ? () => _share(document) : null,
      );
    }
    if (document.canResubmit) {
      return DocumentsButton(
        key: const Key('documents-resubmit'),
        label: l.documentsResubmit,
        icon: Icons.replay,
        busy: _busy == _Busy.resubmit,
        onPressed: _busy == null
            ? () => _run(
                _Busy.resubmit,
                () => widget.onResubmit(context, document.templateId!),
              )
            : null,
      );
    }
    return null;
  }

  DocumentsStep _signer(StudentDocument document, DocumentSignature signature) {
    final l = context.l10n;
    final signedAt = signature.signedAt;
    final now =
        signedAt == null &&
        signature.canSignNow &&
        document.status == DocumentStatus.signing;
    final name = signature.isMine ? l.documentsYou : signature.signerName;
    return DocumentsStep(
      icon: signedAt != null
          ? Icons.check_rounded
          : now
          ? Icons.draw_outlined
          : Icons.schedule_rounded,
      color: signedAt != null
          ? AppColors.success
          : now
          ? (signature.isMine ? AppColors.warning : AppColors.primary)
          : AppColors.textMuted,
      title: name.isEmpty ? signature.role : name,
      lines: [
        if (signature.role.isNotEmpty && name.isNotEmpty) signature.role,
        signedAt != null
            ? l.documentsSignedAt(documentsMoment(context, ref, signedAt))
            : now
            ? l.documentsSignerTurn
            : document.status == DocumentStatus.signing
            ? l.documentsSignerNext
            : l.documentsSignerNone,
        if (signature.ecpNameDiffers)
          signature.ecpOwner == null
              ? l.documentsEcpNameDiffers
              : '${l.documentsEcpNameDiffers}: ${signature.ecpOwner}',
      ],
    );
  }
}
