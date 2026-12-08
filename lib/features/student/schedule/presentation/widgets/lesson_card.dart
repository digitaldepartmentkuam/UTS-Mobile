import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_qr_scanner.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../attendance/domain/attendance_models.dart';
import '../../../attendance/presentation/attendance_labels.dart';

class LessonCard extends ConsumerWidget {
  static const _borderRadius = BorderRadius.all(Radius.circular(24));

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
  Widget build(BuildContext context, WidgetRef ref) {
    final cancelled = session.state == TimetableSessionState.cancelled;
    final moved = session.state == TimetableSessionState.moved;
    final date = DateUtils.dateOnly(session.date);
    final today = DateUtils.dateOnly(DateTime.now());
    final locale = Localizations.localeOf(context).languageCode;
    final l10n = context.l10n;
    final checkin = ref.watch(attendanceActionProvider)[session.idEnc]?.value;
    final relative = switch (date.difference(today).inDays) {
      0 => l10n.studentUiToday,
      1 => l10n.studentUiTomorrow,
      _ => null,
    };
    final calendarDate = DateFormat.yMMMd(locale).format(date);
    final dateLabel = relative == null
        ? '${DateFormat.E(locale).format(date)}, $calendarDate'
        : '$relative, $calendarDate';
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
                  final error = ref.read(attendanceActionProvider)[session.idEnc]?.error;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(attendanceErrorText(error, context.l10n))));
                }
                return accepted != null;
              },
            ),
          ),
        );
      if (!context.mounted || accepted == null) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(attendanceVerdictText(accepted!.verdict, context.l10n))));
      if (accepted!.askLocation) {
        await controller.sendRequestedLocation(session.idEnc,
          explain: () => context.mounted ? explainAttendanceLocation(context) : Future.value(false));
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _borderRadius,
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: _borderRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .55),
                borderRadius: _borderRadius,
                border: Border.all(color: Colors.white.withValues(alpha: .75)),
              ),
              child: Material(
                color: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: InkWell(
                          key: Key('lesson-card-${session.idEnc}'),
                          onTap: onTap,
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 21,
                                backgroundColor: AppColors.primary.withValues(
                                  alpha: .11,
                                ),
                                foregroundColor: AppColors.primary,
                                child: const Icon(Icons.schedule),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      ScheduleReferenceLabels.subject(
                                        context,
                                        session,
                                        references,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            decoration: cancelled
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            dateLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          time,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                    if (cancelled || moved) ...[
                                      const SizedBox(height: 6),
                                      _StatusBadge(cancelled: cancelled),
                                    ],
                                    if (checkin != null) Text(
                                      attendanceVerdictText(checkin.verdict, l10n),
                                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: AppColors.primary.withValues(alpha: .11),
                        borderRadius: BorderRadius.circular(14),
                        child: IconButton(
                          key: Key('lesson-qr-${session.idEnc}'),
                          onPressed: scanQr,
                          tooltip: l10n.attendanceScanQr,
                          constraints: const BoxConstraints.tightFor(
                            width: 44,
                            height: 44,
                          ),
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.qr_code_2,
                            color: AppColors.primary,
                            size: 26,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          cancelled ? l10n.studentUiLessonCancelled : l10n.studentUiLessonMoved,
          style: TextStyle(
            color: cancelled ? AppColors.error : AppColors.warningText,
            fontWeight: FontWeight.w700,
            fontSize: 12,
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
