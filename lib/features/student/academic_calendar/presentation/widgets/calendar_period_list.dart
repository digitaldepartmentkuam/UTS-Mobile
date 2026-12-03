import 'package:flutter/material.dart';

import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../domain/academic_calendar.dart';
import '../calendar_formatters.dart';
import 'current_period_card.dart';

class CalendarPeriodList extends StatefulWidget {
  const CalendarPeriodList({
    super.key,
    required this.calendar,
    required this.types,
  });
  final AcademicCalendar calendar;
  final List<AcademicPeriodType> types;
  @override
  State<CalendarPeriodList> createState() => _CalendarPeriodListState();
}

class _CalendarPeriodListState extends State<CalendarPeriodList> {
  int? _type;
  String _term = 'all';
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final calendar = widget.calendar;
    final today = calendarDay(DateTime.now());
    final periods = calendar.periods
        .where(
          (p) =>
              (_type == null || p.type == _type) &&
              (_term == 'all' ||
                  (_term == 'none' ? p.termId == null : p.termId == _term)),
        )
        .toList();
    final groups = [
      (l10n.acPast, periods.where((p) => p.end.isBefore(today))),
      (l10n.acCurrent, periods.where((p) => p.contains(today))),
      (l10n.acUpcoming, periods.where((p) => p.start.isAfter(today))),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButton<int>(
          key: const Key('calendar-type-filter'),
          itemHeight: null,
          isExpanded: true,
          value: _type,
          hint: Text(l10n.acAllTypes),
          items: [
            DropdownMenuItem(value: null, child: Text(l10n.acAllTypes)),
            for (final type in calendar.periods.map((p) => p.type).toSet())
              DropdownMenuItem(
                value: type,
                child: Text(
                  periodName(context, type, widget.types),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => setState(() => _type = value),
        ),
        DropdownButton<String>(
          key: const Key('calendar-term-filter'),
          itemHeight: null,
          isExpanded: true,
          value: _term,
          items: [
            DropdownMenuItem(value: 'all', child: Text(l10n.acAllTerms)),
            DropdownMenuItem(value: 'none', child: Text(l10n.acNoTerm)),
            for (final term in calendar.terms)
              DropdownMenuItem(
                value: term.id,
                child: Text(
                  l10n.acSemester(localizedNumber(context, term.semester)),
                ),
              ),
          ],
          onChanged: (value) => setState(() => _term = value ?? 'all'),
        ),
        if (periods.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.acNoMatches),
          ),
        for (final (title, group) in groups)
          if (group.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final period in group)
              CalendarPeriodCard(
                period: period,
                calendar: calendar,
                types: widget.types,
              ),
          ],
      ],
    );
  }
}
