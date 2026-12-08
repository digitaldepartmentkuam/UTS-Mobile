import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../application/academic_calendar_controller.dart';
import '../domain/academic_calendar.dart';
import 'calendar_formatters.dart';
import 'widgets/calendar_month_view.dart';
import 'widgets/calendar_section.dart';
import 'widgets/current_period_card.dart';

const _pagePadding = 16.0;
const _sectionGap = 8.0;
const _contentGap = 8.0;
const _headingFont = 16.0;
const _maxContentWidth = 1100.0;
const _toolbarFont = 14.0;
const _minColumnWidth = 300.0;

class AcademicCalendarScreen extends ConsumerWidget {
  const AcademicCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final years = ref.watch(calendarYearsProvider);
    final available = years.asData?.value ?? const <CalendarYear>[];
    final year = initialCalendarYear(available, DateTime.now());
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
      appBar: UniversalAppBar(
        title: Text(l10n.acTitle, maxLines: 2, textAlign: TextAlign.center),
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
              FloatingGlassDock.clearance(context),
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
                      : _CalendarYearBody(key: ValueKey(year!.id), year: year),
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
    final currentIds = {for (final period in current) period.id};
    final upcoming = [
      for (final period in calendar.periods)
        if (period.start.isAfter(today) && !currentIds.contains(period.id))
          period,
    ]..sort((a, b) => a.start.compareTo(b.start));
    final selectedPeriods = calendar.on(_selected);
    final exceptions = calendar.exceptionsOn(_selected);

    final monthPanel = SizedBox(
      key: const Key('calendar-month-panel'),
      child: StudentGlassCard(
        child: Padding(
          padding: const EdgeInsets.all(_contentGap),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  key: const Key('calendar-today'),
                  tooltip: l10n.acToday,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    _selected = today;
                    _month = DateTime.utc(today.year, today.month);
                  }),
                  icon: const Icon(
                    Icons.today_outlined,
                    color: AppColors.primary,
                  ),
                ),
              ),
              CalendarMonthView(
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
            ],
          ),
        ),
      ),
    );
    final datePanel = StudentGlassCard(
      key: const Key('calendar-date-panel'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  calendarDateLabel(context, _selected),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                for (final term in calendar.terms)
                  for (final week in term.weeks.where(
                    (w) => w.contains(_selected),
                  ))
                    Text(
                      '${l10n.acSemester(localizedNumber(context, term.semester))} · ${l10n.acWeek(localizedNumber(context, week.number))}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                if (selectedPeriods.isEmpty && exceptions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l10n.acNoEvents,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          for (final period in selectedPeriods)
            CalendarPeriodCard(
              period: period,
              calendar: calendar,
              types: widget.types,
              embedded: true,
              showStatus: false,
            ),
          if (exceptions.isNotEmpty) ...[
            const Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: AppColors.divider,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Text(
                l10n.acExceptions,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            for (final exception in exceptions)
              ListTile(
                leading: const Icon(Icons.event_note_outlined),
                title: Text(
                  exception.name?.isNotEmpty == true
                      ? exception.name!
                      : l10n.acException,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(calendarDateLabel(context, exception.date)),
              ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentGlassCard(
          margin: const EdgeInsets.only(top: 12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        l10n.acVersion(
                          localizedNumber(context, calendar.version),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (calendar.publishedAt != null) ...[
                      const Spacer(),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          calendarDateLabel(context, calendar.publishedAt!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        CalendarSection(
          icon: Icons.today_outlined,
          title: l10n.acCurrent,
          initiallyExpanded: true,
          children: [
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
                  showStatus: false,
                  embedded: true,
                ),
          ],
        ),
        CalendarSection(
          icon: Icons.event_outlined,
          title: l10n.acUpcoming,
          children: [
            for (final period in upcoming)
              CalendarPeriodCard(
                period: period,
                calendar: calendar,
                types: widget.types,
                embedded: true,
                showStatus: false,
              ),
          ],
        ),
        CalendarSection(
          headerKey: const Key('calendar-grid-toggle'),
          icon: Icons.calendar_month_outlined,
          title: l10n.acCalendar,
          children: [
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
