import 'package:flutter/material.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';

String studentSemesterName(BuildContext context, String value) =>
    context.l10n.studentUiSemesterNumber(localizedNumericText(context, value));

String studentTermName(BuildContext context, String value) =>
    num.tryParse(value) == null ? value : studentSemesterName(context, value);

String studentCredits(BuildContext context, String value) {
  final number = num.tryParse(value.replaceAll(',', '.'));
  final l10n = context.l10n;
  return number == null || !number.isFinite
      ? l10n.studentUiCreditValue(value)
      : l10n.studentUiCreditCount(number);
}

String studentLessonType(BuildContext context, int code) {
  final l10n = context.l10n;
  return switch (code) {
    0 => l10n.studentUiLecture,
    1 => l10n.studentUiPractice,
    2 => l10n.studentUiLaboratory,
    3 => l10n.studentUiSeminar,
    _ => l10n.studentUiLessonTypeUnknown,
  };
}

String studentSyllabusActivity(BuildContext context, int code) {
  final l10n = context.l10n;
  return switch (code) {
    0 => l10n.studentUiLectures,
    1 => l10n.studentUiPracticalClasses,
    2 => l10n.studentUiLaboratoryClasses,
    3 => l10n.studentUiIndependentWork,
    4 => l10n.studentUiTeacherGuidedWork,
    _ => l10n.studentUiOtherClasses,
  };
}

String studentWeekError(BuildContext context, String code) {
  final status = int.tryParse(code.replaceFirst('http:', ''));
  final l10n = context.l10n;
  return status == null
      ? l10n.studentUiWeekLoadFailed
      : l10n.studentUiWeekHttpFailed(status);
}
