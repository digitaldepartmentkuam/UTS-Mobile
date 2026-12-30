part of '../grade_journal_screen.dart';

/// Сводка дисциплины: оценки, допуск, экзамен и пропуски.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.subject, required this.minimum});

  final AttestationSubject subject;
  final int? minimum;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final known = !subject.unavailable;
    final missed = subject.missed ?? 0;
    final madeUp = subject.madeUp ?? 0;
    // После экзамена допуск и дата уже не важны.
    final examAhead = subject.exam == null && !subject.isClosed;
    final failed = subject.admitted == false;
    // Без допуска дата экзамена только противоречила бы ему.
    final exam = examAhead && !failed
        ? gradesExamLine(context, subject)
        : null;
    final reason = subject.isClosed || subject.finalMark != null
        ? null
        : gradesBlockReason(context, subject, minimum);
    final showMissed = known && missed > 0;
    const secondary = TextStyle(
      fontSize: 13,
      height: 1.4,
      color: AppColors.textSecondary,
    );
    return StudentGlassCard(
      key: const Key('grades-summary'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GradeRing(subject: subject, minimum: minimum, size: 84),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gradesSubjectName(l, subject),
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      if (subject.teachers.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(subject.teachers.join(', '), style: secondary),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GradeBars([
              if (known) ...[
                (l.gradesRk1, subject.first),
                (l.gradesRk2, subject.second),
                // Пока итога нет, рейтинг уже показывает кольцо.
                if (subject.finalMark != null) (l.gradesRating, subject.rating),
              ],
              if (subject.exam != null || !failed) (l.gradesExam, subject.exam),
            ]),
            if (!known ||
                failed ||
                (examAhead && subject.admitted == true) ||
                exam != null ||
                showMissed)
              const SizedBox(height: 12),
            if (!known) Text(l.gradesUnavailable, style: secondary),
            if (failed) ...[
              Text(
                l.gradesNotAdmitted,
                style: secondary.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (reason != null) Text(reason, style: secondary),
            ] else if (examAhead && subject.admitted == true)
              Text(
                l.gradesAdmitted,
                style: secondary.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (exam != null) Text(exam, style: secondary),
            if (showMissed)
              Text(
                // «отработано: 0» подсказывает, что ещё можно исправить.
                l.gradesMissed(
                  localizedNumber(context, missed),
                  localizedNumber(context, madeUp),
                ),
                style: secondary,
              ),
          ],
        ),
      ),
    );
  }
}
