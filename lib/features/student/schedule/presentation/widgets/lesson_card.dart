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

import '../../../attendance/domain/attendance_models.dart';
import '../../../attendance/presentation/attendance_labels.dart';

class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.session,
    required this.references,
    required this.onTap,
  });

  final TimetableSession session;
  final AsyncValue<ScheduleReferences> references;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: StudentGlassCard(
        child: LessonTile(
          session: session,
          references: references,
          onTap: onTap,
        ),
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
    return ListTileTheme.merge(
      dense: true,
      minVerticalPadding: 6,
      horizontalTitleGap: 12,
      child: Column(
        children: [
          for (var i = 0; i < sessions.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                indent: 54,
                endIndent: 16,
                color: AppColors.divider,
              ),
            LessonTile(
              session: sessions[i],
              references: references,
              onTap: () => onLessonTap(sessions[i]),
            ),
          ],
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class LessonTile extends ConsumerWidget {
  const LessonTile({
    super.key,
    required this.session,
    required this.references,
    required this.onTap,
  });

  final TimetableSession session;
  final AsyncValue<ScheduleReferences> references;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cancelled = session.state == TimetableSessionState.cancelled;
    final moved = session.state == TimetableSessionState.moved;
    final l10n = context.l10n;
    final checkin = ref.watch(attendanceActionProvider)[session.idEnc]?.value;
    final room = ScheduleReferenceLabels.room(context, session, references);
    final time =
        '${localizedTime(context, session.slot.startTime)}–${localizedTime(context, session.slot.endTime)}';

    Future<void> scanQr() async {
      final controller = ref.read(attendanceActionProvider.notifier);
      CheckinResult? accepted;
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          builder: (_) => AttendanceQrScanner(
            sessionId: session.idEnc,
            onToken: (token) async {
              accepted = await controller.submitQr(session.idEnc, token);
              if (accepted == null && context.mounted) {
                final error = ref
                    .read(attendanceActionProvider)[session.idEnc]
                    ?.error;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(attendanceErrorText(error, context.l10n)),
                  ),
                );
              }
              return accepted != null;
            },
          ),
        ),
      );
      if (!context.mounted || accepted == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(attendanceVerdictText(accepted!.verdict, context.l10n)),
        ),
      );
      if (accepted!.askLocation) {
        await controller.sendRequestedLocation(
          session.idEnc,
          explain: () => context.mounted
              ? explainAttendanceLocation(context)
              : Future.value(false),
        );
      }
    }

    return ListTile(
      key: Key('lesson-card-${session.idEnc}'),
      leading: const Icon(Icons.schedule_outlined),
      title: Text(
        ScheduleReferenceLabels.subject(context, session, references),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          decoration: cancelled ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$room · $time', maxLines: 1, overflow: TextOverflow.ellipsis),
          if (cancelled || moved) ...[
            const SizedBox(height: 4),
            _StatusBadge(cancelled: cancelled),
          ],
          if (checkin != null)
            Text(
              attendanceVerdictText(checkin.verdict, l10n),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      trailing: IconButton(
        key: Key('lesson-qr-${session.idEnc}'),
        onPressed: scanQr,
        tooltip: l10n.attendanceScanQr,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.qr_code_2, color: AppColors.primary, size: 22),
      ),
      onTap: onTap,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.cancelled});

  final bool cancelled;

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
          cancelled ? l10n.studentUiLessonCancelled : l10n.studentUiLessonMoved,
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
