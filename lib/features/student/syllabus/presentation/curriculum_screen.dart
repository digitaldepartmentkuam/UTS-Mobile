import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _cream = Color(0xFFF4F2ED);

/// Учебный план года: дисциплины по семестрам, часы сразу на карточке.
/// Открытие дисциплины открывает её утверждённый силлабус.
class CurriculumScreen extends ConsumerStatefulWidget {
  const CurriculumScreen({super.key});

  @override
  ConsumerState<CurriculumScreen> createState() => _CurriculumScreenState();
}

class _CurriculumScreenState extends ConsumerState<CurriculumScreen> {
  int? _semester;
  bool _chosen = false;

  List<int?> _pages(StudentSyllabusList list) => curriculumSemesters(list);

  int? _visible(StudentSyllabusList list) {
    final pages = _pages(list);
    if (pages.isEmpty) return null;
    if (_chosen && pages.contains(_semester)) return _semester;
    final current = list.currentSemester;
    if (current != null && pages.contains(current)) return current;
    return pages.first;
  }

  void _move(StudentSyllabusList list, int delta) {
    final pages = _pages(list);
    final index = pages.indexOf(_visible(list));
    final next = index + delta;
    if (index < 0 || next < 0 || next >= pages.length) return;
    setState(() {
      _semester = pages[next];
      _chosen = true;
    });
  }

  void _goCurrent(StudentSyllabusList list) {
    final current = list.currentSemester;
    if (current == null || !_pages(list).contains(current)) return;
    setState(() {
      _semester = current;
      _chosen = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(curriculumProvider);
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        title: Text(context.l10n.studentUiCurriculum),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: plan.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) {
          final l10n = context.l10n;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.account_tree_outlined,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.studentUiCurriculumLoadFailed),
                  TextButton(
                    onPressed: () => ref.invalidate(curriculumProvider),
                    child: Text(l10n.studentUiRetry),
                  ),
                ],
              ),
            ),
          );
        },
        data: (list) {
          final pages = _pages(list);
          final semester = _visible(list);
          final index = pages.indexOf(semester);
          return _PlanBody(
            list: list,
            semester: semester,
            canGoBack: index > 0,
            canGoForward: index >= 0 && index < pages.length - 1,
            onPrevious: () => _move(list, -1),
            onNext: () => _move(list, 1),
            onCurrent:
                list.currentSemester != null &&
                    semester != list.currentSemester &&
                    pages.contains(list.currentSemester)
                ? () => _goCurrent(list)
                : null,
          );
        },
      ),
    );
  }
}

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
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: const Color(0x99111111)),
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
                          color: Color(0xFF111111),
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _disciplineCount(context, count),
                        style: const TextStyle(
                          color: Color(0x9E111111),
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
      disabledBackgroundColor: const Color(0x0D111111),
      disabledForegroundColor: const Color(0x66111111),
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
        (l10n.studentUiLectures, localizedNumber(context, value)),
      if (discipline.seminars case final value?)
        (l10n.studentUiPractice, localizedNumber(context, value)),
      if (discipline.labs case final value?)
        (l10n.studentUiLabAbbreviation, localizedNumber(context, value)),
      if (discipline.srsp case final value?)
        (l10n.studentUiIndependentWithTeacher, localizedNumber(context, value)),
      if (discipline.srs case final value?)
        (l10n.studentUiIndependentStudy, localizedNumber(context, value)),
    ];
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        key: Key(
          'curriculum-${discipline.subjectIdEnc}-${discipline.semester ?? 'x'}',
        ),
        onTap: () => _openSyllabus(context, list, discipline),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0x99111111),
                  ),
                ],
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(summary, style: Theme.of(context).textTheme.bodyMedium),
              ],
              if (hours.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    for (final (label, value) in hours)
                      Text(
                        '$label $value',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF111111),
                        ),
                      ),
                  ],
                ),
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
  final language = switch (syllabus.languageTrack) {
    0 => l10n.studentUiKazakh,
    1 => l10n.studentUiRussian,
    2 => l10n.studentUiEnglish,
    _ => null,
  };
  final author = syllabus.authorNames.isEmpty
      ? null
      : syllabus.authorNames.first;
  final parts = [language, author].whereType<String>();
  if (parts.isEmpty) {
    return l10n.studentUiSyllabusNumber(localizedNumber(context, index + 1));
  }
  return parts.join(' · ');
}
