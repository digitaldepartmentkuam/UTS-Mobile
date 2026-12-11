part of '../syllabus_details_screen.dart';

class _SyllabusContent extends StatelessWidget {
  const _SyllabusContent({
    required this.subject,
    required this.syllabus,
    required this.view,
  });

  final String subject;
  final SyllabusDetails syllabus;
  final SyllabusEnrollmentView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        _DocumentHeader(subject: subject, syllabus: syllabus, view: view),
        _SectionCard(
          number: 1,
          title: l10n.studentUiGeneralInfo,
          icon: Icons.info_outline_rounded,
          child: _GeneralInfo(syllabus: syllabus),
        ),
        _SectionCard(
          number: 2,
          title: l10n.studentUiCurriculumExtract,
          icon: Icons.view_list_outlined,
          child: _listOrEmpty(
            view.planEntries,
            (entry) => _PlanEntryTile(entry: entry),
          ),
        ),
        _SectionCard(
          number: 3,
          title: l10n.studentUiTeachers,
          icon: Icons.people_outline_rounded,
          child: _listOrEmpty(syllabus.instructors, (person) {
            final l10n = context.l10n;
            return _SubCard(
              title: person.fullName ?? l10n.studentUiTeacher,
              subtitle: person.role == 0
                  ? l10n.studentUiSyllabusAuthor
                  : l10n.studentUiTeacher,
              icon: Icons.person_outline_rounded,
            );
          }),
        ),
        _SectionCard(
          number: 4,
          title: l10n.studentUiLearningOutcomes,
          icon: Icons.flag_outlined,
          child: _listOrEmpty(
            syllabus.outcomes,
            (outcome) => _SubCard(
              title: outcome.code ?? context.l10n.studentUiLearningOutcome,
              subtitle: outcome.description ?? '',
              icon: Icons.check_circle_outline_rounded,
            ),
          ),
        ),
        _SectionCard(
          number: 5,
          title: l10n.studentUiAssessment,
          icon: Icons.assessment_outlined,
          child: _listOrEmpty(
            syllabus.assessments,
            (item) => _assessmentTile(context, item),
          ),
        ),
        _SectionCard(
          number: 6,
          title: l10n.studentUiLiterature,
          icon: Icons.local_library_outlined,
          child: _listOrEmpty(
            syllabus.literature,
            (book) => _SubCard(
              title: _literatureTypeLabel(context, book.type),
              subtitle: book.citation ?? book.title ?? '',
              icon: Icons.menu_book_outlined,
            ),
          ),
        ),
        _SectionCard(
          number: 7,
          title: l10n.studentUiExtraInfo,
          icon: Icons.notes_rounded,
          child: _ExtraInfo(syllabus: syllabus),
        ),
        _SectionCard(
          number: 8,
          title: l10n.studentUiTopicPlan,
          icon: Icons.topic_outlined,
          child: _TopicSection(view: view),
        ),
      ],
    );
  }
}
