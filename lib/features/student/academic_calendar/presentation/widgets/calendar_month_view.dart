import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../domain/academic_calendar.dart';
import '../calendar_formatters.dart';

class CalendarMonthView extends StatelessWidget {
  const CalendarMonthView({
    super.key,
    required this.month,
    required this.calendar,
    required this.types,
    this.selected,
    this.onSelect,
    this.onMonthChanged,
    this.mini = false,
  });
  final DateTime month;
  final AcademicCalendar calendar;
  final List<AcademicPeriodType> types;
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelect, onMonthChanged;
  final bool mini;
  static const _dotSize = 4.0;
  static const _maxDots = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final first = DateTime.utc(month.year, month.month);
    final offset = first.weekday - DateTime.monday;
    final days = DateTime.utc(month.year, month.month + 1, 0).day;
    final rows = ((offset + days) / DateTime.daysPerWeek).ceil();
    final weekdays = MaterialLocalizations.of(context).narrowWeekdays;
    final today = calendarDay(DateTime.now());
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (!mini)
              IconButton(
                tooltip: l10n.acPreviousMonth,
                onPressed: () => onMonthChanged?.call(
                  DateTime.utc(month.year, month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
            Expanded(
              child: Text(
                DateFormat.yMMMM(locale).format(month),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: mini ? 12 : 16,
                ),
              ),
            ),
            if (!mini)
              IconButton(
                tooltip: l10n.acNextMonth,
                onPressed: () => onMonthChanged?.call(
                  DateTime.utc(month.year, month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Table(
          children: [
            TableRow(
              children: [
                for (var d = 1; d <= DateTime.daysPerWeek; d++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      weekdays[d % DateTime.daysPerWeek],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: mini ? 10 : 12,
                      ),
                    ),
                  ),
              ],
            ),
            for (var row = 0; row < rows; row++)
              TableRow(
                children: [
                  for (var col = 0; col < DateTime.daysPerWeek; col++)
                    if (row * DateTime.daysPerWeek + col - offset + 1
                        case final day when day > 0 && day <= days)
                      _day(
                        context,
                        DateTime.utc(month.year, month.month, day),
                        today,
                      )
                    else
                      const SizedBox.shrink(),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _day(BuildContext context, DateTime date, DateTime today) {
    final periods = calendar.on(date);
    final exceptions = calendar.exceptionsOn(date);
    final colors = periods.map((p) => periodColor(p.type, types)).toList();
    final isSelected = date == selected;
    final isToday = date == today;
    final label = [
      calendarDateLabel(context, date),
      ...periods.map((p) => periodName(context, p.type, types)),
      ...exceptions.map((e) => e.name ?? context.l10n.acException),
    ].join(', ');
    return Semantics(
      label: label,
      selected: isSelected,
      button: !mini,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onSelect == null ? null : () => onSelect!(date),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            margin: const EdgeInsets.all(1),
            padding: EdgeInsets.symmetric(vertical: mini ? 3 : 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: isSelected ? AppColors.primaryContainer : null,
              border: isToday ? Border.all(color: AppColors.primary) : null,
            ),
            child: Column(
              children: [
                Text(
                  localizedNumber(context, date.day),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: mini ? 10 : 13,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected || isToday
                        ? AppColors.primary
                        : AppColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: _dotSize,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final color in colors.take(_maxDots))
                        Container(
                          width: _dotSize,
                          height: _dotSize,
                          margin: const EdgeInsets.symmetric(horizontal: .5),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                      if (colors.length > _maxDots)
                        const Icon(Icons.more_horiz, size: _dotSize + 2),
                      if (exceptions.isNotEmpty)
                        const Icon(
                          Icons.star_outline,
                          size: _dotSize + 2,
                          color: AppColors.text,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
