import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../domain/schedule_models.dart';
import '../../domain/schedule_references.dart';
import 'lesson_card.dart';

class ScheduleDayGroup {
  const ScheduleDayGroup({required this.date, required this.sessions});

  final DateTime date;
  final List<TimetableSession> sessions;
}

List<ScheduleDayGroup> groupSessionsByServerDates(
  List<DateTime> dates,
  List<TimetableSession> sessions,
) {
  final groups = <ScheduleDayGroup>[];
  for (final date in dates) {
    final lessons =
        sessions
            .where((session) => _sameDay(session.date, date))
            .toList(growable: false)
          ..sort(
            (left, right) =>
                left.slot.startTime.compareTo(right.slot.startTime),
          );
    if (lessons.isNotEmpty) {
      groups.add(ScheduleDayGroup(date: date, sessions: lessons));
    }
  }
  return groups;
}

bool sessionMatchesServerDate(TimetableSession session, List<DateTime> dates) =>
    dates.any((date) => _sameDay(session.date, date));

bool _sameDay(DateTime left, DateTime right) =>
    left.year == right.year &&
    left.month == right.month &&
    left.day == right.day;

class ScheduleWeekListSliver extends StatelessWidget {
  const ScheduleWeekListSliver({
    super.key,
    required this.groups,
    required this.references,
    required this.onLessonTap,
  });

  final List<ScheduleDayGroup> groups;
  final AsyncValue<ScheduleReferences> references;
  final ValueChanged<TimetableSession> onLessonTap;

  @override
  Widget build(BuildContext context) {
    final entries = <Object>[];
    for (final group in groups) {
      entries
        ..add(group)
        ..addAll(group.sessions);
    }
    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        if (entry is ScheduleDayGroup) {
          return _DayHeader(group: entry);
        }
        final session = entry as TimetableSession;
        return LessonCard(
          session: session,
          references: references,
          onTap: () => onLessonTap(session),
        );
      },
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.group});

  final ScheduleDayGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = DateFormat('EEEE, d MMMM', locale).format(group.date);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(
              label[0].toUpperCase() + label.substring(1),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          Text(
            l10n.scheduleLessonCount(group.sessions.length),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
