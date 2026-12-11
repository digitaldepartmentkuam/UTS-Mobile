part of '../curriculum_screen.dart';

class _DisciplineCard extends StatefulWidget {
  const _DisciplineCard({required this.list, required this.discipline});

  final StudentSyllabusList list;
  final CurriculumDiscipline discipline;

  @override
  State<_DisciplineCard> createState() => _DisciplineCardState();
}

class _DisciplineCardState extends State<_DisciplineCard>
    with AutomaticKeepAliveClientMixin<_DisciplineCard> {
  bool _expanded = false;

  @override
  bool get wantKeepAlive => _expanded;

  void _toggle() {
    setState(() => _expanded = !_expanded);
    updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final discipline = widget.discipline;
    final l10n = context.l10n;
    final name = discipline.subjectName ?? l10n.studentUiSubject;
    final summary = [
      if (discipline.credits case final credits?)
        l10n.studentUiCreditCount(credits),
      if (discipline.hours case final hours?)
        l10n.studentUiHourValue(localizedNumber(context, hours)),
    ].join(' · ');
    final hours = [
      if (discipline.lectures case final value?)
        StudyHourEntry(
          label: l10n.studentUiHourLectures,
          spoken: l10n.studentUiLectures,
          hours: value,
        ),
      if (discipline.seminars case final value?)
        StudyHourEntry(
          label: l10n.studentUiHourPractice,
          spoken: l10n.studentUiPracticalClasses,
          hours: value,
        ),
      if (discipline.labs case final value?)
        StudyHourEntry(
          label: l10n.studentUiHourLabs,
          spoken: l10n.studentUiLaboratoryClasses,
          hours: value,
        ),
      if (discipline.srsp case final value?)
        StudyHourEntry(
          label: l10n.studentUiHourSrop,
          spoken: l10n.studentUiTeacherGuidedWork,
          hours: value,
        ),
      if (discipline.srs case final value?)
        StudyHourEntry(
          label: l10n.studentUiHourSro,
          spoken: l10n.studentUiIndependentWork,
          hours: value,
        ),
    ];
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            expanded: _expanded,
            child: InkWell(
              key: Key(
                'curriculum-${discipline.subjectIdEnc}-${discipline.semester ?? 'x'}',
              ),
              onTap: _toggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(9),
                        child: Icon(
                          Icons.menu_book_outlined,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _CurriculumSize(
                            duration: _cardExpansionDuration,
                            child: Text(
                              name,
                              maxLines: _expanded ? null : 2,
                              overflow: _expanded
                                  ? null
                                  : TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.25,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          if (summary.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              summary,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _CurriculumArrow(
                      expanded: _expanded,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          _CurriculumReveal(
            expanded: _expanded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hours.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                    child: _StudyHours(entries: hours),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    indent: 14,
                    endIndent: 14,
                    color: AppColors.divider,
                  ),
                ],
                InkWell(
                  onTap: () => _openSyllabus(context, widget.list, discipline),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.studentUiOpenCurriculumSyllabus,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _hourLabelFontSize = 13.0;

class _StudyHours extends StatelessWidget {
  const _StudyHours({required this.entries});

  final List<StudyHourEntry> entries;

  @override
  Widget build(BuildContext context) {
    const spacing = 12.0;
    final scaledLabelSize = MediaQuery.textScalerOf(context)
        .scale(_hourLabelFontSize);
    final minWidth = math.max(48.0, scaledLabelSize * 4);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = math.min(
          entries.length,
          math.max(
            1,
            ((constraints.maxWidth + spacing) / (minWidth + spacing)).floor(),
          ),
        );
        return Column(
          children: [
            for (var start = 0; start < entries.length; start += columns) ...[
              if (start > 0) const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, entry)
                      in entries.skip(start).take(columns).indexed) ...[
                    if (index > 0) const SizedBox(width: spacing),
                    Expanded(child: _StudyHourColumn(entry: entry)),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _StudyHourColumn extends StatelessWidget {
  const _StudyHourColumn({required this.entry});

  final StudyHourEntry entry;

  @override
  Widget build(BuildContext context) {
    final value = localizedNumber(context, entry.hours);
    final hours = context.l10n.studentUiHourValue(value);
    return Semantics(
      label: '${entry.spoken}, $hours',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            entry.label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: _hourLabelFontSize,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

Future<void> _openSyllabus(
  BuildContext context,
  StudentSyllabusList list,
  CurriculumDiscipline discipline,
) async {
  final syllabi = discipline.syllabi;
  final l10n = context.l10n;
  if (syllabi.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.studentUiSyllabusNotApproved)));
    return;
  }
  final chosen = syllabi.length == 1
      ? syllabi.single
      : await showModalBottomSheet<CurriculumSyllabusRef>(
          context: context,
          showDragHandle: true,
          builder: (_) => _SyllabusPicker(syllabi: syllabi),
        );
  if (chosen == null || !context.mounted) return;
  final subject = discipline.subjectName ?? l10n.studentUiSubject;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SyllabusDetailsScreen(
        syllabusId: chosen.syllabusIdEnc,
        subject: subject,
        enrollmentTypeId: list.enrollmentTypeIdEnc,
      ),
    ),
  );
}

class _SyllabusPicker extends StatelessWidget {
  const _SyllabusPicker({required this.syllabi});

  final List<CurriculumSyllabusRef> syllabi;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Text(
            context.l10n.studentUiChooseSyllabus,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        for (final (index, syllabus) in syllabi.indexed)
          ListTile(
            leading: const Icon(
              Icons.menu_book_outlined,
              color: AppColors.primary,
            ),
            title: Text(_syllabusLabel(context, syllabus, index)),
            onTap: () => Navigator.of(context).pop(syllabus),
          ),
      ],
    ),
  );
}

String _syllabusLabel(
  BuildContext context,
  CurriculumSyllabusRef syllabus,
  int index,
) {
  final l10n = context.l10n;
  final language = syllabusLanguageLabel(context, syllabus.languageTrack);
  final author = syllabus.authorNames.isEmpty
      ? null
      : syllabus.authorNames.first;
  final parts = [language, author].whereType<String>();
  if (parts.isEmpty) {
    return l10n.studentUiSyllabusNumber(localizedNumber(context, index + 1));
  }
  return parts.join(' · ');
}
