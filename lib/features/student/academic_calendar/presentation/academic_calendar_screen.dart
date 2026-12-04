import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_navigator_observer.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../application/academic_calendar_controller.dart';
import '../domain/academic_calendar.dart';
import 'calendar_formatters.dart';
import 'widgets/calendar_period_list.dart';

const _pagePadding = 16.0;
const _sectionGap = 8.0;
const _contentGap = 8.0;
const _headingFont = 16.0;
const _maxContentWidth = 1100.0;
const _yearSelectorWidth = 240.0;

class AcademicCalendarScreen extends ConsumerStatefulWidget {
  const AcademicCalendarScreen({super.key});

  @override
  ConsumerState<AcademicCalendarScreen> createState() =>
      _AcademicCalendarScreenState();
}

class _AcademicCalendarScreenState
    extends ConsumerState<AcademicCalendarScreen> {
  AppNavigatorObserver? _navigatorObserver;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final observer = Navigator.maybeOf(
      context,
      rootNavigator: true,
    )?.widget.observers.whereType<AppNavigatorObserver>().firstOrNull;
    if (identical(observer, _navigatorObserver)) return;
    _navigatorObserver?.setAcademicCalendarVisible(false);
    _navigatorObserver = observer;
    observer?.setAcademicCalendarVisible(true);
  }

  @override
  void dispose() {
    _navigatorObserver?.setAcademicCalendarVisible(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        titleSpacing: _contentGap,
        titleTextStyle: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: AppColors.text, fontWeight: FontWeight.w600),
        toolbarHeight:
            kMinInteractiveDimension +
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
              _pagePadding + MediaQuery.paddingOf(context).bottom,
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
                      : _CalendarYearBody(
                          key: ValueKey(year!.id),
                          year: year,
                          yearSelector: Align(
                            alignment: Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: _yearSelectorWidth,
                              ),
                              child: PopupMenuButton<String>(
                                key: ValueKey('calendar-year-${year.id}'),
                                initialValue: year.id,
                                tooltip: l10n.academicYear,
                                itemBuilder: (context) => [
                                  for (
                                    var index = 0;
                                    index < items.length;
                                    index++
                                  )
                                    CheckedPopupMenuItem(
                                      value: items[index].id,
                                      checked: items[index].id == year.id,
                                      child: Text(
                                        items[index].name?.trim().isNotEmpty ==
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
                                onSelected: (id) {
                                  ref
                                      .read(calendarSelectionProvider.notifier)
                                      .select(id);
                                },
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: kMinInteractiveDimension,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          year.name?.trim().isNotEmpty == true
                                              ? year.name!
                                              : l10n.acUnnamedYear(
                                                  localizedNumber(
                                                    context,
                                                    items.indexOf(year) + 1,
                                                  ),
                                                ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                color: AppColors.primary,
                                              ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.expand_more,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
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
  const _CalendarYearBody({
    super.key,
    required this.year,
    required this.yearSelector,
  });
  final CalendarYear year;
  final Widget yearSelector;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final types = ref.watch(calendarTypesProvider);
    // Both requests begin together; rendering requires the real dictionary.
    final calendar = ref.watch(academicCalendarProvider(year.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (types.isLoading ||
            types.hasError ||
            calendar.isLoading ||
            calendar.hasError) ...[
          yearSelector,
          const SizedBox(height: _sectionGap),
        ],
        types.when(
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
            data: (data) => _CalendarContent(
              calendar: data,
              types: options,
              yearSelector: yearSelector,
            ),
          ),
        ),
      ],
    );
  }
}

class _CalendarContent extends StatelessWidget {
  const _CalendarContent({
    required this.calendar,
    required this.types,
    required this.yearSelector,
  });
  final AcademicCalendar calendar;
  final List<AcademicPeriodType> types;
  final Widget yearSelector;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        key: const Key('calendar-year-toolbar'),
        children: [
          Expanded(child: yearSelector),
          const SizedBox(width: _contentGap),
          IconButton(
            key: const Key('calendar-info'),
            tooltip: context.l10n.acInfo,
            onPressed: () => _showInfo(context),
            icon: const Icon(Icons.info_outline, color: AppColors.primary),
          ),
        ],
      ),
      const SizedBox(height: _sectionGap),
      CalendarPeriodList(calendar: calendar, types: types),
    ],
  );

  void _showInfo(BuildContext context) {
    final l10n = context.l10n;
    final warnings = <String>{
      for (final code in calendar.warningCodes)
        switch (code) {
          'StudyTermMismatch' => l10n.acWarningMismatch,
          'InvalidTerm' => l10n.acWarningInvalid,
          'WeeksDoNotCoverTerm' => l10n.acWarningCoverage,
          _ => '',
        },
    }..remove('');
    showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.acInfo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              calendar.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (calendar.description?.isNotEmpty == true) ...[
              const SizedBox(height: _contentGap),
              Text(calendar.description!),
            ],
            const SizedBox(height: _contentGap),
            Text(l10n.acVersion(localizedNumber(context, calendar.version))),
            if (calendar.publishedAt != null)
              Text(
                l10n.acPublished(
                  calendarDateLabel(context, calendar.publishedAt!),
                ),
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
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
