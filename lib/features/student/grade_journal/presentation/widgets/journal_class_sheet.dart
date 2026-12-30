part of '../grade_journal_screen.dart';

/// Детали занятия: полная тема, преподаватель и что идёт в РК.
Future<void> _showClassInfo(BuildContext context, JournalClass item) =>
    showDialog<void>(
      context: context,
      builder: (_) => _ClassInfo(item: item),
    );

class _ClassInfo extends StatelessWidget {
  const _ClassInfo({required this.item});

  final JournalClass item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final kind = gradesKindLabel(l, item.kind);
    final presence = gradesPresenceName(l, item.presence);
    final counts = item.counts;
    final value = item.value;
    final when = [
      ?gradesFullDay(context, item.date),
      ?item.timeStart,
    ].join(' · ');
    final rows = [
      if (when.isNotEmpty) (Icons.event_outlined, l.studentUiDateTime, when),
      if (item.teacherName case final name?)
        (Icons.person_outline, l.studentUiTeacher, name),
      if (presence != null)
        (Icons.how_to_reg_outlined, l.studentUiStatus, presence),
      // У пропуска оценку заменяет состояние, у остальных её отсутствие важно.
      if (value != null || presence == null)
        (
          Icons.grade_outlined,
          l.gradesMark,
          value == null ? l.gradesNoMark : gradesScore(context, value),
        ),
      if (item.makeup case final makeup?)
        (Icons.replay_rounded, l.gradesMakeup, gradesScore(context, makeup)),
      // Повторять оценку незачем: строка нужна, когда в РК идёт другой балл.
      if (counts != null && counts != value)
        (Icons.functions_rounded, l.gradesCounts, gradesScore(context, counts)),
    ];
    return Dialog(
      key: const Key('grades-class-info'),
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title ?? kind,
                            style: const TextStyle(
                              fontSize: 18,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                          if (item.title != null)
                            Text(
                              kind,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.calendarClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final (icon, label, text) in rows)
                Padding(
                  padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.subtleSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          icon,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              text,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ],
                        ),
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
