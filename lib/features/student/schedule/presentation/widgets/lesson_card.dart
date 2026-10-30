import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../domain/schedule_models.dart';
import '../../domain/schedule_references.dart';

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
    final cancelled = session.state == TimetableSessionState.cancelled;
    final moved = session.state == TimetableSessionState.moved;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: InkWell(
          key: Key('lesson-card-${session.idEnc}'),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        session.slot.startTime,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        session.slot.endTime,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ScheduleReferenceLabels.subject(session, references),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              decoration: cancelled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                      ),
                      const SizedBox(height: 8),
                      _Meta(
                        icon: Icons.menu_book_outlined,
                        text: session.lessonType.label,
                      ),
                      const SizedBox(height: 5),
                      _Meta(
                        icon: Icons.location_on_outlined,
                        text: ScheduleReferenceLabels.room(session, references),
                      ),
                      const SizedBox(height: 5),
                      _Meta(
                        icon: Icons.person_outline,
                        text: ScheduleReferenceLabels.teacher(
                          session.primaryTeacher,
                          references,
                        ),
                      ),
                      if (cancelled || moved) ...[
                        const SizedBox(height: 10),
                        _StatusBadge(cancelled: cancelled),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.chevron_right,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 17,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.25,
          ),
        ),
      ),
    ],
  );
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
