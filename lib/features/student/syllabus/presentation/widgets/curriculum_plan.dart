part of '../curriculum_screen.dart';

class _PlanBody extends StatefulWidget {
  const _PlanBody({
    required this.list,
    required this.study,
    required this.semester,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
    required this.onCurrent,
  });

  final StudentSyllabusList list;
  final CardStudy? study;
  final int? semester;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onCurrent;

  @override
  State<_PlanBody> createState() => _PlanBodyState();
}

class _PlanBodyState extends State<_PlanBody>
    with SingleTickerProviderStateMixin<_PlanBody> {
  late final _semesterMotion = AnimationController(
    vsync: this,
    duration: _semesterTransitionDuration,
    value: 1,
  );
  late final _easedMotion = _semesterMotion.drive(
    CurveTween(curve: Curves.easeInOut),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _semesterMotion.value = 1;
  }

  @override
  void didUpdateWidget(covariant _PlanBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_reduceMotion && widget.semester != oldWidget.semester) {
      _semesterMotion.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _semesterMotion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.list;
    final semester = widget.semester;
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
        _ProgrammeCard(list: list, study: widget.study),
        if (list.items.isNotEmpty)
          _SemesterSwitcher(
            semester: semester,
            disciplines: disciplines,
            canGoBack: widget.canGoBack,
            canGoForward: widget.canGoForward,
            onPrevious: widget.onPrevious,
            onNext: widget.onNext,
            onCurrent: widget.onCurrent,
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
          for (final (index, discipline) in disciplines.indexed)
            AnimatedBuilder(
              key: ValueKey((semester, discipline.subjectIdEnc, index)),
              animation: _easedMotion,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, 8 * (1 - _easedMotion.value)),
                child: child,
              ),
              child: _DisciplineCard(list: list, discipline: discipline),
            ),
      ],
    );
  }
}

class _ProgrammeCard extends StatefulWidget {
  const _ProgrammeCard({required this.list, required this.study});

  final StudentSyllabusList list;
  final CardStudy? study;

  @override
  State<_ProgrammeCard> createState() => _ProgrammeCardState();
}

