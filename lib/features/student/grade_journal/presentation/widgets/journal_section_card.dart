part of '../grade_journal_screen.dart';

/// Занятия одного РК, новые сверху. Занятия без оценок свёрнуты в одну строку,
/// пока их не попросили отбором: тогда [onToggle] — `null`.
FoldGroup _sectionGroup(
  BuildContext context, {
  required JournalSection section,
  required AttestationSubject subject,
  required bool expanded,
  required VoidCallback? onToggle,
}) {
  final l = context.l10n;
  final quiet = section.quiet;
  return FoldGroup(
    id: 'rk-${section.control}',
    title: gradesRkLabel(l, section.control),
    icon: switch (section.control) {
      1 => Icons.looks_one_outlined,
      2 => Icons.looks_two_outlined,
      _ => Icons.more_horiz_rounded,
    },
    // Оценка за РК, а не число занятий: его принимали бы за оценку.
    value: subject.unavailable
        ? null
        : switch (section.control) {
            1 => GradeValue(subject.first),
            2 => GradeValue(subject.second),
            _ => null,
          },
    maxHeight: MediaQuery.sizeOf(context).height * .45,
    children: [
      for (final item in [
        ...section.marked,
        if (expanded || onToggle == null) ...quiet,
      ])
        _ClassRow(item: item),
      if (quiet.isNotEmpty && onToggle != null)
        InkWell(
          key: ValueKey('grades-quiet-${section.control}'),
          onTap: onToggle,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    expanded
                        ? l.gradesHideQuiet
                        : l.gradesQuietClasses(quiet.length),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _ClassRow extends StatelessWidget {
  const _ClassRow({required this.item});

  final JournalClass item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final kind = gradesKindLabel(l, item.kind);
    final title = item.title;
    // Без темы строку называет вид занятия, и повторять его ниже не нужно.
    final meta = [
      ?gradesDay(context, item.date),
      if (title != null) kind,
      ?_markNote(l, item),
    ].join(' · ');
    return InkWell(
      onTap: () => _showClassInfo(context, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title ?? kind,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_hasMark(l, item)) ...[
              const SizedBox(width: 12),
              _Mark(item: item),
            ],
          ],
        ),
      ),
    );
  }
}

/// Балл занятия: у отработанного пропуска он берётся из `counts`.
num? _markScore(JournalClass item) => item.isMadeUp ? item.counts : item.value;

bool _hasMark(AppLocalizations l, JournalClass item) =>
    _markScore(item) != null || gradesPresenceMark(l, item.presence) != null;

/// Что нужно знать об оценке, кроме самого балла.
String? _markNote(AppLocalizations l, JournalClass item) {
  if (item.isMadeUp) return l.gradesMadeUp;
  if (!_hasMark(l, item)) return l.gradesNoMark;
  final presence = gradesPresenceMark(l, item.presence);
  if (_markScore(item) != null) return presence;
  return presence != null && item.isMissed && item.counts == 0
      ? l.gradesCountsZero
      : null;
}

/// Плашка с баллом; у неотработанного пропуска — «н» или «ув».
class _Mark extends StatelessWidget {
  const _Mark({required this.item});

  final JournalClass item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final score = _markScore(item);
    final presence = gradesPresenceMark(l, item.presence);
    final showsPresence = score == null && presence != null;
    final color = showsPresence
        ? switch (item.presence) {
            JournalPresence.absent => AppColors.error,
            JournalPresence.late => AppColors.warningText,
            _ => AppColors.textSecondary,
          }
        : score == 0
        ? AppColors.error
        : item.isMadeUp
        ? AppColors.success
        // Обычный балл цветом не выделяется, иначе не видно важного.
        : AppColors.textSecondary;
    return Container(
      width: 52,
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          showsPresence ? presence : gradesScore(context, score),
          semanticsLabel: showsPresence
              ? gradesPresenceName(l, item.presence)
              : null,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: score == null || score == 0 ? color : AppColors.text,
          ),
        ),
      ),
    );
  }
}
