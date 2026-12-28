import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../domain/documents.dart';
import 'document_ui.dart';
import 'signing_screen.dart';

/// Один документ: состояние, подписанты и доступные действия.
class DocumentScreen extends ConsumerStatefulWidget {
  const DocumentScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends ConsumerState<DocumentScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on DocumentFailure catch (failure) {
      if (mounted) {
        showDocumentMessage(context, documentErrorText(context, failure));
        // Someone may have signed or closed it meanwhile: read it again.
        ref.invalidate(documentProvider(widget.id));
      }
    } on Exception {
      if (mounted) {
        showDocumentMessage(context, documentErrorText(context, null));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(UtsDocument document, {bool signed = false}) =>
      _run(() async {
        final repository = ref.read(documentsRepositoryProvider);
        final bytes = signed
            ? await repository.signedCopy(document.id)
            : await repository.original(document.id);
        final file = await ref
            .read(documentPdfStoreProvider)
            .write('${document.id}${signed ? '-signed' : ''}', bytes);
        if (!mounted) return;
        await showDocumentPdf(context, file, document.title);
      });

  Future<void> _change(Future<UtsDocument> Function() action) => _run(() async {
    await action();
    ref.invalidate(documentProvider(widget.id));
    ref.invalidate(documentsProvider);
  });

  Future<void> _reject() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );
    if (reason == null || !mounted) return;
    await _change(
      () => ref.read(documentsRepositoryProvider).reject(widget.id, reason),
    );
  }

  Future<void> _withdraw() async {
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.docWithdraw),
        content: Text(l.docWithdrawConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.docCancel),
          ),
          FilledButton(
            key: const Key('document-withdraw-confirm'),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.docWithdraw),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _change(
      () => ref.read(documentsRepositoryProvider).withdraw(widget.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final document = ref.watch(documentProvider(widget.id));
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l.docTitle)),
      body: document.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => documentError(
          context,
          error,
          onRetry: () => ref.invalidate(documentProvider(widget.id)),
        ),
        data: _content,
      ),
    );
  }

  Widget _content(UtsDocument document) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(document.title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  documentStatusText(context, document.status),
                  key: const Key('document-status'),
                  style: theme.textTheme.titleMedium,
                ),
                if (document.closedBy != null)
                  Text(l.docClosedBy(document.closedBy!)),
                if (document.closedReason != null) Text(document.closedReason!),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: document.code));
                    if (mounted) showDocumentMessage(context, l.docCopied);
                  },
                  child: Row(
                    children: [
                      Flexible(child: Text('${l.docCode}: ${document.code}')),
                      const SizedBox(width: 8),
                      const Icon(Icons.copy, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l.docSigners, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        StudentGlassCard(
          child: Column(
            children: [
              for (final signature in document.signatures)
                ListTile(
                  leading: Icon(
                    signature.signedAt == null
                        ? Icons.radio_button_unchecked
                        : Icons.check_circle,
                  ),
                  title: Text(signature.signerName),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          signature.role,
                          signature.signedAt == null
                              ? l.docNotSigned
                              : l.docSignedAt(documentDate(signature.signedAt)),
                          if (signature.ecpOwner != null)
                            '${l.docEcp}: ${signature.ecpOwner}',
                        ].where((part) => part.isNotEmpty).join(' · '),
                      ),
                      if (signature.ecpNameDiffers)
                        Row(
                          key: const Key('signature-name-differs'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: theme.colorScheme.error,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                l.docNameDiffers,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_busy) const LinearProgressIndicator(),
        if (document.canSign)
          FilledButton.icon(
            key: const Key('document-sign'),
            onPressed: _busy
                ? null
                : () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SigningScreen(documentId: document.id),
                      ),
                    );
                    ref.invalidate(documentProvider(widget.id));
                  },
            icon: const Icon(Icons.draw_outlined),
            label: Text(l.docSign),
          ),
        OutlinedButton.icon(
          key: const Key('document-open'),
          onPressed: _busy ? null : () => _open(document),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(l.docOpenPdf),
        ),
        if (document.hasCard)
          OutlinedButton.icon(
            key: const Key('document-signed-copy'),
            onPressed: _busy ? null : () => _open(document, signed: true),
            icon: const Icon(Icons.verified_outlined),
            label: Text(l.docOpenSigned),
          ),
        if (document.canSign && !document.isAuthor)
          TextButton(
            key: const Key('document-reject'),
            onPressed: _busy ? null : _reject,
            child: Text(l.docReject),
          ),
        if (document.canWithdraw)
          TextButton(
            key: const Key('document-withdraw'),
            onPressed: _busy ? null : _withdraw,
            child: Text(l.docWithdraw),
          ),
      ],
    );
  }
}

/// Причина отказа: сервер требует от 3 до 1000 символов.
class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final reason = _reason.text.trim();
    return AlertDialog(
      title: Text(l.docReject),
      content: TextField(
        key: const Key('document-reject-reason'),
        controller: _reason,
        maxLength: 1000,
        maxLines: 3,
        decoration: InputDecoration(labelText: l.docRejectReason),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.docCancel),
        ),
        FilledButton(
          key: const Key('document-reject-confirm'),
          onPressed: reason.length < 3
              ? null
              : () => Navigator.pop(context, reason),
          child: Text(l.docReject),
        ),
      ],
    );
  }
}
