part of '../curriculum_screen.dart';

const _controlDisabledSurface = Color(0x0D111111);
const _controlDisabledText = Color(0x66111111);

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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        if (_heading(context, list) case final heading?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              heading,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMuted),
            ),
          ),
        if (list.items.isNotEmpty)
          _SemesterSwitcher(
            semester: semester,
            count: disciplines.length,
            canGoBack: canGoBack,
            canGoForward: canGoForward,
            onPrevious: onPrevious,
            onNext: onNext,
            onCurrent: onCurrent,
          ),
        if (list.items.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: Text(l10n.studentUiCurriculumEmpty)),
          )
        else if (disciplines.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: Text(l10n.studentUiSemesterEmpty)),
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
    required this.semester,
    required this.count,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
    required this.onCurrent,
  });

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
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Column(
          children: [
            Row(
              children: [
                _NavButton(
                  key: const Key('curriculum-previous-semester'),
                  icon: Icons.chevron_left,
                  enabled: canGoBack,
                  onPressed: onPrevious,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        semester == null
                            ? l10n.studentUiSemesterUnspecified
                            : studentSemesterName(context, semester.toString()),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _disciplineCount(context, count),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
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
                icon: const Icon(Icons.today_outlined, size: 18),
                label: Text(l10n.studentUiCurrentSemester),
              ),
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
      backgroundColor: AppColors.primary.withValues(alpha: .11),
      foregroundColor: AppColors.primary,
      disabledBackgroundColor: _controlDisabledSurface,
      disabledForegroundColor: _controlDisabledText,
    ),
  );
}

String _disciplineCount(BuildContext context, int count) =>
    context.l10n.studentUiDisciplineCount(count);

String? _heading(BuildContext context, StudentSyllabusList list) {
  final programme = [
    list.programmeCode,
    list.programmeName,
  ].whereType<String>().where((part) => part.isNotEmpty).join(' · ');
  final parts = [
    if (programme.isNotEmpty) programme,
    ?list.academicYear,
    if (list.yearOfStudy case final year?)
      context.l10n.studentUiYearNumber(localizedNumber(context, year)),
    ?list.enrollmentTypeName,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
