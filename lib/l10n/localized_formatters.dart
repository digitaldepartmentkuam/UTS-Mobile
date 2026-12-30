import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

String localizedNumber(BuildContext context, num value) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag())
        .format(value);

TimeOfDay? parseClockTime(String value) {
  final parts = value.split(':');
  final hour = parts.isEmpty ? null : int.tryParse(parts[0]);
  final minute = parts.length < 2 ? null : int.tryParse(parts[1]);
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return null;
  }
  return TimeOfDay(hour: hour, minute: minute);
}

String formatClockTime(String value) {
  final time = parseClockTime(value);
  if (time == null) return value;
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String localizedTime(BuildContext context, String value) {
  final time = parseClockTime(value);
  if (time == null) return value;
  return MaterialLocalizations.of(context).formatTimeOfDay(
    time,
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

String localizedNumericText(BuildContext context, String value) {
  final number = num.tryParse(value.replaceAll(',', '.'));
  return number == null || !number.isFinite
      ? value
      : localizedNumber(context, number);
}

String? localizedDate(BuildContext context, String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final date = DateTime.tryParse(value);
  return date == null
      ? value
      : DateFormat.yMd(Localizations.localeOf(context).toLanguageTag())
            .format(date);
}
