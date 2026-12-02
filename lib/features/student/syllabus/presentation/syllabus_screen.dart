import 'package:flutter/material.dart';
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
  const SyllabusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final references = ref.watch(scheduleReferencesProvider);
    final syllabi = ref.watch(syllabusListProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F2ED),
      appBar: AppBar(
        title: Text(context.l10n.studentUiSyllabusModule),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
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
              final subject =
                  references.value?.subjects[item.subjectIdEnc] ??
                  context.l10n.studentUiSubject;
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
    final semester = item.lineSemester ?? '—';
    final credits = item.credits ?? '—';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _openSyllabus(context, item, subject),
        child: Container(
          height: 146,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .62),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: .8)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x10000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 42,
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: .11),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.menu_book_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        subject,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0x99111111),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.studentUiSemesterCredits(
                  studentSemesterName(context, semester),
                  studentCredits(context, credits),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (author.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0x9E111111),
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
