import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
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
  static const _gap = 8.0;
  static const _filterPadding = 12.0;
  static const _minFilterWidth = 148.0;
  static const _filterRadius = BorderRadius.all(Radius.circular(20));
  static const _fontSize = 14.0;
  static const _minCardWidth = 360.0;

  void _reset() => setState(() {
    _type = null;
    _term = 'all';
  });

  Widget _cards(List<CalendarPeriod> periods, {bool current = false}) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final scale =
              MediaQuery.textScalerOf(context).scale(_fontSize) / _fontSize;
          final columns =
              constraints.maxWidth >= _minCardWidth * scale * 2 + _gap ? 2 : 1;
          final width = (constraints.maxWidth - _gap * (columns - 1)) / columns;
          return Wrap(
            spacing: _gap,
            children: [
              for (final period in periods)
                SizedBox(
                  width: width,
                  child: CalendarPeriodCard(
                    key: ValueKey(
                      'calendar-${current ? 'current' : 'period'}-${period.id}',
                    ),
                    period: period,
                    calendar: widget.calendar,
                    types: widget.types,
                  ),
                ),
            ],
          );
        },
      );

  Widget _heading(String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: _gap),
    child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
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
    periods.sort((a, b) {
      final byDate = a.start.compareTo(b.start);
      if (byDate != 0) return byDate;
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    });
    final current = periods.where((p) => p.contains(today)).toList();
    final past = periods.where((p) => p.end.isBefore(today)).toList();
    final upcoming = <DateTime, List<CalendarPeriod>>{};
    for (final period in periods.where((p) => p.start.isAfter(today))) {
      final month = DateTime.utc(period.start.year, period.start.month);
      (upcoming[month] ??= []).add(period);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final scale =
                MediaQuery.textScalerOf(context).scale(_fontSize) / _fontSize;
            final width =
                constraints.maxWidth >= _minFilterWidth * scale * 2 + _gap
                ? (constraints.maxWidth - _gap) / 2
                : constraints.maxWidth;
            final activeFilters = [_type != null, _term != 'all'];
            final controls = <Widget>[
              DropdownButton<int>(
                key: const Key('calendar-type-filter'),
                itemHeight: null,
                iconEnabledColor: AppColors.primary,
                isExpanded: true,
                isDense: true,
                underline: const SizedBox.shrink(),
                value: _type,
                hint: Text(l10n.acAllTypes),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.acAllTypes)),
                  for (final type
                      in calendar.periods.map((p) => p.type).toSet())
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
                iconEnabledColor: AppColors.primary,
                isExpanded: true,
                isDense: true,
                underline: const SizedBox.shrink(),
                value: _term,
                items: [
                  DropdownMenuItem(value: 'all', child: Text(l10n.acAllTerms)),
                  DropdownMenuItem(value: 'none', child: Text(l10n.acNoTerm)),
                  for (final term in calendar.terms)
                    DropdownMenuItem(
                      value: term.id,
                      child: Text(
                        l10n.acSemester(
                          localizedNumber(context, term.semester),
                        ),
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _term = value ?? 'all'),
              ),
            ];
            return Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (var index = 0; index < controls.length; index++)
                  SizedBox(
                    width: width,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: activeFilters[index]
                            ? AppColors.primaryContainer
                            : AppColors.subtleSurface,
                        borderRadius: _filterRadius,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: _filterPadding,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: kMinInteractiveDimension,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: controls[index],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (_type != null || _term != 'all')
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('calendar-reset-filters'),
              onPressed: _reset,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: Text(l10n.acResetFilters),
            ),
          ),
        if (periods.isEmpty)
          Padding(
            padding: const EdgeInsets.all(_filterPadding),
            child: Text(
              calendar.periods.isEmpty ? l10n.acEmpty : l10n.acNoMatches,
            ),
          ),
        if (current.isNotEmpty) ...[
          _heading(l10n.acCurrent),
          _cards(current, current: true),
        ],
        if (upcoming.isNotEmpty) _heading(l10n.acUpcoming),
        for (final entry in upcoming.entries) ...[
          _heading(
            MaterialLocalizations.of(context).formatMonthYear(entry.key),
          ),
          _cards(entry.value),
        ],
        if (past.isNotEmpty)
          ExpansionTile(
            key: const Key('calendar-completed'),
            tilePadding: EdgeInsets.zero,
            title: Text(
              '${l10n.acPast} (${localizedNumber(context, past.length)})',
            ),
            children: [_cards(past)],
          ),
        if (calendar.terms.isNotEmpty)
          ExpansionTile(
            key: const Key('calendar-weeks-exceptions'),
            tilePadding: EdgeInsets.zero,
            title: Text(l10n.acWeeksAndExceptions),
            children: [
              for (final term in calendar.terms)
                ExpansionTile(
                  key: ValueKey('calendar-term-${term.id}'),
                  title: Text(
                    l10n.acSemester(localizedNumber(context, term.semester)),
                  ),
                  subtitle: Text(calendarRangeLabel(context, term)),
                  children: [
                    for (final week in term.weeks)
                      ListTile(
                        title: Text(
                          l10n.acWeek(localizedNumber(context, week.number)),
                        ),
                        subtitle: Text(calendarRangeLabel(context, week)),
                      ),
                    if (term.exceptions.isNotEmpty) _heading(l10n.acExceptions),
                    for (final exception in term.exceptions)
                      ListTile(
                        title: Text(
                          exception.name?.trim().isNotEmpty == true
                              ? exception.name!
                              : l10n.acException,
                        ),
                        subtitle: Text(
                          calendarDateLabel(context, exception.date),
                        ),
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}
