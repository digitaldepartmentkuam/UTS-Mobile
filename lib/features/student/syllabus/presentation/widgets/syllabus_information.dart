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

class _PlanEntryTile extends StatelessWidget {
  const _PlanEntryTile({required this.entry});
  final SyllabusPlanEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final yearAndSemester = [
      if (entry.courseYear case final year?)
        l10n.studentUiYearNumber(localizedNumericText(context, year)),
      if (entry.semester case final semester?)
        studentSemesterName(context, semester),
    ].join(' · ');
    final control = entry.controlFormLabel;
    return _GlassTile(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white.withValues(alpha: .58),
      borderRadius: BorderRadius.circular(16),
      borderColor: Colors.white.withValues(alpha: .85),
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        leading: const Icon(
          Icons.calendar_month_outlined,
          size: 18,
          color: AppColors.primary,
        ),
        title: Text(
          yearAndSemester.isEmpty ? l10n.studentUiExtract : yearAndSemester,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        subtitle: control == null
            ? null
            : Text(
                l10n.studentUiAssessmentForm(control),
                style: const TextStyle(fontSize: 11),
              ),
        children: [
          _FactGrid(
            items: [
              if (entry.lectureHours case final value?)
                (l10n.studentUiLectures, _hours(context, value)),
              if (entry.practiceHours case final value?)
                (l10n.studentUiPractice, _hours(context, value)),
              if (entry.labHours case final value?)
                (l10n.studentUiLabs, _hours(context, value)),
              if (entry.sropHours case final value?)
                (l10n.studentUiIndependentWithTeacher, _hours(context, value)),
              if (entry.sroHours case final value?)
                (l10n.studentUiIndependentStudy, _hours(context, value)),
              if (entry.maxHours case final value?)
                (l10n.studentUiTotalHours, _hours(context, value)),
              if (entry.maxTotalPoints case final value?)
                (l10n.studentUiMaxPoints, localizedNumber(context, value)),
              if (entry.credits case final value?)
                (l10n.studentUiCredits, localizedNumber(context, value)),
            ],
          ),
        ],
      ),
    );
  }
}
