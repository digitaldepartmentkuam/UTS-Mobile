import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../domain/documents.dart';
import 'document_screen.dart';
import 'document_ui.dart';

/// Каталог шаблонов: документ можно создать только из опубликованного шаблона.
class NewDocumentScreen extends ConsumerWidget {
  const NewDocumentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final catalog = ref.watch(documentCatalogProvider);
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l.docNew)),
      body: catalog.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => documentError(
          context,
          error,
          onRetry: () => ref.invalidate(documentCatalogProvider),
        ),
        data: (templates) => ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            FloatingGlassDock.clearance(context),
          ),
          children: [
            if (templates.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l.docNoTemplates, textAlign: TextAlign.center),
              ),
            for (final template in templates)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StudentGlassCard(
                  child: ListTile(
                    key: Key('template-${template.id}'),
                    title: Text(template.name),
                    subtitle: template.description == null
                        ? null
                        : Text(template.description!),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DocumentFormScreen(id: template.id),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Форма шаблона: сервер заполняет что может, студент — остальное.
class DocumentFormScreen extends ConsumerStatefulWidget {
  const DocumentFormScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<DocumentFormScreen> createState() => _DocumentFormScreenState();
}

class _DocumentFormScreenState extends ConsumerState<DocumentFormScreen> {
  /// Значение отмеченного флажка, как его ждёт сервер.
  static const _checked = 'да';

  final _values = <String, String>{};
  bool _busy = false;

  bool _complete(TemplateForm form) => form.fields
      .where((f) => f.isInput && f.required)
      .every((f) => (_values[f.name] ?? '').trim().isNotEmpty);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on DocumentFailure catch (failure) {
      if (mounted) {
        showDocumentMessage(context, documentErrorText(context, failure));
      }
    } on Exception {
      if (mounted) {
        showDocumentMessage(context, documentErrorText(context, null));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview(TemplateForm form) => _run(() async {
    final bytes = await ref
        .read(documentsRepositoryProvider)
        .preview(form.id, Map.of(_values));
    final file = await ref
        .read(documentPdfStoreProvider)
        .write('preview-${form.id}', bytes);
    if (!mounted) return;
    await showDocumentPdf(context, file, form.name);
  });

  Future<void> _send(TemplateForm form) => _run(() async {
    final document = await ref
        .read(documentsRepositoryProvider)
        .create(form.id, Map.of(_values));
    ref.invalidate(documentsProvider);
    if (!mounted) return;
    // Show the new document instead of the form; it now waits for a signature.
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => DocumentScreen(id: document.id)),
    );
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final form = ref.watch(templateFormProvider(widget.id));
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l.docNew)),
      body: form.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => documentError(
          context,
          error,
          onRetry: () => ref.invalidate(templateFormProvider(widget.id)),
        ),
        data: _content,
      ),
    );
  }

  Widget _content(TemplateForm form) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final blocked = form.problems.isNotEmpty;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        Text(form.name, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final problem in form.problems)
          Text(problem, style: TextStyle(color: theme.colorScheme.error)),
        for (final field in form.fields) _field(field),
        if (form.signers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(l.docSigners, style: theme.textTheme.titleMedium),
          for (final signer in form.signers) Text(signer),
        ],
        const SizedBox(height: 16),
        if (_busy) const LinearProgressIndicator(),
        OutlinedButton.icon(
          key: const Key('form-preview'),
          onPressed: _busy ? null : () => _preview(form),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(l.docPreview),
        ),
        FilledButton(
          key: const Key('form-send'),
          onPressed: _busy || blocked || !_complete(form)
              ? null
              : () => _send(form),
          child: Text(l.docSend),
        ),
      ],
    );
  }

  Widget _field(TemplateField field) {
    final label = field.required && field.isInput
        ? '${field.label} *'
        : field.label;
    if (!field.isInput) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(field.label),
        subtitle: Text(field.value ?? '—'),
      );
    }
    if (field.type == 'checkbox') {
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: _values[field.name] == _checked,
        onChanged: (on) => setState(
          () => on == true
              ? _values[field.name] = _checked
              : _values.remove(field.name),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: field.type == 'choice' && field.options.isNotEmpty
          ? DropdownButtonFormField<String>(
              key: Key('field-${field.name}'),
              initialValue: _values[field.name],
              isExpanded: true,
              decoration: InputDecoration(labelText: label),
              items: [
                for (final option in field.options)
                  DropdownMenuItem(value: option, child: Text(option)),
              ],
              onChanged: (value) =>
                  setState(() => _values[field.name] = value ?? ''),
            )
          : TextFormField(
              key: Key('field-${field.name}'),
              initialValue: _values[field.name],
              maxLength: 2000,
              maxLines: field.multiline ? 4 : 1,
              decoration: InputDecoration(labelText: label, counterText: ''),
              onChanged: (value) => setState(() => _values[field.name] = value),
            ),
    );
  }
}
