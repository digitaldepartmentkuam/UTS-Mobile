import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';
export 'app_localizations.dart';

/// Presentation helpers over Flutter's generated localization catalogue.
extension StudentLocalizationContext on BuildContext {
  AppLocalizations get studentL10n => AppLocalizations.of(this)!;
}

String studentNumber(BuildContext context, num value) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag())
        .format(value);

String studentTime(BuildContext context, String value) {
  final parts = value.split(':');
  final hour = parts.isEmpty ? null : int.tryParse(parts[0]);
  final minute = parts.length < 2 ? null : int.tryParse(parts[1]);
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return value;
  }
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay(hour: hour, minute: minute),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

String studentNumericText(BuildContext context, String value) {
  final number = num.tryParse(value.replaceAll(',', '.'));
  return number == null || !number.isFinite
      ? value
      : studentNumber(context, number);
}

String? studentSyllabusDate(BuildContext context, String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final date = DateTime.tryParse(value);
  return date == null
      ? value
      : DateFormat.yMd(Localizations.localeOf(context).toLanguageTag())
            .format(date);
}

String studentSemesterName(BuildContext context, String value) => context
    .studentL10n
    .studentUiSemesterNumber(studentNumericText(context, value));

String studentTermName(BuildContext context, String value) =>
    num.tryParse(value) == null ? value : studentSemesterName(context, value);

String studentCredits(BuildContext context, String value) {
  final number = num.tryParse(value.replaceAll(',', '.'));
  return number == null || !number.isFinite
      ? context.studentL10n.studentUiCreditValue(value)
      : context.studentL10n.studentUiCreditCount(number);
}

String studentLessonType(BuildContext context, int code) => switch (code) {
  0 => context.studentL10n.studentUiLecture,
  1 => context.studentL10n.studentUiPractice,
  2 => context.studentL10n.studentUiLaboratory,
  3 => context.studentL10n.studentUiSeminar,
  _ => context.studentL10n.studentUiLessonTypeUnknown,
};

String studentSyllabusActivity(BuildContext context, int code) =>
    switch (code) {
      0 => context.studentL10n.studentUiLectures,
      1 => context.studentL10n.studentUiPracticalClasses,
      2 => context.studentL10n.studentUiLaboratoryClasses,
      3 => context.studentL10n.studentUiIndependentWork,
      4 => context.studentL10n.studentUiTeacherGuidedWork,
      _ => context.studentL10n.studentUiOtherClasses,
    };

String studentWeekError(BuildContext context, String code) {
  final status = int.tryParse(code.replaceFirst('http:', ''));
  return status == null
      ? context.studentL10n.studentUiWeekLoadFailed
      : context.studentL10n.studentUiWeekHttpFailed(status);
}
