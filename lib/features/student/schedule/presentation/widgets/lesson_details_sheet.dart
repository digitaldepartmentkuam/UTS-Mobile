import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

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

import '../../domain/exam_session.dart';

void showScheduleDetails(BuildContext context, TimetableSession session) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => session is ExamSession
        ? ExamDetailsSheet(exam: session)
        : LessonDetailsSheet(session: session),
  );
}

class ExamDetailsSheet extends StatelessWidget {
  const ExamDetailsSheet({super.key, required this.exam});
  final ExamSession exam;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final location = exam.roomName?.trim() ?? '';
    return _EventDetailsSheet(
      session: exam,
      title: l.scheduleExamDetails,
      caption: examCaption(context, exam),
      subject: exam.subjectName ?? '—',
      location: location.isEmpty ? '—' : location,
      peopleTitle: l.scheduleExaminers,
      teachers: [exam.examiners.isEmpty ? '—' : exam.examiners],
      status: exam.state == TimetableSessionState.cancelled
          ? l.studentUiLessonCancelled
          : exam.changed
          ? l.scheduleExamChanged
          : null,
    );
  }
}

class LessonDetailsSheet extends ConsumerWidget {
  const LessonDetailsSheet({super.key, required this.session});
  final TimetableSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final references = ref.watch(scheduleReferencesProvider);
    final cancelled = session.state == TimetableSessionState.cancelled;
    final moved = session.state == TimetableSessionState.moved;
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
    final date = session.date;
    final startTime = parseClockTime(session.slot.startTime);
    final startsAt = DateTime(
      date.year,
      date.month,
      date.day,
      startTime?.hour ?? 0,
      startTime?.minute ?? 0,
    );
    final groups = [
      for (final group in session.groups)
        '${ScheduleReferenceLabels.group(context, group, references)}${group.isAllActive
            ? l10n.studentUiAllSubgroups
            : group.subgroupIdEnc?.isNotEmpty == true
            ? l10n.studentUiSubgroup
            : ''}',
    ];

    return _EventDetailsSheet(
      session: session,
      title: l10n.scheduleDetails,
      caption: studentLessonType(context, session.lessonType.serverValue),
      subject: subject,
      location: ScheduleReferenceLabels.location(context, session, references),
      peopleTitle: l10n.studentUiTeachers,
      teachers: teachers,
      status: cancelled
          ? l10n.studentUiLessonCancelled
          : moved
          ? l10n.studentUiLessonMoved
          : null,
      slotNumber: session.slot.number,
      extras: [
        _DetailCard(
          icon: Icons.groups_outlined,
          title: l10n.studentUiStudyGroups,
          child: groups.isEmpty
              ? Text(l10n.studentUiGroupsUnspecified)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    for (final group in groups)
                      Text(
                        group,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                  ],
                ),
        ),
        _SyllabusShortcut(subjectIdEnc: session.subjectIdEnc, subject: subject),
        _DetailCard(
          icon: Icons.how_to_reg_outlined,
          title: l10n.attendanceCheckinTitle,
          child: AttendancePanel(
            sessionId: session.idEnc,
            startsAt: startsAt,
            lesson: ScheduleReferenceLabels.checkinLesson(
              context,
              session,
              references,
            ),
          ),
        ),
      ],
    );
  }
}

class _EventDetailsSheet extends StatelessWidget {
  const _EventDetailsSheet({
    required this.session,
    required this.title,
    required this.caption,
    required this.subject,
    required this.location,
    required this.peopleTitle,
    required this.teachers,
    required this.status,
    this.slotNumber,
    this.extras = const [],
  });

