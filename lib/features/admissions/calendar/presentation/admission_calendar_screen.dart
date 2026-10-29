import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/calendar/application/admission_calendar_providers.dart';
import 'package:flutter_application_1/features/admissions/calendar/domain/admission_event.dart';

class AdmissionCalendarScreen extends ConsumerStatefulWidget {
  const AdmissionCalendarScreen({super.key});

  @override
  ConsumerState<AdmissionCalendarScreen> createState() =>
      _AdmissionCalendarScreenState();
}

class _AdmissionCalendarScreenState
    extends ConsumerState<AdmissionCalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final source = ref.watch(admissionCalendarSourceProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.calendarTitle)),
      body: SafeArea(
        child: Column(
          children: [
            if (!kReleaseMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: SegmentedButton<AdmissionCalendarSource>(
                  segments: const [
                    ButtonSegment(
                      value: AdmissionCalendarSource.mock,
                      label: Text('Mock'),
                      icon: Icon(Icons.science_outlined),
                    ),
                    ButtonSegment(
                      value: AdmissionCalendarSource.api,
                      label: Text('API'),
                      icon: Icon(Icons.cloud_outlined),
                    ),
                  ],
                  selected: {source},
                  onSelectionChanged: (value) => ref
                      .read(admissionCalendarSourceProvider.notifier)
                      .change(value.first),
                ),
              ),
            Expanded(
              child: source == AdmissionCalendarSource.api
                  ? _StateMessage(
                      icon: Icons.cloud_off_outlined,
                      text: l10n.calendarApiUnavailable,
                    )
                  : _buildMockContent(l10n),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMockContent(AppLocalizations l10n) {
    final eventsAsync = ref.watch(admissionEventsProvider);
    return eventsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => _StateMessage(
        icon: Icons.error_outline,
        text: l10n.calendarLoadError,
        action: FilledButton.icon(
          onPressed: () => ref.invalidate(admissionEventsProvider),
          icon: const Icon(Icons.refresh),
          label: Text(l10n.retry),
        ),
      ),
      data: (events) => RefreshIndicator(
        onRefresh: () => ref.refresh(admissionEventsProvider.future),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            final calendar = _calendarCard(events, l10n);
            final details = _eventsPanel(events, l10n);
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline),
                        const SizedBox(width: 10),
                        Expanded(child: Text(l10n.calendarDemoWarning)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: calendar),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: details),
                    ],
                  )
                else ...[
                  calendar,
                  const SizedBox(height: 16),
                  details,
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _calendarCard(List<AdmissionEvent> events, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final first = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final leading = first.weekday - DateTime.monday;
    final days = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final cells = ((leading + days + 6) ~/ 7) * 7;
    final weekdays = List.generate(
      7,
      (index) =>
          DateFormat.E(locale)
              .format(DateTime(2024, 1, 1 + index))
              .characters
              .first
              .toUpperCase(),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: l10n.calendarPreviousMonth,
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: _pickMonth,
                    child: Text(
                      DateFormat.yMMMM(locale).format(_visibleMonth),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.calendarNextMonth,
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.05,
              children: [
                for (final day in weekdays)
                  Center(
                    child: Text(
                      day,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                for (var index = 0; index < cells; index++)
                  if (index < leading || index >= leading + days)
                    const SizedBox.shrink()
                  else
                    _dayCell(
                      DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month,
                        index - leading + 1,
                      ),
                      events,
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayCell(DateTime date, List<AdmissionEvent> events) {
    final theme = Theme.of(context);
    final selected = _sameDay(date, _selectedDate);
    final today = _sameDay(date, DateTime.now());
    final hasEvents = events.any((event) => event.occursOn(date));

    return Semantics(
      button: true,
      selected: selected,
      label: DateFormat.yMMMMd(Localizations.localeOf(context).toLanguageTag())
          .format(date),
      child: InkWell(
        key: ValueKey(
          'calendar-day-${date.toIso8601String().split('T').first}',
        ),
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedDate = date),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primary : null,
            border: today
                ? Border.all(color: theme.colorScheme.primary, width: 2)
                : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    color: selected ? theme.colorScheme.onPrimary : null,
                    fontWeight: today || selected ? FontWeight.bold : null,
                  ),
                ),
              ),
              if (hasEvents)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.tertiary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _eventsPanel(List<AdmissionEvent> events, AppLocalizations l10n) {
    final selectedEvents = events
        .where((event) => event.occursOn(_selectedDate))
        .toList();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming =
        events.where((event) => !event.endDate.isBefore(today)).toList()
          ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${l10n.calendarEventsForDay} · '
          '${DateFormat.yMMMd(locale).format(_selectedDate)}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (selectedEvents.isEmpty)
          _SmallEmpty(text: l10n.calendarNoEvents)
        else
          for (final event in selectedEvents) _eventCard(event, l10n),
        const SizedBox(height: 20),
        Text(
          l10n.calendarUpcoming,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          _SmallEmpty(text: l10n.calendarNoUpcoming)
        else
          for (final event in upcoming.take(3)) _eventCard(event, l10n),
      ],
    );
  }

  Widget _eventCard(AdmissionEvent event, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(_eventIcon(event.type)),
        title: Text(event.title),
        subtitle: Text(_dateRange(event, locale)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(event.title),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_eventTypeName(event.type, l10n)),
                  const SizedBox(height: 8),
                  Text(_dateRange(event, locale)),
                  if (event.location != null) ...[
                    const SizedBox(height: 8),
                    Text('${l10n.calendarLocation}: ${event.location}'),
                  ],
                  const SizedBox(height: 12),
                  Text(event.description),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.calendarClose),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _changeMonth(int offset) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + offset,
      );
      _selectedDate = _visibleMonth;
    });
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _visibleMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: AppLocalizations.of(context)!.calendarChooseMonth,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _visibleMonth = DateTime(picked.year, picked.month);
      _selectedDate = picked;
    });
  }

  String _dateRange(AdmissionEvent event, String locale) {
    final format = DateFormat.yMMMd(locale);
    final start = format.format(event.startDate);
    return _sameDay(event.startDate, event.endDate)
        ? start
        : '$start – ${format.format(event.endDate)}';
  }

  String _eventTypeName(AdmissionEventType type, AppLocalizations l10n) =>
      switch (type) {
        AdmissionEventType.documentSubmission => l10n.calendarTypeDocuments,
        AdmissionEventType.entranceExam => l10n.calendarTypeExam,
        AdmissionEventType.consultation => l10n.calendarTypeConsultation,
        AdmissionEventType.resultsPublication => l10n.calendarTypeResults,
        AdmissionEventType.other => l10n.calendarTypeOther,
      };

  IconData _eventIcon(AdmissionEventType type) => switch (type) {
    AdmissionEventType.documentSubmission => Icons.description_outlined,
    AdmissionEventType.entranceExam => Icons.edit_note,
    AdmissionEventType.consultation => Icons.forum_outlined,
    AdmissionEventType.resultsPublication => Icons.fact_check_outlined,
    AdmissionEventType.other => Icons.event_outlined,
  };

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}

class _SmallEmpty extends StatelessWidget {
  const _SmallEmpty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, textAlign: TextAlign.center),
  );
}
