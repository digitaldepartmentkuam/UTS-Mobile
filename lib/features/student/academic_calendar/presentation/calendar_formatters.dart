import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../domain/academic_calendar.dart';
import '../domain/academic_calendar_failure.dart';

Color calendarTypeColor(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) {
    return AppColors.textSecondary;
  }
  return Color(int.parse(hex.substring(1), radix: 16) | 0xff000000);
}

String periodName(
  BuildContext context,
  int type,
  List<AcademicPeriodType> types,
) {
  final l10n = context.l10n;
  final option = types.where((t) => t.value == type).firstOrNull;
  if (option == null) return l10n.acUnknownType(localizedNumber(context, type));
  final name = option.name(Localizations.localeOf(context).languageCode);
  return option.isActive ? name : '$name · ${l10n.acInactive}';
}

Color periodColor(int type, List<AcademicPeriodType> types) =>
    calendarTypeColor(types.where((t) => t.value == type).firstOrNull?.color);

String calendarDateLabel(BuildContext context, DateTime date) =>
    localizedDate(context, date.toIso8601String().substring(0, 10))!;
String calendarRangeLabel(BuildContext context, CalendarRange range) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final withYear = DateFormat.yMMMd(locale);
  if (range.start == range.end) return withYear.format(range.start);
  final start = range.start.year == range.end.year
      ? DateFormat.MMMd(locale).format(range.start)
      : withYear.format(range.start);
  return '$start – ${withYear.format(range.end)}';
}

String calendarError(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error is AcademicCalendarFailure
      ? error.kind
      : CalendarFailureKind.unknown) {
    CalendarFailureKind.invalidRequest => l10n.acInvalidRequest,
    CalendarFailureKind.unauthorized => l10n.acUnauthorized,
    CalendarFailureKind.unavailable => l10n.acUnavailable,
    CalendarFailureKind.unassigned => l10n.acUnassigned,
    CalendarFailureKind.groupUnresolved => l10n.acGroup,
    CalendarFailureKind.rateLimited => l10n.acRateLimit,
    CalendarFailureKind.server => l10n.acServer,
    CalendarFailureKind.offline => l10n.acOffline,
    CalendarFailureKind.timeout => l10n.acTimeout,
    CalendarFailureKind.malformed => l10n.acMalformed,
    _ => l10n.acError,
  };
}
