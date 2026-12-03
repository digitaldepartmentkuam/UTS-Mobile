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
  static const _gap = 12.0;
  static const _minMonthWidth = 150.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
      final columns = (constraints.maxWidth / (_minMonthWidth * scale + _gap))
          .floor()
          .clamp(1, 4);
      final width = (constraints.maxWidth - _gap * (columns - 1)) / columns;
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final month in calendar.months(year))
            SizedBox(
              width: width,
              child: StudentGlassCard(
                child: InkWell(
                  onTap: () => onMonth(month),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: CalendarMonthView(
                      month: month,
                      calendar: calendar,
                      types: types,
                      mini: true,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
