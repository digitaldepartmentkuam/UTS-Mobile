part of 'lesson_card.dart';

String examCaption(BuildContext context, ExamSession exam) {
  final l = context.l10n;
  final form =
      exam.formName(Localizations.localeOf(context).languageCode)?.trim() ?? '';
  return switch (form.toLowerCase()) {
    '' || 'экзамен' || 'емтихан' || 'exam' => l.scheduleExam,
    'письменно' ||
    'письменный' ||
    'письменная' ||
    'письменный экзамен' ||
    'жазбаша' ||
    'written' => l.scheduleWrittenExam,
    'устно' ||
    'устный' ||
    'устная' ||
    'устный экзамен' ||
    'ауызша' ||
    'oral' => l.scheduleOralExam,
    'тест' ||
    'тестирование' ||
    'тестілеу' ||
    'test' ||
    'testing' => l.scheduleTesting,
    _ => form,
  };
}

class ExamCard extends StatelessWidget {
  const ExamCard({
    super.key,
    required this.exam,
    required this.dashboard,
    required this.onTap,
  });
  final ExamSession exam;
  final bool dashboard;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final accent = _lessonAccent(context);
    final cancelled = exam.state == TimetableSessionState.cancelled;
    final caption = examCaption(context, exam);
    final status = cancelled
        ? l.studentUiLessonCancelled
        : exam.changed
        ? l.scheduleExamChanged
        : null;
    final room = exam.roomName?.trim() ?? '';
    final subject = exam.subjectName ?? '—';
    final theme = Theme.of(context);
    final statusLabel = status == null
        ? null
        : Text(
            status,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cancelled ? theme.colorScheme.error : accent,
              fontWeight: FontWeight.w600,
            ),
          );
    return _LessonRow(
      sessionId: exam.idEnc,
      caption: caption,
      subject: subject,
      cancelled: cancelled,
      start: formatClockTime(exam.slot.startTime),
      end: formatClockTime(exam.slot.endTime),
      location: room.isEmpty ? '—' : room,
      accent: accent,
      statuses: [
        if (statusLabel != null) ...[const SizedBox(height: 4), statusLabel],
      ],
      trailing: dashboard
          ? ExcludeSemantics(
              child: Icon(Icons.assignment_outlined, color: accent, size: 25),
            )
          : _detailsChevron(context),
      onTap: onTap,
    );
  }
}
