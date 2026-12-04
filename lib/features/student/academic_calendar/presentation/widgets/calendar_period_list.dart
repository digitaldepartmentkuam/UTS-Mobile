import 'package:flutter/material.dart';

import '../../../../../l10n/localization_extensions.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../shared/widgets/student_glass_card.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../domain/academic_calendar.dart';
import '../calendar_formatters.dart';
import 'calendar_section.dart';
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
  static const _fontSize = 14.0;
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
      (
        l10n.acPast,
        periods.where((p) => p.end.isBefore(today)),
        false,
        Icons.history,
      ),
      (
        l10n.acCurrent,
        periods.where((p) => p.contains(today)),
        true,
        Icons.today_outlined,
      ),
      (
        l10n.acUpcoming,
        periods.where((p) => p.start.isAfter(today)),
        false,
        Icons.event_outlined,
      ),
    ];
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
            final controls = <Widget>[
              DropdownButton<int>(
                key: const Key('calendar-type-filter'),
                itemHeight: null,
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
            final labels = [l10n.acTypeFilter, l10n.acTermFilter];
            return StudentGlassCard(
              child: Padding(
                padding: const EdgeInsets.all(_filterPadding),
                child: Wrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  children: [
                    for (var index = 0; index < controls.length; index++)
                      SizedBox(
                        width: width,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              labels[index],
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 4),
                            controls[index],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        if (periods.isEmpty)
          Padding(
            padding: const EdgeInsets.all(_filterPadding),
            child: Text(l10n.acNoMatches),
          ),
        for (final (title, group, expanded, icon) in groups)
          if (group.isNotEmpty)
            CalendarSection(
              icon: icon,
              title: title,
              initiallyExpanded: expanded,
              children: [
                for (final period in group)
                  CalendarPeriodCard(
                    period: period,
                    calendar: calendar,
                    types: widget.types,
                    showStatus: false,
                    embedded: true,
                  ),
              ],
            ),
      ],
    );
  }
}
