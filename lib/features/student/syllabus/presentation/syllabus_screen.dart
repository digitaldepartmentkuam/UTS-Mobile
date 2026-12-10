import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SyllabusScreen extends ConsumerWidget {
  const SyllabusScreen({super.key, this.onBack});
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final references = ref.watch(scheduleReferencesProvider);
    final syllabi = ref.watch(syllabusListProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(context.l10n.studentUiSyllabusModule),
        onBack: onBack,
      ),
      body: syllabi.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) {
          final l10n = context.l10n;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.studentUiSyllabiLoadFailed),
                  TextButton(
                    onPressed: () => ref.invalidate(syllabusListProvider),
                    child: Text(l10n.studentUiRetry),
                  ),
                ],
              ),
            ),
          );
        },
        data: (items) {
          // Лимит в 5 записей сохранён из предыдущей версии экрана.
          final visible = items.take(5).toList();
          if (visible.isEmpty) {
            return Center(child: Text(context.l10n.studentUiNoSyllabi));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            itemCount: visible.length,
            itemBuilder: (context, index) {
              final item = visible[index];
              final named = references.value?.subjects[item.subjectIdEnc]
                  ?.trim();
              final subject = named != null && named.isNotEmpty
                  ? named
                  : (item.subjectName ?? context.l10n.studentUiSubject);
              return _SyllabusListCard(item: item, subject: subject);
            },
          );
        },
      ),
    );
  }
}

class _SyllabusListCard extends StatelessWidget {
  const _SyllabusListCard({required this.item, required this.subject});

  final SyllabusListItem item;
  final String subject;

  @override
  Widget build(BuildContext context) {
    final author = item.authorNames.isEmpty ? '' : item.authorNames.first;
    final semester = item.lineSemester?.trim();
    final credits = item.credits?.trim();
    final meta = [
      if (semester != null && semester.isNotEmpty)
        studentTermName(context, semester),
      if (credits != null && credits.isNotEmpty)
        studentCredits(context, credits),
    ].join(' · ');
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _openSyllabus(context, item, subject),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  meta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (author.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Открывает силлабус выбранной дисциплины. Если у дисциплины несколько вариантов
/// (типов зачисления), сначала спрашивает пользователя, а не выбирает первый молча.
Future<void> _openSyllabus(
  BuildContext context,
  SyllabusListItem item,
  String subject,
) async {
  final versions = item.syllabi;
  if (versions.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.studentUiSyllabusNotCreated)),
    );
    return;
  }
  final version = await chooseSyllabusVersion(context, versions);
  if (version == null || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SyllabusDetailsScreen(
        syllabusId: version.syllabusIdEnc,
        subject: subject,
        enrollmentTypeId: version.enrollmentTypeIdEnc,
      ),
    ),
  );
}

/// Один вариант открывается сразу. Несколько — спрашивают тип зачисления.
Future<SyllabusVersionRef?> chooseSyllabusVersion(
  BuildContext context,
  List<SyllabusVersionRef> versions,
) {
  if (versions.isEmpty) return Future.value();
  if (versions.length == 1) return Future.value(versions.single);
  return showModalBottomSheet<SyllabusVersionRef>(
    context: context,
    showDragHandle: true,
    builder: (_) => _EnrollmentPickerSheet(versions: versions),
  );
}

class _EnrollmentPickerSheet extends StatelessWidget {
  const _EnrollmentPickerSheet({required this.versions});

  final List<SyllabusVersionRef> versions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              l10n.studentUiChooseEnrollment,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          for (final (index, version) in versions.indexed)
            ListTile(
              leading: const Icon(
                Icons.badge_outlined,
                color: AppColors.primary,
              ),
              title: Text(
                version.enrollmentTypeName ??
                    l10n.studentUiVariant(localizedNumber(context, index + 1)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => Navigator.of(context).pop(version),
            ),
        ],
      ),
    );
  }
}
