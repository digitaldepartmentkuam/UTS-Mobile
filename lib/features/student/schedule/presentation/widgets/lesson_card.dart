import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';

import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_qr_scanner.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/exam_session.dart';
import '../../../attendance/domain/attendance_models.dart';
import '../../../attendance/presentation/attendance_checkin_result.dart';
import '../../../attendance/presentation/attendance_labels.dart';

part 'exam_card.dart';

enum LessonCardMode { dashboard, schedule }

bool _hasConfirmedLessonCheckin(ConfirmedAttendance? attendance) =>
    (attendance?.status == AttendanceCheckinStatus.present ||
    attendance?.status == AttendanceCheckinStatus.late);

Color _lessonAccent(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark
      ? Color.lerp(AppColors.primary, theme.colorScheme.onSurface, .60)!
      : AppColors.primary;
}

class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.session,
    required this.references,
    required this.onTap,
    this.mode = LessonCardMode.dashboard,
  });

  final TimetableSession session;
  final AsyncValue<ScheduleReferences> references;
  final VoidCallback onTap;
  final LessonCardMode mode;

  @override
  Widget build(BuildContext context) {
    final tile = switch (session) {
      final ExamSession exam => ExamCard(
        exam: exam,
        onTap: onTap,
        dashboard: mode == LessonCardMode.dashboard,
      ),
      _ => LessonTile(
        session: session,
        references: references,
        onTap: onTap,
        mode: mode,
      ),
    };
    if (mode == LessonCardMode.schedule) return tile;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: StudentGlassCard(
        color: dark
            ? theme.colorScheme.surfaceContainerHigh.withValues(alpha: .94)
            : null,
        borderColor: dark ? theme.colorScheme.outlineVariant : null,
        child: tile,
      ),
    );
  }
}

/// One glass list of lessons, matching the profile section rows.
class LessonListCard extends StatelessWidget {
  const LessonListCard({
    super.key,
    required this.sessions,
    required this.references,
    required this.onLessonTap,
  });

  final List<TimetableSession> sessions;
  final AsyncValue<ScheduleReferences> references;
  final ValueChanged<TimetableSession> onLessonTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
    child: StudentGlassCard(
      child: LessonRows(
        sessions: sessions,
        references: references,
        onLessonTap: onLessonTap,
      ),
    ),
  );
}

class LessonRows extends StatelessWidget {
  const LessonRows({
    super.key,
    required this.sessions,
    required this.references,
    required this.onLessonTap,
  });

  final List<TimetableSession> sessions;
  final AsyncValue<ScheduleReferences> references;
  final ValueChanged<TimetableSession> onLessonTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < sessions.length; i++) ...[
          if (i > 0)
            const Divider(
              height: 1,
              indent: 54,
              endIndent: 16,
              color: AppColors.divider,
            ),
          LessonCard(
            mode: LessonCardMode.schedule,
            session: sessions[i],
            references: references,
            onTap: () => onLessonTap(sessions[i]),
          ),
        ],
        const SizedBox(height: 6),
      ],
    );
  }
}

class LessonTile extends ConsumerWidget {
  const LessonTile({
    super.key,
    required this.session,
    required this.references,
    required this.onTap,
    this.mode = LessonCardMode.dashboard,
  });

  final TimetableSession session;
  final AsyncValue<ScheduleReferences> references;
  final VoidCallback onTap;
  final LessonCardMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cancelled = session.state == TimetableSessionState.cancelled;
    final moved = session.state == TimetableSessionState.moved;
    final showAttendance = mode == LessonCardMode.dashboard;
    final attendance = showAttendance
        ? ref.watch(
            confirmedAttendanceProvider.select((map) => map[session.idEnc]),
          )
        : null;
    final checkedIn = _hasConfirmedLessonCheckin(attendance);
    final visible = attendance?.status == AttendanceCheckinStatus.unknown
        ? null
        : attendance;
    final subject = ScheduleReferenceLabels.subject(
      context,
      session,
      references,
    );
    final start = formatClockTime(session.slot.startTime);
    final end = formatClockTime(session.slot.endTime);