  final TimetableSession session;
  final String title;
  final String caption;
  final String subject;
  final String location;
  final String peopleTitle;
  final List<String> teachers;
  final String? status;
  final int? slotNumber;
  final List<Widget> extras;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final date = session.date;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateLabel = l10n.studentLessonDetailsDate(
      DateFormat('d MMMM', locale).format(date),
      DateFormat.EEEE(locale).format(date),
    );
    final start = formatClockTime(session.slot.startTime);
    final end = formatClockTime(session.slot.endTime);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      minChildSize: .55,
      maxChildSize: .96,
      builder: (context, controller) {
        final decoration = BoxDecoration(
          color: dark ? theme.colorScheme.surface : AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        );
        final header = Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: dark ? theme.colorScheme.outline : AppColors.dragHandle,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 8, 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: dark
                            ? theme.colorScheme.onSurface
                            : AppColors.text,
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
        );
        return DecoratedBox(
          decoration: decoration,
          child: SafeArea(
            top: false,
            child: CustomScrollView(
              controller: controller,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                if (MediaQuery.orientationOf(context) == Orientation.landscape)
                  PinnedHeaderSliver(
                    child: DecoratedBox(decoration: decoration, child: header),
                  )
                else
                  SliverToBoxAdapter(child: header),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  sliver: SliverList.list(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.shadowStrong,
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              caption.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.onPrimarySecondary,
                                fontSize: 11,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              subject,
                              style: const TextStyle(
                                color: AppColors.onPrimary,
                                fontSize: 21,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dateLabel,
                              style: const TextStyle(
                                color: AppColors.onPrimarySecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (session.topic?.trim().isNotEmpty == true) ...[
                              const SizedBox(height: 6),
                              Text(
                                session.topic!,
                                style: const TextStyle(
                                  color: AppColors.onPrimarySecondary,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (status != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: LessonScheduleStatusBadge(
                              cancelled:
                                  session.state ==
                                  TimetableSessionState.cancelled,
                              label: status,
                            ),
                          ),
                        ),
                      _DetailCard(
                        icon: Icons.schedule_outlined,
                        title: l10n.studentUiLessonTimeAndPlace,
                        child: Column(
                          spacing: 5,
                          children: [
                            _DetailLine(
                              Icons.access_time_rounded,
                              '$start–$end',
                              trailing: slotNumber == null
                                  ? null
                                  : _LessonSlotBadge(number: slotNumber!),
                            ),
                            _DetailLine(Icons.place_outlined, location),
                          ],
                        ),
                      ),
                      _DetailCard(
                        icon: Icons.people_outline_rounded,
                        title: peopleTitle,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 6,
                          children: [
                            // Future rating actions belong below the matching
                            // teacher, once the schedule exposes stable IDs.
                            for (final teacher in teachers)
                              _DetailLine(
                                Icons.person_outline_rounded,
                                teacher,
                              ),
                          ],
                        ),
                      ),
                      ...extras,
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

Color _detailAccent(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark
      ? Color.lerp(AppColors.primary, theme.colorScheme.onSurface, .60)!
      : AppColors.primary;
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = _detailAccent(context);
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 7),
      color: dark
          ? theme.colorScheme.surfaceContainerHigh.withValues(alpha: .94)
          : null,
      borderColor: dark ? theme.colorScheme.outlineVariant : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 17, color: accent),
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
            const SizedBox(height: 7),
            child,
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.icon, this.text, {this.trailing});
  final IconData icon;
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: trailing == null
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center,
    children: [
      Icon(icon, size: 17, color: _detailAccent(context)),
      const SizedBox(width: 8),
      Expanded(
        flex: 2,
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      if (trailing case final badge?) ...[
        const SizedBox(width: 8),
        Flexible(
          child: Align(alignment: AlignmentDirectional.centerEnd, child: badge),
        ),
      ],
    ],
  );
}

class _LessonSlotBadge extends StatelessWidget {
  const _LessonSlotBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final accent = _detailAccent(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Text(
          context.l10n.studentUiLessonSlot(localizedNumber(context, number)),
          style: TextStyle(
            color: accent,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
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
    final theme = Theme.of(context);
    final accent = _detailAccent(context);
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
                      ? theme.brightness == Brightness.dark
                            ? theme.colorScheme.onSurfaceVariant
                            : AppColors.textMuted
                      : accent,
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
                icon: Icon(Icons.refresh_rounded, color: accent),
              )
            else if (versions.isNotEmpty)
              Icon(Icons.chevron_right_rounded, color: accent),
          ],
        ),
      ),
    );
  }
}
