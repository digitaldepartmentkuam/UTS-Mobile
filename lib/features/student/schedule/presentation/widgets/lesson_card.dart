import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../application/schedule_controller.dart';
import '../../domain/schedule_models.dart';
import '../../domain/schedule_references.dart';
import '../attendance_qr_scanner.dart';

class LessonCard extends ConsumerWidget {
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
    final relative = switch (date.difference(today).inDays) {
      0 => switch (locale) {
          'kk' => 'Бүгін',
          'en' => 'Today',
          _ => 'Сегодня',
        },
      1 => switch (locale) {
          'kk' => 'Ертең',
          'en' => 'Tomorrow',
          _ => 'Завтра',
        },
      _ => null,
    };
    final calendarDate = DateFormat(
      date.year == today.year ? 'dd.MM' : 'dd.MM.yy',
      locale,
    ).format(date);
    final dateLabel = relative == null
        ? '${DateFormat.E(locale).format(date)}, $calendarDate'
        : '$relative, $calendarDate';
    final time = '${session.slot.startTime}–${session.slot.endTime}';

    Future<void> scanQr() => Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => AttendanceQrScanner(
          sessionId: session.idEnc,
          onToken: (token) async =>
              await ref
                  .read(attendanceActionProvider.notifier)
                  .submitQr(session.idEnc, token) !=
              null,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .55),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: .75)),
              ),
              child: Material(
                color: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                                backgroundColor: AppColors.primary.withValues(alpha: .11),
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
                                      ScheduleReferenceLabels.subject(session, references),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleMedium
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
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          time,
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                    if (cancelled || moved) ...[
                                      const SizedBox(height: 6),
                                      _StatusBadge(cancelled: cancelled),
                                    ],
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
                          tooltip: AppLocalizations.of(context)!.attendanceScanQr,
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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: cancelled ? const Color(0xFFFFECEC) : const Color(0xFFFFF4DC),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        cancelled ? 'Отменено' : 'Перенесено',
        style: TextStyle(
          color: cancelled ? const Color(0xFFB42318) : const Color(0xFF8A5B00),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    ),
  );
}

class ScheduleReferenceLabels {
  static String subject(
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (session.subjectName?.trim().isNotEmpty == true) {
      return session.subjectName!;
    }
    return _resolve(
      references,
      ScheduleReferenceKind.subjects,
      session.subjectIdEnc,
      loading: 'Название загружается…',
      unavailable: 'Справочник дисциплин недоступен',
      missing: 'Название дисциплины не найдено',
      map: (refs) => refs.subjects,
    );
  }

  static String room(
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (session.roomName?.trim().isNotEmpty == true) return session.roomName!;
    if (session.roomIdEnc?.isNotEmpty != true) return 'Аудитория не назначена';
    return _resolve(
      references,
      ScheduleReferenceKind.rooms,
      session.roomIdEnc!,
      loading: 'Аудитория загружается…',
      unavailable: 'Справочник аудиторий недоступен',
      missing: 'Номер аудитории не найден',
      map: (refs) => refs.rooms,
    );
  }

  static String teacher(
    SessionTeacher? teacher,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (teacher == null) return 'Преподаватель не назначен';
    if (teacher.name?.trim().isNotEmpty == true) return teacher.name!;
    return _resolve(
      references,
      ScheduleReferenceKind.teachers,
      teacher.idEnc,
      loading: 'Преподаватель загружается…',
      unavailable: 'Справочник преподавателей недоступен',
      missing: 'Имя преподавателя не найдено',
      map: (refs) => refs.teachers,
    );
  }

  static String group(
    SessionGroup group,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (group.name?.trim().isNotEmpty == true) return group.name!;
    return _resolve(
      references,
      ScheduleReferenceKind.groups,
      group.idEnc,
      loading: 'Название группы загружается…',
      unavailable: 'Справочник групп недоступен',
      missing: 'Название группы не найдено',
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
