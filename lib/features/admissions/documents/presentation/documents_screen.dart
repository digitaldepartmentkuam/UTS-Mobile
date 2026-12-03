import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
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
    final documents = const AdmissionDocumentCatalog().documents(
      level,
      Localizations.localeOf(context).languageCode,
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        title: Text(l10n.applicationDocumentsTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<EducationLevel>(
                    key: ValueKey(level),
                    initialValue: level,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.catalogLevel,
                      prefixIcon: const Icon(Icons.school_outlined, color: AppColors.primary),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: .62),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [
                      DropdownMenuItem(value: EducationLevel.bachelor, child: Text(l10n.levelBachelor)),
                      DropdownMenuItem(value: EducationLevel.master, child: Text(l10n.levelMaster)),
                      DropdownMenuItem(value: EducationLevel.doctorate, child: Text(l10n.levelDoctorate)),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(documentChecklistLevelProvider.notifier).change(value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  _Notice(text: l10n.documentsActualityWarning),
                  const SizedBox(height: 16),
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
                    StudentGlassCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(document.title),
                        subtitle: Text(_details(document, l10n)),
                        trailing: IconButton(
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
  Widget build(BuildContext context) => StudentGlassCard(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}
