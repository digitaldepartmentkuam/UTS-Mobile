import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_panel.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

const _lessonSheetHandleColor = Color(0x38111111);
const _lessonSheetShadow = Color(0x25000000);
const _lessonSheetSecondaryText = Color(0xDDF7FBFC);
const _headerSecondaryText = Color(0xE6F7FBFC);

class LessonDetailsSheet extends ConsumerWidget {
  const LessonDetailsSheet({super.key, required this.session});
  final TimetableSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final references = ref.watch(scheduleReferencesProvider);
    final subject = ScheduleReferenceLabels.subject(
      context,
      session,
      references,
    );
    final teachers = <String>[
      ScheduleReferenceLabels.teacher(
        context,
        session.primaryTeacher,
        references,
      ),
      for (final teacher in session.teachers.where(
        (item) => item != session.primaryTeacher,
      ))
        ScheduleReferenceLabels.teacher(context, teacher, references),
    ];
    final l10n = context.l10n;
    final groups = [
      for (final group in session.groups)
        '${ScheduleReferenceLabels.group(context, group, references)}${group.isAllActive
            ? l10n.studentUiAllSubgroups
            : group.subgroupIdEnc?.isNotEmpty == true
            ? l10n.studentUiSubgroup
            : ''}',
    ];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      minChildSize: .55,
      maxChildSize: .96,
      builder: (context, controller) {
        final l10n = context.l10n;
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: CustomScrollView(
              controller: controller,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _lessonSheetHandleColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.scheduleDetails,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.studentUiClose,
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    120 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  sliver: SliverList.list(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: _lessonSheetShadow,
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              studentLessonType(
                                context,
                                session.lessonType.serverValue,
                              ).toUpperCase(),
                              style: const TextStyle(
                                color: _lessonSheetSecondaryText,
                                fontSize: 11,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 9),
                            Text(
                              subject,
                              style: const TextStyle(
                                color: AppColors.onPrimary,
                                fontSize: 21,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (session.topic?.trim().isNotEmpty == true) ...[
                              const SizedBox(height: 10),
                              Text(
                                session.topic!,
                                style: const TextStyle(
                                  color: _headerSecondaryText,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      _DetailCard(
                        icon: Icons.schedule_outlined,
                        title: l10n.studentUiDateTime,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _DetailChip(
                              Icons.event_outlined,
                              DateFormat.yMd(
                                Localizations.localeOf(context).toLanguageTag(),
                              ).format(session.date),
                            ),
                            _DetailChip(
                              Icons.access_time_rounded,
                              '${localizedTime(context, session.slot.startTime)}–${localizedTime(context, session.slot.endTime)}',
                            ),
                            if (session.slot.number != null)
                              _DetailChip(
                                Icons.format_list_numbered,
                                l10n.studentUiLessonSlot(
                                  localizedNumber(
                                    context,
                                    session.slot.number!,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      _DetailCard(
                        icon: Icons.people_outline_rounded,
                        title: l10n.studentUiTeachers,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final teacher in teachers)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline_rounded,
                                      size: 17,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        teacher,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      _DetailCard(
                        icon: Icons.place_outlined,
                        title: l10n.studentUiRoom,
                        child: Text(
                          ScheduleReferenceLabels.room(
                            context,
                            session,
                            references,
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _DetailCard(
                        icon: Icons.groups_outlined,
                        title: l10n.studentUiStudyGroups,
                        child: groups.isEmpty
                            ? Text(l10n.studentUiGroupsUnspecified)
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final group in groups)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Text(
                                        group,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                      _SyllabusShortcut(
                        subjectIdEnc: session.subjectIdEnc,
                        subject: subject,
                      ),
                      _DetailCard(
                        icon: Icons.how_to_reg_outlined,
                        title: l10n.attendanceTitle,
                        child: AttendancePanel(sessionId: session.idEnc),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.icon,
    required this.title,
    required this.child,
  });
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: AppColors.shadowSoft,
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .62),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: .88)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 19, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

class _DetailChip extends StatelessWidget {
  const _DetailChip(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _SyllabusShortcut extends ConsumerWidget {
  const _SyllabusShortcut({required this.subjectIdEnc, required this.subject});

  final String subjectIdEnc;
  final String subject;

  List<SyllabusVersionRef> _candidates(List<SyllabusListItem> items) =>
      syllabusCandidatesForSubject(items, subjectIdEnc);

  Future<void> _open(
    BuildContext context,
    List<SyllabusVersionRef> versions,
  ) async {
    final version = await chooseSyllabusVersion(context, versions);
    if (version == null || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SyllabusDetailsScreen(
          syllabusId: version.syllabusIdEnc,
          enrollmentTypeId: version.enrollmentTypeIdEnc,
          subject: subject,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syllabusListProvider);
    final loading = state.isLoading;
    final hasError = state.hasError;
    final versions =
        state.whenOrNull(data: _candidates) ?? const <SyllabusVersionRef>[];
    final l10n = context.l10n;
    final description = loading
        ? l10n.studentUiSyllabusSearching
        : hasError
        ? l10n.studentUiMaterialsLoadFailed
        : versions.isEmpty
        ? l10n.studentUiSubjectSyllabusMissing
        : versions.length > 1
        ? l10n.studentUiMultipleSyllabi
        : l10n.studentUiOpenSubjectSyllabus;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: versions.isEmpty ? null : () => _open(context, versions),
      child: _DetailCard(
        icon: Icons.menu_book_outlined,
        title: l10n.studentUiSyllabusModule,
        child: Row(
          children: [
            Expanded(
              child: Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: versions.isEmpty
                      ? AppColors.textMuted
                      : AppColors.primary,
                  fontWeight: versions.isEmpty
                      ? FontWeight.w500
                      : FontWeight.w700,
                ),
              ),
            ),
            if (loading)
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (hasError)
              IconButton(
                tooltip: l10n.studentUiRetry,
                onPressed: () => ref.invalidate(syllabusListProvider),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.primary,
                ),
              )
            else if (versions.isNotEmpty)
              const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
