import 'package:flutter/material.dart';

import '../../../../../shared/widgets/student_glass_card.dart';
import '../../domain/academic_calendar.dart';
import 'calendar_month_view.dart';

class CalendarYearView extends StatelessWidget {
  const CalendarYearView({
    super.key,
    required this.calendar,
    required this.year,
    required this.types,
    required this.onMonth,
  });
  final AcademicCalendar calendar;
  final CalendarYear year;
  final List<AcademicPeriodType> types;
  final ValueChanged<DateTime> onMonth;
  static const _gap = 8.0;
  static const _padding = 8.0;
  static const _fontSize = 12.0;
  static const _maxColumns = 4;
  static const _minMonthWidth = 156.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale =
          MediaQuery.textScalerOf(context).scale(_fontSize) / _fontSize;
      final columns = (constraints.maxWidth / (_minMonthWidth * scale + _gap))
          .floor()
          .clamp(1, _maxColumns);
      final months = calendar.months(year);
      return Column(
        children: [
          for (var first = 0; first < months.length; first += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: _gap),
                      Expanded(
                        child: first + column < months.length
                            ? StudentGlassCard(
                                key: ValueKey(
                                  'calendar-year-card-${months[first + column]}',
                                ),
                                child: InkWell(
                                  onTap: () => onMonth(months[first + column]),
                                  child: Padding(
                                    padding: const EdgeInsets.all(_padding),
                                    child: CalendarMonthView(
                                      month: months[first + column],
                                      calendar: calendar,
                                      types: types,
                                      mini: true,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