    final theme = Theme.of(context);
    final l10n = context.l10n;
    final accent = _lessonAccent(context);
    final statuses = [
      if (showAttendance && (cancelled || moved)) ...[
        const SizedBox(height: 4),
        LessonScheduleStatusBadge(cancelled: cancelled),
      ],
      if (visible != null) ...[
        const SizedBox(height: 4),
        Text(
          visible.stale
              ? l10n.attendanceCardNotUpdated(
                  attendanceStatusText(visible.status, l10n),
                )
              : attendanceStatusText(visible.status, l10n),
          maxLines: visible.stale ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: attendanceStatusColor(
              context,
              visible.status,
              stale: visible.stale,
            ),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ];

    return _LessonRow(
      sessionId: session.idEnc,
      subject: subject,
      cancelled: showAttendance && cancelled,
      start: start,
      end: end,
      location: ScheduleReferenceLabels.location(context, session, references),
      accent: accent,
      statuses: statuses,
      onTap: onTap,
      trailing: switch (mode) {
        LessonCardMode.schedule => _detailsChevron(context),
        LessonCardMode.dashboard =>
          checkedIn && visible != null
              ? ExcludeSemantics(
                  child: Icon(
                    attendanceStatusIcon(visible.status),
                    color: attendanceStatusColor(
                      context,
                      visible.status,
                      stale: visible.stale,
                    ),
                    size: 25,
                  ),
                )
              : _LessonQrButton(session: session, references: references),
      },
    );
  }
}

Widget _detailsChevron(BuildContext context) => ExcludeSemantics(
  child: Icon(
    Icons.chevron_right,
    size: 18,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  ),
);

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    this.caption,
    required this.sessionId,
    required this.subject,
    required this.cancelled,
    required this.start,
    required this.end,
    required this.location,
    required this.accent,
    required this.statuses,
    required this.onTap,
    required this.trailing,
  });

  final String? caption;
  final String sessionId;
  final String subject;
  final bool cancelled;
  final String start;
  final String end;
  final String location;
  final Color accent;
  final List<Widget> statuses;
  final VoidCallback onTap;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = dark
        ? theme.colorScheme.onSurfaceVariant
        : AppColors.textSecondary;

    return InkWell(
      key: Key('lesson-card-$sessionId'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 92),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      start,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ],
                ),
              ),
              VerticalDivider(
                width: 20,
                thickness: 1,
                indent: 2,
                endIndent: 2,
                color: dark
                    ? theme.colorScheme.outlineVariant
                    : AppColors.outline,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (caption case final label?)
                      Text(
                        label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    Text(
                      subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: dark
                            ? theme.colorScheme.onSurface
                            : AppColors.text,
                        fontWeight: FontWeight.w700,
                        decoration: cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          color: accent,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            location,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    ...statuses,
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(width: 48, child: Center(child: trailing)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonQrButton extends StatelessWidget {
  const _LessonQrButton({required this.session, required this.references});

  final TimetableSession session;
  final AsyncValue<ScheduleReferences> references;

  Future<void> _scan(BuildContext context) async {
    final lesson = ScheduleReferenceLabels.checkinLesson(
      context,
      session,
      references,
    );
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            AttendanceQrScanner(sessionId: session.idEnc, lesson: lesson),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = _lessonAccent(context);
    return IconButton(
      key: Key('lesson-qr-${session.idEnc}'),
      onPressed: () => _scan(context),
      tooltip: context.l10n.attendanceScanQr,
      visualDensity: VisualDensity.standard,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      padding: EdgeInsets.zero,
      iconSize: 25,
      color: accent,
      style: IconButton.styleFrom(
        backgroundColor: Colors.transparent,
        elevation: 0,
        side: BorderSide.none,
        overlayColor: accent,
      ),
      icon: const Icon(Icons.qr_code_2),
    );
  }
}

class LessonScheduleStatusBadge extends StatelessWidget {
  const LessonScheduleStatusBadge({
    super.key,
    required this.cancelled,
    this.label,
  });

  final bool cancelled;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cancelled
            ? AppColors.errorContainer
            : AppColors.warningContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label ??
              (cancelled
                  ? l10n.studentUiLessonCancelled
                  : l10n.studentUiLessonMoved),
          style: TextStyle(
            color: cancelled ? AppColors.error : AppColors.warningText,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}

class ScheduleReferenceLabels {
  static AttendanceLessonInfo checkinLesson(
    BuildContext context,
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    final date = localizedDate(context, session.date.toIso8601String());
    final start = formatClockTime(session.slot.startTime);
    final end = formatClockTime(session.slot.endTime);
    final subject = session.subjectName?.trim();
    final room = session.roomName?.trim();
    final knownRoom =
        room?.isNotEmpty == true ||
        references.value?.rooms[session.roomIdEnc]?.trim().isNotEmpty == true;
    return (
      subject: subject?.isNotEmpty == true
          ? subject
          : references.value?.subjects[session.subjectIdEnc],
      dateTime: [
        ?date,
        if (start.isNotEmpty && end.isNotEmpty) '$start–$end',
      ].join(' · '),
      location: knownRoom ? location(context, session, references) : null,
    );
  }

  static String subject(
    BuildContext context,
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (session.subjectName?.trim().isNotEmpty == true) {
      return session.subjectName!;
    }
    final l10n = context.l10n;
    return _resolve(
      references,
      ScheduleReferenceKind.subjects,
      session.subjectIdEnc,
      loading: l10n.studentUiSubjectLoading,
      unavailable: l10n.studentUiSubjectReferencesUnavailable,
      missing: l10n.studentUiSubjectNameMissing,
      map: (refs) => refs.subjects,
    );
  }

  static String room(
    BuildContext context,
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (session.roomName?.trim().isNotEmpty == true) return session.roomName!;
    final l10n = context.l10n;
    if (session.roomIdEnc?.isNotEmpty != true) {
      return l10n.studentUiRoomUnassigned;
    }
    return _resolve(
      references,
      ScheduleReferenceKind.rooms,
      session.roomIdEnc!,
      loading: l10n.studentUiRoomLoading,
      unavailable: l10n.studentUiRoomReferencesUnavailable,
      missing: l10n.studentUiRoomMissing,
      map: (refs) => refs.rooms,
    );
  }

  static final _numberedRoom = RegExp(r'^([0-9]+)(?:/([0-9]+))?$');
  static final _roomWithBuilding = RegExp(
    r'^([0-9]+(?:/[0-9]+)?)? \(([^()\r\n]+)\)$',
  );
  static final _buildingNumber = RegExp(r'^[0-9]+$');

  static String location(
    BuildContext context,
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    final l10n = context.l10n;
    final label = room(context, session, references);
    // The timetable resolves room labels as "roomNumber (buildingName)".
    // Only numeric room codes use the additional "room/building" convention.
    final withBuilding = _roomWithBuilding.firstMatch(label.trimRight());
    final numberedRoom = _numberedRoom.firstMatch(
      withBuilding?.group(1) ?? label.trim(),
    );
    final building = withBuilding?.group(2)?.trim() ?? numberedRoom?.group(2);
    final roomNumber = numberedRoom?.group(1);
    if (building == null || building.isEmpty) {
      return roomNumber == null ? label : l10n.studentUpcomingRoom(roomNumber);
    }
    final buildingLabel = _buildingNumber.hasMatch(building)
        ? l10n.studentUpcomingBuilding(building)
        : building;
    return roomNumber == null
        ? buildingLabel
        : l10n.studentUpcomingLocation(
            buildingLabel,
            l10n.studentUpcomingRoom(roomNumber),
          );
  }

  static String teacher(
    BuildContext context,
    SessionTeacher? teacher,
    AsyncValue<ScheduleReferences> references,
  ) {
    final l10n = context.l10n;
    if (teacher == null) return l10n.studentUiTeacherUnassigned;
    if (teacher.name?.trim().isNotEmpty == true) return teacher.name!;
    return _resolve(
      references,
      ScheduleReferenceKind.teachers,
      teacher.idEnc,
      loading: l10n.studentUiTeacherLoading,
      unavailable: l10n.studentUiTeacherReferencesUnavailable,
      missing: l10n.studentUiTeacherMissing,
      map: (refs) => refs.teachers,
    );
  }

  static String group(
    BuildContext context,
    SessionGroup group,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (group.name?.trim().isNotEmpty == true) return group.name!;
    final l10n = context.l10n;
    return _resolve(
      references,
      ScheduleReferenceKind.groups,
      group.idEnc,
      loading: l10n.studentUiGroupLoading,
      unavailable: l10n.studentUiGroupReferencesUnavailable,
      missing: l10n.studentUiGroupMissing,
      map: (refs) => refs.groups,
    );
  }

  static String _resolve(
    AsyncValue<ScheduleReferences> references,
    ScheduleReferenceKind kind,
    String id, {
    required String loading,
    required String unavailable,
    required String missing,
    required Map<String, String> Function(ScheduleReferences) map,
  }) => references.when(
    loading: () => loading,
    error: (_, _) => unavailable,
    data: (refs) =>
        refs.failedToLoad(kind) ? unavailable : map(refs)[id] ?? missing,
  );
}
