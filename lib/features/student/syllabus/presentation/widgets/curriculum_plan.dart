part of '../curriculum_screen.dart';

class _PlanBody extends StatelessWidget {
  const _PlanBody({
    required this.list,
    required this.semester,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
    required this.onCurrent,
  });

  final StudentSyllabusList list;
  final int? semester;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onCurrent;

  @override
  Widget build(BuildContext context) {
    final disciplines = [
      for (final item in list.items)
        if (item.semester == semester) item,
    ];
    final l10n = context.l10n;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        _SemesterSwitcher(
          list: list,
          semester: semester,
          count: disciplines.length,
          canGoBack: canGoBack,
          canGoForward: canGoForward,
          onPrevious: onPrevious,
          onNext: onNext,
          onCurrent: onCurrent,
        ),
        if (list.items.isEmpty)
          AppStateView(
            icon: Icons.inbox_outlined,
            title: l10n.studentUiCurriculumEmpty,
          )
        else if (disciplines.isEmpty)
          AppStateView(
            icon: Icons.inbox_outlined,
            title: l10n.studentUiSemesterEmpty,
          )
        else
          for (final discipline in disciplines)
            _DisciplineCard(list: list, discipline: discipline),
      ],
    );
  }
}

class _SemesterSwitcher extends StatelessWidget {
  const _SemesterSwitcher({
    required this.list,
    required this.semester,
    required this.count,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
    required this.onCurrent,
  });

  final StudentSyllabusList list;
  final int? semester;
  final int count;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onCurrent;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final programme = _programmeLines(context, list);
    final navigation = list.items.isNotEmpty;
    if (!navigation && programme == null) return const SizedBox.shrink();
    final semesterName = semester == null
        ? l10n.studentUiSemesterUnspecified
        : studentSemesterName(context, semester.toString());
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.fromLTRB(6, programme == null ? 2 : 8, 6, 2),
        child: Column(
          children: [
            if (programme case (final title, final subtitle))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (navigation) ...[
              Row(
                children: [
                  _NavButton(
                    key: const Key('curriculum-previous-semester'),
                    icon: Icons.chevron_left,
                    enabled: canGoBack,
                    onPressed: onPrevious,
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            semesterName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              height: 1.25,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            ' · ${_disciplineCount(context, count)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _NavButton(
                    key: const Key('curriculum-next-semester'),
                    icon: Icons.chevron_right,
                    enabled: canGoForward,
                    onPressed: onNext,
                  ),
                ],
              ),
              if (onCurrent != null)
                TextButton.icon(
                  key: const Key('curriculum-current-semester'),
                  onPressed: onCurrent,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 28),
                    foregroundColor: AppColors.primary,
                  ),
                  icon: const Icon(Icons.today_outlined, size: 16),
                  label: Text(
                    l10n.studentUiCurrentSemester,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    onPressed: enabled ? onPressed : null,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      fixedSize: const Size(32, 32),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      iconSize: 22,
      backgroundColor: AppColors.primary.withValues(alpha: .11),
      foregroundColor: AppColors.primary,
      disabledBackgroundColor: AppColors.disabledSurface,
      disabledForegroundColor: AppColors.textDisabled,
    ),
  );
}

String _disciplineCount(BuildContext context, int count) =>
    context.l10n.studentUiDisciplineCount(count);

String? _text(String? value) {
  final text = value?.trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

(String, String?)? _programmeLines(
  BuildContext context,
  StudentSyllabusList list,
) {
  final name = _text(list.programmeName);
  final code = _text(list.programmeCode);
  final title = name ?? code;
  final details = [
    if (name != null) ?code,
    ?_text(list.academicYear),
    if (list.yearOfStudy case final year?)
      context.l10n.studentUiYearNumber(localizedNumber(context, year)),
    ?_text(list.enrollmentTypeName),
  ].join(' · ');
  if (title == null && details.isEmpty) return null;
  if (title == null) return (details, null);
  return (title, details.isEmpty ? null : details);
}
