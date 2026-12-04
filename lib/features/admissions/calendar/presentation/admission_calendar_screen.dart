import 'dart:async';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../application/public_calendar_providers.dart';
import '../data/api_admission_calendar_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'package:flutter_application_1/features/admissions/calendar/domain/admission_event.dart';

class AdmissionCalendarScreen extends ConsumerStatefulWidget {
  const AdmissionCalendarScreen({super.key});

  @override
  ConsumerState<AdmissionCalendarScreen> createState() =>
      _AdmissionCalendarScreenState();
}

class _AdmissionCalendarScreenState
    extends ConsumerState<AdmissionCalendarScreen> {
  String? _year;
  Timer? _retryTimer;
  Object? _positionedEvents;
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  String label(String ru, String kk, String en) =>
      switch (Localizations.localeOf(context).languageCode) {
        'kk' => kk, 'en' => en, _ => ru,
      };

  @override
  void dispose() { _retryTimer?.cancel(); super.dispose(); }

  Future<void> _refresh() async {
    final provider = publicCalendarProvider(_year);
    ref.invalidate(provider);
    try { await ref.read(provider.future); } catch (_) {}
  }

  String _error(Object error) => switch (error is AdmissionCalendarFailure ? error.code : '') {
    'bad_id' => label('Некорректный ID учебного года', 'Оқу жылының ID дұрыс емес', 'Invalid academic year ID'),
    'unknown_academic_year' => label('Учебный год не найден', 'Оқу жылы табылмады', 'Academic year not found'),
    'active_year_not_configured' => label('Календарь пока недоступен', 'Күнтізбе әзірге қолжетімсіз', 'Calendar is not available yet'),
    'not_for_app' => label('Функция недоступна', 'Мүмкіндік қолжетімсіз', 'Feature unavailable'),
    'rate_limited' => label('Слишком много запросов. Повторите позже.', 'Сұраулар тым көп. Кейінірек қайталаңыз.', 'Too many requests. Try again later.'),
    _ => AppLocalizations.of(context)!.calendarLoadError,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final events = ref.watch(publicCalendarProvider(_year));
    final years = ref.watch(admissionYearsProvider).value ?? const [];
    final error = events.error;
    final until = error is AdmissionCalendarFailure ? error.retryAt : null;
    final waiting = until?.isAfter(DateTime.now().toUtc()) == true;
    if (waiting && !(_retryTimer?.isActive ?? false)) {
      _retryTimer = Timer(until!.difference(DateTime.now().toUtc()), () {
        if (mounted) setState(() {});
      });
    }
    final loaded = events.value;
    if (loaded != null && !identical(_positionedEvents, loaded)) {
      _positionedEvents = loaded;
      if (loaded.isNotEmpty) {
        final first = loaded.reduce((a, b) => a.startDate.isBefore(b.startDate) ? a : b);
        _visibleMonth = DateTime(first.startDate.year, first.startDate.month);
        _selectedDate = first.startDate;
      }
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l.calendarTitle), actions: [
        IconButton(tooltip: l.retry, onPressed: waiting ? null : _refresh,
          icon: const Icon(Icons.refresh, color: AppColors.primary)),
      ]),
      body: RefreshIndicator(
        onRefresh: waiting ? () async {} : _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            if (years.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                key: ValueKey(_year),
                initialValue: _year ?? '',
                isExpanded: true,
                decoration: InputDecoration(labelText: l.academicYear),
                items: [
                  DropdownMenuItem(value: '', child: Text(label('Выбранный администрацией', 'Әкімшілік таңдаған', 'Selected by administration'))),
                  for (final year in years)
                    if (year.name?.trim().isNotEmpty == true)
                      DropdownMenuItem(value: year.id, child: Text(year.name!)),
                ],
                onChanged: (value) => setState(() {
                  _year = value == null || value.isEmpty ? null : value;
                  _positionedEvents = null;
                }),
              ),
              const SizedBox(height: 16),
            ],
            events.when(
              skipLoadingOnRefresh: false,
              loading: () => const Padding(padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator())),
              error: (error, _) => _StateMessage(
                icon: Icons.event_busy_outlined, text: _error(error),
                action: FilledButton(onPressed: waiting ? null : _refresh, child: Text(l.retry))),
              data: (items) => items.isEmpty
                  ? _SmallEmpty(text: l.calendarNoEvents)
                  : Column(children: [
                      _calendarCard(items, l),
                      const SizedBox(height: 20),
                      _eventsPanel(items, l),
                    ]),
            ),
          ],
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

    return StudentGlassCard(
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
    final dayEvents = events.where((event) => event.occursOn(date)).toList();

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
              if (dayEvents.isNotEmpty)
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final event in dayEvents.take(3)) Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(event.color),
                  ),
                ),
                ]),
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
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(Icons.event_outlined, color: Color(event.color)),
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
