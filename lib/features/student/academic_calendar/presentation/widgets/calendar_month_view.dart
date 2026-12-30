import 'package:material_ui/material_ui.dart';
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
  static const _gap = 4.0;
  static const _cellRadius = 10.0;
  static const _cellMargin = 1.0;
  static const _cellPadding = 6.0;
  static const _miniCellPadding = 3.0;
  static const _dayFont = 13.0;
  static const _miniFont = 10.0;
  static const _weekdayFont = 11.0;
  static const _miniWeekdayFont = 9.0;
  static const _titleFont = 16.0;
  static const _miniTitleFont = 12.0;
  static const _titleLineHeight = 1.4;
  static const _miniTitleLines = 2;
  static const _miniRows = 6;
  static const _markerHeight = 6.0;
  static const _miniMarkerHeight = 4.0;
  static const _maxMarkers = 3;
  static const _miniMaxMarkers = 2;
  static const _todayBorder = 2.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final first = DateTime.utc(month.year, month.month);
    final offset = first.weekday - DateTime.monday;
    final monday = first.subtract(Duration(days: offset));
    final days = DateTime.utc(month.year, month.month + 1, 0).day;
    final rows = mini
        ? _miniRows
        : ((offset + days) / DateTime.daysPerWeek).ceil();
    final today = calendarDay(DateTime.now());
    final title = Text(
      DateFormat.yMMMM(locale).format(month),
      textAlign: TextAlign.center,
      maxLines: mini ? _miniTitleLines : null,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        height: _titleLineHeight,
        fontSize: mini ? _miniTitleFont : _titleFont,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mini)
          SizedBox(
            height:
                MediaQuery.textScalerOf(context).scale(_miniTitleFont) *
                _titleLineHeight *
                _miniTitleLines,
            child: Center(child: title),
          )
        else
          Row(
            children: [
              IconButton(
                tooltip: l10n.acPreviousMonth,
                onPressed: () => onMonthChanged?.call(
                  DateTime.utc(month.year, month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left, color: AppColors.primary),
              ),
              Expanded(child: title),
              IconButton(
                tooltip: l10n.acNextMonth,
                onPressed: () => onMonthChanged?.call(
                  DateTime.utc(month.year, month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right, color: AppColors.primary),
              ),
            ],
          ),
        Table(
          children: [
            TableRow(
              children: [
                for (var d = 0; d < DateTime.daysPerWeek; d++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: _gap),
                    child: Semantics(
                      label: DateFormat.EEEE(locale)
                          .format(monday.add(Duration(days: d))),
                      excludeSemantics: true,
                      child: Text(
                        DateFormat.E(locale)
                            .format(monday.add(Duration(days: d))),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: mini ? _miniWeekdayFont : _weekdayFont,
                        ),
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
                      _cell(context),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, {DateTime? date, DateTime? today}) {
    final isToday = date != null && date == today;
    final isSelected = date != null && date == selected;
    final periods = date == null ? <CalendarPeriod>[] : calendar.on(date);
    final exceptions = date == null
        ? <CalendarException>[]
        : calendar.exceptionsOn(date);
    final limit = mini ? _miniMaxMarkers : _maxMarkers;
    final markerHeight = mini ? _miniMarkerHeight : _markerHeight;
    final colors = periods.map((p) => periodColor(p.type, types)).toList();
    return Container(
      key: date == null
          ? null
          : ValueKey('calendar-day-${date.toIso8601String()}'),
      margin: const EdgeInsets.all(_cellMargin),
      padding: EdgeInsets.symmetric(
        vertical: mini ? _miniCellPadding : _cellPadding,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_cellRadius),
        color: isSelected ? AppColors.primary : null,
        border: Border.all(
          width: _todayBorder,
          color: isToday
              ? (isSelected ? AppColors.onPrimary : AppColors.primary)
              : AppColors.primary.withValues(alpha: 0),
        ),
      ),
      child: Column(
        children: [
          Text(
            date == null ? '' : localizedNumber(context, date.day),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: mini ? _miniFont : _dayFont,
              fontWeight: isToday || isSelected
                  ? FontWeight.w800
                  : FontWeight.w500,
              color: isSelected ? AppColors.onPrimary : AppColors.text,
            ),
          ),
          const SizedBox(height: _gap),
          SizedBox(
            height: markerHeight,
            child: Row(
              children: [
                for (final color in colors.take(limit))
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: _cellMargin,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(markerHeight),
                        border: isSelected
                            ? Border.all(color: AppColors.onPrimary)
                            : null,
                      ),
                    ),
                  ),
                if (colors.length > limit)
                  Expanded(
                    child: FittedBox(
                      child: Icon(
                        Icons.more_horiz,
                        color: isSelected
                            ? AppColors.onPrimary
                            : AppColors.text,
                      ),
                    ),
                  ),
                if (exceptions.isNotEmpty)
                  Expanded(
                    child: FittedBox(
                      child: Icon(
                        Icons.event_note_outlined,
                        color: isSelected
                            ? AppColors.onPrimary
                            : AppColors.text,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _day(BuildContext context, DateTime date, DateTime today) {
    final label = [
      calendarDateLabel(context, date),
      ...calendar.on(date).map((p) => periodName(context, p.type, types)),
      ...calendar
          .exceptionsOn(date)
          .map((e) => e.name ?? context.l10n.acException),
    ].join(', ');
    return Semantics(
      label: label,
      value: date == today ? context.l10n.acToday : null,
      selected: date == selected,
      button: onSelect != null,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onSelect == null ? null : () => onSelect!(date),
          borderRadius: BorderRadius.circular(_cellRadius),
          child: _cell(context, date: date, today: today),
        ),
      ),
    );
  }
}
