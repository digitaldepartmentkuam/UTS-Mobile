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
const _sectionGap = 8.0;
const _contentGap = 8.0;
// FloatingGlassDock is 76 high and sits 10 above the system inset.
const _dockHeight = 76.0;
const _dockBottomGap = 10.0;
const _dockClearance = _dockHeight + _dockBottomGap + _pagePadding;
const _headingFont = 16.0;
const _maxContentWidth = 1100.0;
const _cardPadding = 12.0;
const _yearSelectorWidth = 320.0;
const _fieldRadius = 16.0;
const _toolbarFont = 14.0;
const _segmentPadding = 8.0;
const _minColumnWidth = 300.0;
const _todayLabelBreakpoint = 600.0;
const _iconSize = 24.0;
const _legendMarker = 8.0;
const _legendItemWidth = 280.0;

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
            kToolbarHeight +
            (MediaQuery.textScalerOf(context).scale(_headingFont) -
                    _headingFont) *
                2,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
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
                            Align(
                              alignment: Alignment.centerLeft,
                              child: SizedBox(
                                width: _yearSelectorWidth,
                                child: DropdownButtonFormField<String>(
                                  key: ValueKey('calendar-year-${year!.id}'),
                                  initialValue: year.id,
                                  itemHeight: null,
                                  isExpanded: true,
                                  isDense: true,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                  decoration: InputDecoration(
                                    labelText: l10n.academicYear,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: _cardPadding,
                                      vertical: _contentGap,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        _fieldRadius,
                                      ),
                                      borderSide: const BorderSide(
                                        color: AppColors.outline,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        _fieldRadius,
                                      ),
                                      borderSide: const BorderSide(
                                        color: AppColors.outline,
                                      ),
                                    ),
                                  ),
                                  items: [
                                    for (
                                      var index = 0;
                                      index < items.length;
                                      index++
                                    )
                                      DropdownMenuItem(
                                        value: items[index].id,
                                        child: Text(
                                          items[index].name
                                                      ?.trim()
                                                      .isNotEmpty ==
                                                  true
                                              ? items[index].name!
                                              : l10n.acUnnamedYear(
                                                  localizedNumber(
                                                    context,
                                                    index + 1,
                                                  ),
                                                ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (id) {
                                    if (id != null) {
                                      ref
                                          .read(
                                            calendarSelectionProvider.notifier,
                                          )
                                          .select(id);
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: _sectionGap),
                            _CalendarYearBody(
                              key: ValueKey(year.id),
                              year: year,
                            ),
                          ],
                        ),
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

    final monthPanel = SizedBox(
      key: const Key('calendar-month-panel'),
      child: StudentGlassCard(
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
    );
    final datePanel = Column(
      key: const Key('calendar-date-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(_cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  calendar.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (calendar.description?.isNotEmpty == true)
                  Text(calendar.description!),
                const SizedBox(height: _contentGap),
                Wrap(
                  spacing: _contentGap,
                  runSpacing: _contentGap,
                  children: [
                    Text(
                      l10n.acVersion(
                        localizedNumber(context, calendar.version),
                      ),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                    if (calendar.publishedAt != null)
                      Text(
                        calendarDateLabel(context, calendar.publishedAt!),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                  ],
                ),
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
        _controls(context, today),
        const SizedBox(height: _sectionGap),
        _legend(context),
        const SizedBox(height: _sectionGap),
        if (_mode == 0)
          LayoutBuilder(
            builder: (context, constraints) {
              final scale =
                  MediaQuery.textScalerOf(context).scale(_toolbarFont) /
                  _toolbarFont;
              if (constraints.maxWidth >=
                  _minColumnWidth * scale * 2 + _sectionGap) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: monthPanel),
                    const SizedBox(width: _sectionGap),
                    Expanded(child: datePanel),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  monthPanel,
                  const SizedBox(height: _sectionGap),
                  datePanel,
                ],
              );
            },
          )
        else if (_mode == 1)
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

  Widget _controls(BuildContext context, DateTime today) {
    final l10n = context.l10n;
    final labels = [l10n.acMonth, l10n.acYear, l10n.acList];
    final textStyle =
        Theme.of(context).textTheme.labelLarge ??
        const TextStyle(fontSize: _toolbarFont);
    double textWidth(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    void todayPressed() => setState(() {
      _selected = today;
      _month = DateTime.utc(today.year, today.month);
      _mode = 0;
    });
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale =
            MediaQuery.textScalerOf(context).scale(_toolbarFont) / _toolbarFont;
        final labeledToday =
            constraints.maxWidth >= _todayLabelBreakpoint * scale;
        final todayWidth = labeledToday
            ? textWidth(l10n.acToday) +
                  _iconSize +
                  _cardPadding * 2 +
                  _contentGap
            : kMinInteractiveDimension;
        final segmentWidth = labels.fold<double>(
          0,
          (sum, label) => sum + textWidth(label) + _segmentPadding * 2,
        );
        final vertical =
            segmentWidth > constraints.maxWidth - todayWidth - _contentGap;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SegmentedButton<int>(
                key: const Key('calendar-mode-control'),
                direction: vertical ? Axis.vertical : Axis.horizontal,
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  selectedForegroundColor: AppColors.primary,
                  selectedBackgroundColor: AppColors.primaryContainer,
                  side: const BorderSide(color: AppColors.outline),
                  padding: const EdgeInsets.symmetric(
                    horizontal: _segmentPadding,
                    vertical: _contentGap,
                  ),
                  minimumSize: const Size(0, kMinInteractiveDimension),
                ),
                segments: [
                  for (var mode = 0; mode < labels.length; mode++)
                    ButtonSegment(
                      value: mode,
                      label: Text(
                        labels[mode],
                        key: ValueKey('calendar-mode-$mode'),
                      ),
                    ),
                ],
                selected: {_mode},
                onSelectionChanged: (values) =>
                    setState(() => _mode = values.single),
              ),
            ),
            const SizedBox(width: _contentGap),
            if (labeledToday)
              TextButton.icon(
                key: const Key('calendar-today'),
                onPressed: todayPressed,
                icon: const Icon(Icons.today_outlined),
                label: Text(l10n.acToday),
              )
            else
              IconButton(
                key: const Key('calendar-today'),
                tooltip: l10n.acToday,
                onPressed: todayPressed,
                icon: const Icon(
                  Icons.today_outlined,
                  color: AppColors.primary,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _legend(BuildContext context) {
    final used = widget.calendar.periods.map((p) => p.type).toSet();
    if (used.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.acLegend,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: _contentGap),
        Wrap(
          key: const Key('calendar-type-legend'),
          spacing: _cardPadding,
          runSpacing: _contentGap,
          children: [
            for (final type in used)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _legendItemWidth),
                child: Tooltip(
                  message: periodName(context, type, widget.types),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        size: _legendMarker,
                        color: periodColor(type, widget.types),
                      ),
                      const SizedBox(width: _contentGap),
                      Flexible(
                        child: Text(
                          periodName(context, type, widget.types),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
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
