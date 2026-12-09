part of '../curriculum_screen.dart';

class _DisciplineCard extends StatelessWidget {
  const _DisciplineCard({required this.list, required this.discipline});

  final StudentSyllabusList list;
  final CurriculumDiscipline discipline;

  @override
  Widget build(BuildContext context) {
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
      child: InkWell(
        key: Key(
          'curriculum-${discipline.subjectIdEnc}-${discipline.semester ?? 'x'}',
        ),
        onTap: () => _openSyllabus(context, list, discipline),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  summary,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (hours.isNotEmpty) ...[
                const SizedBox(height: 8),
                StudyHoursStrip(entries: hours),
              ],
            ],
          ),
        ),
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
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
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
            title: Text(
              _syllabusLabel(context, syllabus, index),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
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
