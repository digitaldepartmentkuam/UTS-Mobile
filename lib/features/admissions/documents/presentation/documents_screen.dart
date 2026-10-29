import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/documents/application/document_checklist_provider.dart';
import 'package:flutter_application_1/features/admissions/documents/data/admission_document_catalog.dart';
import 'package:flutter_application_1/features/admissions/documents/domain/admission_document.dart';

import 'official_pdf_screen.dart';

class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final level = ref.watch(documentChecklistLevelProvider);
    final checked = ref.watch(documentChecklistProvider).value ?? <String>{};
    final documents = const AdmissionDocumentCatalog().documents(
      level,
      Localizations.localeOf(context).languageCode,
    );
    final prepared = documents.where((d) => checked.contains(d.id)).length;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.documentsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<EducationLevel>(
                    segments: [
                      ButtonSegment(
                        value: EducationLevel.bachelor,
                        label: Text(l10n.levelBachelor),
                      ),
                      ButtonSegment(
                        value: EducationLevel.master,
                        label: Text(l10n.levelMaster),
                      ),
                      ButtonSegment(
                        value: EducationLevel.doctorate,
                        label: Text(l10n.levelDoctorate),
                      ),
                    ],
                    selected: {level},
                    onSelectionChanged: (value) => ref
                        .read(documentChecklistLevelProvider.notifier)
                        .change(value.first),
                  ),
                  const SizedBox(height: 16),
                  _Notice(text: l10n.documentsActualityWarning),
                  const SizedBox(height: 16),
                  Text(
                    l10n.documentsProgress(prepared, documents.length),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: prepared / documents.length),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => OfficialPdfScreen(
                          url: AdmissionDocumentCatalog.sources[level]!,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l10n.documentsOpenOriginal),
                  ),
                  const SizedBox(height: 16),
                  for (final document in documents)
                    Card(
                      child: CheckboxListTile(
                        value: checked.contains(document.id),
                        onChanged: (value) => ref
                            .read(documentChecklistProvider.notifier)
                            .toggle(document.id, value ?? false),
                        title: Text(document.title),
                        subtitle: Text(_details(document, l10n)),
                        secondary: IconButton(
                          tooltip: l10n.documentsDetails,
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text(document.title),
                              content: Text(
                                '${document.description}\n\n${_details(document, l10n)}',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text(l10n.calendarClose),
                                ),
                              ],
                            ),
                          ),
                          icon: const Icon(Icons.info_outline),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _details(AdmissionDocument document, AppLocalizations l10n) {
    final requirement = switch (document.requirementType) {
      DocumentRequirementType.required => l10n.requirementRequired,
      DocumentRequirementType.conditional => l10n.requirementConditional,
      DocumentRequirementType.unspecified => l10n.requirementUnspecified,
    };
    final format = document.originalRequired
        ? l10n.documentsOriginalRequired
        : document.copiesCount > 0
        ? l10n.documentsCopies(document.copiesCount)
        : l10n.documentsSeeOriginal;
    return '$requirement · $format';
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}
