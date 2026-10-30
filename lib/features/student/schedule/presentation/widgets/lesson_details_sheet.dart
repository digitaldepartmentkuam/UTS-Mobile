import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../application/schedule_references_controller.dart';
import '../../domain/schedule_models.dart';
import '../attendance_panel.dart';
import 'lesson_card.dart';

class LessonDetailsSheet extends ConsumerWidget {
  const LessonDetailsSheet({super.key, required this.session});
  final TimetableSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final references = ref.watch(scheduleReferencesProvider);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      minChildSize: .55,
      maxChildSize: .96,
      builder: (context, controller) => DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCAD2DE),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)!.scheduleDetails,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close),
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
                  0,
                  16,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                sliver: SliverList.list(
                  children: [
                    _Section(
                      icon: Icons.menu_book_outlined,
                      title: 'Дисциплина',
                      children: [
                        Text(
                          ScheduleReferenceLabels.subject(session, references),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          session.lessonType.label,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (session.topic?.trim().isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          Text(session.topic!),
                        ],
                      ],
                    ),
                    _Section(
                      icon: Icons.schedule_outlined,
                      title: 'Дата и время',
                      children: [
                        Text(DateFormat('dd.MM.yyyy').format(session.date)),
                        const SizedBox(height: 5),
                        Text(
                          '${session.slot.startTime}–${session.slot.endTime}${session.slot.number == null ? '' : ' · Пара №${session.slot.number}'}',
                        ),
                      ],
                    ),
                    _Section(
                      icon: Icons.people_outline,
                      title: 'Преподаватели',
                      children: [
                        Text(
                          ScheduleReferenceLabels.teacher(
                            session.primaryTeacher,
                            references,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        for (final teacher in session.teachers.where(
                          (item) => item != session.primaryTeacher,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              ScheduleReferenceLabels.teacher(
                                teacher,
                                references,
                              ),
                            ),
                          ),
                      ],
                    ),
                    _Section(
                      icon: Icons.location_on_outlined,
                      title: 'Аудитория',
                      children: [
                        Text(ScheduleReferenceLabels.room(session, references)),
                      ],
                    ),
                    _Section(
                      icon: Icons.groups_outlined,
                      title: 'Учебные группы',
                      children: [
                        if (session.groups.isEmpty)
                          const Text('Группы не указаны'),
                        for (final group in session.groups)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              '${ScheduleReferenceLabels.group(group, references)}${group.isAllActive
                                  ? ' · Все активные подгруппы'
                                  : group.subgroupIdEnc?.isNotEmpty == true
                                  ? ' · Подгруппа'
                                  : ''}',
                            ),
                          ),
                      ],
                    ),
                    _Section(
                      icon: Icons.how_to_reg_outlined,
                      title: AppLocalizations.of(context)!.attendanceTitle,
                      children: [AttendancePanel(sessionId: session.idEnc)],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
  });
  final IconData icon;
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}