class _ProgrammeCardState extends State<_ProgrammeCard>
    with AutomaticKeepAliveClientMixin<_ProgrammeCard> {
  static final _kazakhSuffix = RegExp(r'\s*\(Kazakh\)$');
  bool _expanded = false;

  @override
  bool get wantKeepAlive => _expanded;

  void _toggle() {
    setState(() => _expanded = !_expanded);
    updateKeepAlive();
  }

  bool _matchesProgramme(String? code, String? name) {
    final profileCode = _trimmed(widget.study?.officialCode);
    if (code != null && profileCode != null) return code == profileCode;
    final profileName = _trimmed(widget.study?.programme);
    return name != null &&
        profileName != null &&
        name.replaceFirst(_kazakhSuffix, '') ==
            profileName.replaceFirst(_kazakhSuffix, '');
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final list = widget.list;
    final l10n = context.l10n;
    final programmeName = _trimmed(list.programmeName);
    final code = _trimmed(list.programmeCode);
    final languageCode = _matchesProgramme(code, programmeName)
        ? _trimmed(widget.study?.language)
        : null;
    final language = languageLabels(l10n)[languageCode];
    final name = languageCode == 'Kazakh'
        ? _trimmed(programmeName?.replaceFirst(_kazakhSuffix, ''))
        : programmeName;
    final year = list.yearOfStudy;
    final academicYear = _trimmed(list.academicYear);
    final enrollmentType = _trimmed(list.enrollmentTypeName);
    final details = [
      if (academicYear != null) '${l10n.academicYear} · $academicYear',
      if (enrollmentType != null)
        '${l10n.studentUiStudyMode} · $enrollmentType',
      if (language != null)
        '${l10n.studentUiLanguageOfInstruction} · $language',
    ];
    if (name == null && code == null && year == null && details.isEmpty) {
      return const SizedBox.shrink();
    }
    final summary = [
      ?code,
      if (year != null)
        l10n.studentUiYearNumber(localizedNumber(context, year)),
    ];
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name ?? l10n.studentUiProgram,
          style: const TextStyle(
            color: AppColors.onPrimary,
            fontSize: 20,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            summary.join(' · '),
            style: const TextStyle(
              color: AppColors.onPrimarySecondary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
    );
    const padding = EdgeInsets.fromLTRB(20, 14, 14, 14);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: const ShapeDecoration(
        shape: shape,
        shadows: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: AppColors.primary,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: details.isEmpty
            ? Padding(
                padding: padding,
                child: Align(alignment: Alignment.centerLeft, child: header),
              )
            : Column(
                children: [
                  Semantics(
                    expanded: _expanded,
                    child: InkWell(
                      onTap: _toggle,
                      child: Padding(
                        padding: padding,
                        child: Row(
                          children: [
                            Expanded(child: header),
                            const SizedBox(width: 6),
                            _CurriculumArrow(
                              expanded: _expanded,
                              color: AppColors.onPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _CurriculumReveal(
                    expanded: _expanded,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final detail in details)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                detail,
                                style: const TextStyle(
                                  color: AppColors.onPrimarySecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SemesterSwitcher extends StatelessWidget {
  const _SemesterSwitcher({
    required this.semester,
    required this.disciplines,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
    required this.onCurrent,
  });

  final int? semester;
  final List<CurriculumDiscipline> disciplines;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onCurrent;

  double? get _totalCredits {
    var total = 0.0;
    for (final discipline in disciplines) {
      final credits = discipline.credits;
      if (credits == null || !credits.isFinite || credits < 0) return null;
      total += credits;
    }
    return disciplines.isNotEmpty && total.isFinite ? total : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semesterName = semester == null
        ? l10n.studentUiSemesterUnspecified
        : studentSemesterName(context, semester.toString());
    final summary = [
      l10n.studentUiDisciplineCount(disciplines.length),
      if (_totalCredits case final credits?) l10n.studentUiCreditCount(credits),
    ];
    final semesterSummary = Column(
      key: ValueKey(semester),
      children: [
        Text(
          semesterName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        Text(
          summary.join(' · '),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ],
    );
    return StudentGlassCard(
      key: const Key('curriculum-semester'),
      margin: const EdgeInsets.only(bottom: 12),
      child: _CurriculumSize(
        duration: _semesterTransitionDuration,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            children: [
              Row(
                children: [
                  _NavButton(
                    key: const Key('curriculum-previous-semester'),
                    icon: Icons.chevron_left,
                    tooltip: l10n.catalogPrevious,
                    onPressed: canGoBack ? onPrevious : null,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: MediaQuery.disableAnimationsOf(context)
                          ? semesterSummary
                          : AnimatedSwitcher(
                              duration: _semesterTransitionDuration,
                              switchInCurve: Curves.easeInOut,
                              // Only the current summary contributes height.
                              layoutBuilder: (current, _) =>
                                  current ?? const SizedBox.shrink(),
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation.drive(
                                      Tween(begin: .65, end: 1.0),
                                    ),
                                    child: child,
                                  ),
                              child: semesterSummary,
                            ),
                    ),
                  ),
                  _NavButton(
                    key: const Key('curriculum-next-semester'),
                    icon: Icons.chevron_right,
                    tooltip: l10n.catalogNext,
                    onPressed: canGoForward ? onNext : null,
                  ),
                ],
              ),
              if (onCurrent != null)
                TextButton(
                  key: const Key('curriculum-current-semester'),
                  onPressed: onCurrent,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                  child: Text(
                    l10n.studentUiCurrentSemester,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    onPressed: onPressed,
    tooltip: tooltip,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(40),
      iconSize: 22,
      backgroundColor: AppColors.primary.withValues(alpha: .11),
      foregroundColor: AppColors.primary,
      disabledBackgroundColor: AppColors.disabledSurface,
      disabledForegroundColor: AppColors.textDisabled,
    ),
  );
}

String? _trimmed(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? null : text;
}
