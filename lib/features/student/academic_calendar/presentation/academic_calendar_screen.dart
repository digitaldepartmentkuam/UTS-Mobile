import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../application/academic_calendar_controller.dart';
import '../domain/academic_calendar.dart';
import 'calendar_formatters.dart';
import 'widgets/calendar_month_view.dart';
import 'widgets/calendar_year_view.dart';
import 'widgets/calendar_period_list.dart';
import 'widgets/current_period_card.dart';

const _pagePadding = 16.0;
const _sectionGap = 12.0;
const _contentGap = 8.0;
const _dockClearance = 120.0;
const _maxContentWidth = 1000.0;

class AcademicCalendarScreen extends ConsumerWidget {
  const AcademicCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final years = ref.watch(calendarYearsProvider);
    final selectedId = ref.watch(calendarSelectionProvider);
    final available = years.asData?.value ?? const <CalendarYear>[];
    final year =
        available.where((y) => y.id == selectedId).firstOrNull ??
        initialCalendarYear(available, DateTime.now());
    Future<void> refresh() async {
      try {
        if (years.hasError || available.isEmpty) {
          ref.invalidate(calendarYearsProvider);
          await ref.read(calendarYearsProvider.future);
        }
        ref.invalidate(calendarTypesProvider);
        if (year != null) {
          ref.invalidate(academicCalendarProvider(year.id));
          await ref.read(academicCalendarProvider(year.id).future);
        }
      } catch (_) {
        /* Provider state renders the typed failure. */
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(l10n.acTitle, maxLines: 2),
        titleTextStyle: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
        toolbarHeight:
            56 + (MediaQuery.textScalerOf(context).scale(16) - 16) * 2,
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            _pagePadding,
            _sectionGap,
            _pagePadding,
            _dockClearance + MediaQuery.paddingOf(context).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: years.when(
                skipLoadingOnRefresh: false,
                skipLoadingOnReload: false,
                loading: () => const _CalendarLoading(),
                error: (error, _) => _CalendarError(
                  error: error,
                  retry: () => ref.invalidate(calendarYearsProvider),
                ),
                data: (items) => items.isEmpty
                    ? _CalendarMessage(l10n.acNoYears)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                            key: ValueKey('calendar-year-${year!.id}'),
                            initialValue: year.id,
                            itemHeight: null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l10n.academicYear,
                            ),
                            items: [
                              for (var index = 0; index < items.length; index++)
                                DropdownMenuItem(
                                  value: items[index].id,
                                  child: Text(
                                    items[index].name?.trim().isNotEmpty == true
                                        ? items[index].name!
                                        : l10n.acUnnamedYear(
                                            localizedNumber(context, index + 1),
                                          ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (id) {
                              if (id != null) {
                                ref
                                    .read(calendarSelectionProvider.notifier)
                                    .select(id);
                              }
                            },
                          ),
                          const SizedBox(height: _pagePadding),
                          _CalendarYearBody(key: ValueKey(year.id), year: year),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarYearBody extends ConsumerWidget {
  const _CalendarYearBody({super.key, required this.year});
  final CalendarYear year;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final types = ref.watch(calendarTypesProvider);
    // Both requests begin together; rendering requires the real dictionary.
    final calendar = ref.watch(academicCalendarProvider(year.id));
    return types.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => const _CalendarLoading(),
      error: (error, _) => Column(
        children: [
          _CalendarMessage(context.l10n.acTypesError),
          _CalendarError(
            error: error,
            retry: () => ref.invalidate(calendarTypesProvider),
          ),
        ],
      ),
      data: (options) => calendar.when(
        skipLoadingOnRefresh: false,
        skipLoadingOnReload: false,
        loading: () => const _CalendarLoading(),
        error: (error, _) => _CalendarError(
          error: error,
          retry: () => ref.invalidate(academicCalendarProvider(year.id)),
        ),
        data: (data) =>
            _CalendarContent(calendar: data, types: options, year: year),
      ),
    );
  }
}

class _CalendarContent extends StatefulWidget {
  const _CalendarContent({
    required this.calendar,
    required this.types,
    required this.year,
  });
  final AcademicCalendar calendar;
  final List<AcademicPeriodType> types;
  final CalendarYear year;
  @override
  State<_CalendarContent> createState() => _CalendarContentState();
}

class _CalendarContentState extends State<_CalendarContent> {
  late DateTime _month;
  late DateTime _selected;
  int _mode = 0;
  @override
  void initState() {
    super.initState();
    final today = calendarDay(DateTime.now());
    final months = widget.calendar.months(widget.year);
    _month = months.any((m) => m.year == today.year && m.month == today.month)
        ? DateTime.utc(today.year, today.month)
        : months.firstOrNull ?? DateTime.utc(today.year, today.month);
    _selected = _month.year == today.year && _month.month == today.month
        ? today
        : _month;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final calendar = widget.calendar;
    final today = calendarDay(DateTime.now());
    final current = calendar.currentOrNext(today);
    final selectedPeriods = calendar.on(_selected);
    final exceptions = calendar.exceptionsOn(_selected);
    final warnings = <String>{
      for (final code in calendar.warningCodes)
        switch (code) {
          'StudyTermMismatch' => l10n.acWarningMismatch,
          'InvalidTerm' => l10n.acWarningInvalid,
          'WeeksDoNotCoverTerm' => l10n.acWarningCoverage,
          _ => '',
        },
    }..remove('');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(_pagePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  calendar.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (calendar.description?.isNotEmpty == true)
                  Text(calendar.description!),
                Text(
                  l10n.acVersion(localizedNumber(context, calendar.version)),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                if (calendar.publishedAt != null)
                  Text(calendarDateLabel(context, calendar.publishedAt!)),
                for (final warning in warnings)
                  Padding(
                    padding: const EdgeInsets.only(top: _contentGap),
                    child: Text(
                      warning,
                      style: const TextStyle(color: AppColors.warningText),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _sectionGap),
        if (calendar.periods.isEmpty)
          _CalendarMessage(l10n.acEmpty)
        else if (current.isEmpty)
          _CalendarMessage(l10n.acNoCurrent)
        else
          for (final period in current)
            CalendarPeriodCard(
              period: period,
              calendar: calendar,
              types: widget.types,
              showProgress: true,
            ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const Key('calendar-today'),
            icon: const Icon(Icons.today_outlined),
            label: Text(l10n.acToday),
            onPressed: () => setState(() {
              _selected = today;
              _month = DateTime.utc(today.year, today.month);
              _mode = 0;
            }),
          ),
        ),
        Wrap(
          spacing: _contentGap,
          runSpacing: 6,
          children: [
            for (final (mode, label) in [
              (0, l10n.acMonth),
              (1, l10n.acYear),
              (2, l10n.acList),
            ])
              ChoiceChip(
                key: ValueKey('calendar-mode-$mode'),
                label: Text(label),
                selected: _mode == mode,
                selectedColor: AppColors.primaryContainer,
                onSelected: (_) => setState(() => _mode = mode),
              ),
          ],
        ),
        const SizedBox(height: _sectionGap),
        if (_mode == 0) ...[
          StudentGlassCard(
            child: Padding(
              padding: const EdgeInsets.all(_contentGap),
              child: CalendarMonthView(
                month: _month,
                calendar: calendar,
                types: widget.types,
                selected: _selected,
                onSelect: (date) => setState(() => _selected = date),
                onMonthChanged: (date) => setState(() {
                  _month = date;
                  _selected = date;
                }),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: _sectionGap),
            child: Text(
              calendarDateLabel(context, _selected),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          for (final term in calendar.terms)
            for (final week in term.weeks.where((w) => w.contains(_selected)))
              Text(
                '${l10n.acSemester(localizedNumber(context, term.semester))} · ${l10n.acWeek(localizedNumber(context, week.number))}',
              ),
          if (selectedPeriods.isEmpty && exceptions.isEmpty)
            _CalendarMessage(l10n.acNoEvents),
          for (final period in selectedPeriods)
            CalendarPeriodCard(
              period: period,
              calendar: calendar,
              types: widget.types,
            ),
          if (exceptions.isNotEmpty) ...[
            Text(
              l10n.acExceptions,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final exception in exceptions)
              StudentGlassCard(
                margin: const EdgeInsets.only(top: _contentGap),
                child: ListTile(
                  leading: const Icon(Icons.event_note_outlined),
                  title: Text(
                    exception.name?.isNotEmpty == true
                        ? exception.name!
                        : l10n.acException,
                  ),
                  subtitle: Text(calendarDateLabel(context, exception.date)),
                ),
              ),
          ],
        ] else if (_mode == 1)
          CalendarYearView(
            calendar: calendar,
            year: widget.year,
            types: widget.types,
            onMonth: (month) => setState(() {
              _month = month;
              _selected = month;
              _mode = 0;
            }),
          )
        else
          CalendarPeriodList(calendar: calendar, types: widget.types),
      ],
    );
  }
}

class _CalendarLoading extends StatelessWidget {
  const _CalendarLoading();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Center(
      child: CircularProgressIndicator(semanticsLabel: context.l10n.acLoading),
    ),
  );
}

class _CalendarMessage extends StatelessWidget {
  const _CalendarMessage(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(_pagePadding), child: Text(text));
}

class _CalendarError extends StatelessWidget {
  const _CalendarError({required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => StudentGlassCard(
    child: Padding(
      padding: const EdgeInsets.all(_pagePadding),
      child: Column(
        children: [
          Text(calendarError(context, error)),
          TextButton(onPressed: retry, child: Text(context.l10n.retry)),
        ],
      ),
    ),
  );
}
