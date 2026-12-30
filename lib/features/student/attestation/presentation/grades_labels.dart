// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../grade_journal/domain/grade_journal_models.dart';
import '../domain/attestation_models.dart';
import '../domain/grades_failure.dart';

/// Прочерк вместо отсутствующего значения: `null` — это не 0.
const gradesDash = '—';

/// Оценка как прислал сервер: 80 и 80.0 одинаково, 44.75 — с дробью.
String gradesScore(BuildContext context, num? value) =>
    value == null ? gradesDash : localizedNumber(context, value);

DateTime? _campusDay(String? value) {
  final parts = value?.split('-').map(int.tryParse).toList();
  if (parts == null || parts.length != 3 || parts.contains(null)) return null;
  return DateTime(parts[0]!, parts[1]!, parts[2]!);
}

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// День кампуса `yyyy-MM-dd` без часового пояса: «18 окт.».
String? gradesDay(BuildContext context, String? value) {
  final date = _campusDay(value);
  return date == null ? null : DateFormat.MMMd(_locale(context)).format(date);
}

/// То же с годом и полным месяцем, для деталей занятия.
String? gradesFullDay(BuildContext context, String? value) {
  final date = _campusDay(value);
  return date == null ? null : DateFormat.yMMMMd(_locale(context)).format(date);
}

/// «сент. – дек. 2026»: номер семестра сам по себе повторяется каждый год.
String? gradesTermPeriod(BuildContext context, GradesTerm term) {
  final start = _campusDay(term.dateStart);
  final end = _campusDay(term.dateEnd);
  if (start == null || end == null) return null;
  final month = DateFormat('LLL', _locale(context));
  final from = start.year == end.year
      ? month.format(start)
      : '${month.format(start)} ${start.year}';
  return '$from – ${month.format(end)} ${end.year}';
}

/// «Экзамен 21 дек., тест». `null` — день ещё не известен.
String? gradesExamLine(BuildContext context, AttestationSubject subject) {
  final l = context.l10n;
  final from = gradesDay(context, subject.examFrom);
  if (from == null) return null;
  final to = gradesDay(context, subject.examTo);
  final mode = switch (subject.examMode) {
    ExamMode.oral => l.gradesExamOral,
    ExamMode.test => l.gradesExamTest,
    ExamMode.mixed => l.gradesExamMixed,
    ExamMode.unknown || null => null,
  };
  return l.gradesExamLine(
    [to == null || to == from ? from : '$from – $to', ?mode].join(', '),
  );
}

/// Почему нет допуска. `null` — допуск есть, не решён или причина не видна
/// из оценок: сам допуск решает сервер.
String? gradesBlockReason(
  BuildContext context,
  AttestationSubject subject,
  int? minimum,
) {
  if (subject.admitted != false || subject.unavailable) return null;
  final l = context.l10n;
  final rating = subject.rating;
  if (rating == null) {
    final missing = [
      if (subject.first == null) l.gradesRk1,
      if (subject.second == null) l.gradesRk2,
    ];
    return missing.isEmpty ? null : l.gradesNoMarksFor(missing.join(', '));
  }
  if (minimum == null || rating >= minimum) return null;
  return l.gradesNeedRating(
    localizedNumber(context, rating),
    localizedNumber(context, minimum),
  );
}

String gradesSubjectName(AppLocalizations l, AttestationSubject subject) =>
    subject.subjectName.isEmpty ? l.studentUiSubject : subject.subjectName;

String gradesKindLabel(AppLocalizations l, WorkKind kind) => switch (kind) {
  WorkKind.lecture => l.gradesKindLecture,
  WorkKind.practice => l.gradesKindPractice,
  WorkKind.lab => l.gradesKindLab,
  WorkKind.srsp => l.gradesKindSrsp,
  WorkKind.srs => l.gradesKindSrs,
  WorkKind.unknown => l.gradesKindUnknown,
};

/// «н», «ув», «оп». Незнакомая отметка не показывается.
String? gradesPresenceMark(AppLocalizations l, JournalPresence? presence) =>
    switch (presence) {
      JournalPresence.absent => l.gradesPresenceAbsent,
      JournalPresence.excused => l.gradesPresenceExcused,
      JournalPresence.late => l.gradesPresenceLate,
      JournalPresence.unknown || null => null,
    };

/// Та же отметка словом: для деталей и экранного диктора.
String? gradesPresenceName(AppLocalizations l, JournalPresence? presence) =>
    switch (presence) {
      JournalPresence.absent => l.attendanceStatusAbsent,
      JournalPresence.excused => l.attendanceStatusExcused,
      JournalPresence.late => l.attendanceStatusLate,
      JournalPresence.unknown || null => null,
    };

String gradesRkLabel(AppLocalizations l, int? control) => switch (control) {
  1 => l.gradesRk1,
  2 => l.gradesRk2,
  _ => l.gradesOutsideRk,
};

/// Ошибка загрузки оценок. «Повторить» есть только там, где повтор поможет.
class GradesErrorView extends StatelessWidget {
  const GradesErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.onBackToSubjects,
    this.compact = false,
  });

  final Object error;
  final VoidCallback onRetry;

  /// Для `journal_not_found` в журнале: вернуться и перечитать список.
  final VoidCallback? onBackToSubjects;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final failure = error;
    final kind = failure is GradesFailure
        ? failure.kind
        : GradesFailureKind.unknown;
    final (icon, title) = switch (kind) {
      GradesFailureKind.network || GradesFailureKind.timeout => (
        Icons.cloud_off_outlined,
        l.studentUiNoInternet,
      ),
      GradesFailureKind.notStudent => (
        Icons.lock_outline,
        l.gradesErrorNotStudent,
      ),
      GradesFailureKind.notForApp => (
        Icons.lock_outline,
        l.gradesErrorNotForApp,
      ),
      GradesFailureKind.notFound => (
        Icons.search_off_outlined,
        l.gradesErrorNotFound,
      ),
      GradesFailureKind.temporarilyUnavailable => (
        Icons.schedule_outlined,
        l.gradesErrorTemporary,
      ),
      _ => (Icons.error_outline, l.gradesErrorGeneric),
    };
    final back = kind == GradesFailureKind.notFound ? onBackToSubjects : null;
    final retryable =
        kind != GradesFailureKind.notStudent &&
        kind != GradesFailureKind.notForApp;
    return AppStateView(
      key: const Key('grades-error'),
      compact: compact,
      icon: icon,
      tone: AppStateTone.error,
      title: title,
      actionLabel: back != null
          ? l.gradesBackToSubjects
          : retryable
          ? l.studentUiRetry
          : null,
      onAction: back ?? (retryable ? onRetry : null),
    );
  }
}
