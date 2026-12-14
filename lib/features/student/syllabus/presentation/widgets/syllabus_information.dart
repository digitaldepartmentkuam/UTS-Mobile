part of '../syllabus_details_screen.dart';

class _GeneralInfo extends StatelessWidget {
  const _GeneralInfo({required this.syllabus});
  final SyllabusDetails syllabus;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final facts = <(String, String)>[
      if (syllabus.credits case final value?) (l10n.studentUiCredits, value),
      if (syllabusLanguageLabel(context, syllabus.languageTrack)
          case final value?)
        (l10n.studentUiLanguageOfInstruction, value),
      if (_deliveryLabel(context, syllabus.deliveryFormat) case final value?)
        (l10n.studentUiDeliveryFormat, value),
      if (_statusLabel(context, syllabus.status) case final value?)
        (l10n.studentUiStatus, value),
      if (syllabus.version case final value?) (l10n.studentUiVersion, value),
    ];
    final relations = <(String, String)>[
      if (syllabus.prerequisites case final value?)
        (l10n.studentUiPrerequisites, value),
      if (syllabus.postRequisites case final value?)
        (l10n.studentUiPostrequisites, value),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FactGrid(items: facts),
        _TextFieldBlock(
          title: l10n.studentUiCourseAim,
          text: syllabus.courseAim,
        ),
        _TextFieldBlock(
          title: l10n.studentUiCourseDescription,
          text: syllabus.description,
        ),
        _FactGrid(items: relations),
      ],
    );
  }
}

class _ExtraInfo extends StatelessWidget {
  const _ExtraInfo({required this.syllabus});
  final SyllabusDetails syllabus;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final blocks = <(String, String?)>[
      (l10n.studentUiCompetencies, syllabus.competencies),
      (l10n.studentUiAssessmentMethods, syllabus.assessmentMethods),
      (l10n.studentUiResearchTasks, syllabus.researchSkillsTasks),
      (l10n.studentUiTeachingApproaches, syllabus.teachingApproaches),
      (l10n.studentUiSpecialNeeds, syllabus.specialNeedsSupport),
      (l10n.studentUiCoursePolicy, syllabus.coursePolicy),
    ];
    final present = blocks.where((block) => block.$2 != null).toList();
    if (present.isEmpty) return const _EmptyText();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, text) in present)
          _TextFieldBlock(title: title, text: text),
      ],
    );
  }
}

String? _planNotes(BuildContext context, SyllabusPlanEntry entry) {
  final l10n = context.l10n;
  final notes = <String>[
    if (entry.credits case final value?) l10n.studentUiCreditCount(value),
    if (entry.maxHours case final value?)
      '${l10n.studentUiTotalHours} ${_hours(context, value)}',
    if (entry.maxTotalPoints case final value?)
      '${l10n.studentUiMaxPoints} ${localizedNumber(context, value)}',
  ];
  if (notes.isEmpty) return null;
  return notes.join(' · ');
}

class _PlanEntryTile extends StatelessWidget {
  const _PlanEntryTile({required this.entry});
  final SyllabusPlanEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final yearAndSemester = [
      if (entry.courseYear case final year?)
        l10n.studentUiYearNumber(localizedNumericText(context, year)),
      if (entry.semester?.trim() case final semester?
          when semester.isNotEmpty)
        studentTermName(context, semester),
    ].join(' · ');
    final control = entry.controlFormLabel;
    return _GlassTile(
      color: Colors.transparent,
      borderRadius: BorderRadius.zero,
      child: AppExpansionTile(
        visualDensity: VisualDensity.compact,
        shape: _noTileBorder,
        collapsedShape: _noTileBorder,
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        leading: const Icon(
          Icons.calendar_month_outlined,
          size: 16,
          color: AppColors.primary,
        ),
        title: Text(
          yearAndSemester.isEmpty ? l10n.studentUiExtract : yearAndSemester,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            height: 1.25,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: control == null
            ? null
            : Text(
                l10n.studentUiAssessmentForm(control),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, height: 1.25),
              ),
        children: [
          StudyHoursStrip(
            entries: [
              if (entry.lectureHours case final value?)
                StudyHourEntry(
                  label: l10n.studentUiHourLectures,
                  spoken: l10n.studentUiLectures,
                  hours: value,
                ),
              if (entry.practiceHours case final value?)
                StudyHourEntry(
                  label: l10n.studentUiHourPractice,
                  spoken: l10n.studentUiPracticalClasses,
                  hours: value,
                ),
              if (entry.labHours case final value?)
                StudyHourEntry(
                  label: l10n.studentUiHourLabs,
                  spoken: l10n.studentUiLaboratoryClasses,
                  hours: value,
                ),
              if (entry.sropHours case final value?)
                StudyHourEntry(
                  label: l10n.studentUiHourSrop,
                  spoken: l10n.studentUiTeacherGuidedWork,
                  hours: value,
                ),
              if (entry.sroHours case final value?)
                StudyHourEntry(
                  label: l10n.studentUiHourSro,
                  spoken: l10n.studentUiIndependentWork,
                  hours: value,
                ),
            ],
          ),
          if (_planNotes(context, entry) case final notes?)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Text(
                notes,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
