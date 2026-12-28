import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../schedule/domain/schedule_models.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../schedule/application/schedule_controller.dart';

const upcomingDayLimit = 2;

/// The dashboard asks the server week by week. Without a limit an empty
/// timetable (holidays, an unpublished term) keeps it loading for minutes.
const upcomingWeekLimit = 2;

typedef UpcomingWeek = ({ScheduleState current, AcademicTerm term, int week});

/// Keep each loaded week available as the dashboard advances its window.
final followingUpcomingWeekProvider = FutureProvider.autoDispose
    .family<List<TimetableSession>, UpcomingWeek>((ref, next) async {
      final controller = ref.watch(currentScheduleProvider.notifier);
      final schedule = await controller.loadFollowingWeek(
        next.current,
        next.term,
        next.week,
      );
      return schedule.sessions;
    }, retry: (_, _) => null);

/// The weeks after the shown one, at most [upcomingWeekLimit], next term included.
Iterable<UpcomingWeek> followingScheduleWeeks(ScheduleState current) =>
    _followingWeeks(current).take(upcomingWeekLimit);

Iterable<UpcomingWeek> _followingWeeks(ScheduleState current) sync* {
  final followingTerms =
      current.terms
          .where(
            (term) =>
                _wallTime(term.startDate)
                    .isAfter(_wallTime(current.term.endDate)),
          )
          .toList()
        ..sort((a, b) => a.startDate.compareTo(b.startDate));
  for (final term in [current.term, ...followingTerms]) {
    final firstWeek = term == current.term ? current.week + 1 : 1;
    for (var week = firstWeek; week <= term.weeksCount; week++) {
      yield (current: current, term: term, week: week);
    }
  }
}

DateTime _wallTime(DateTime date) => DateTime.utc(
  date.year,
  date.month,
  date.day,
  date.hour,
  date.minute,
  date.second,
  date.millisecond,
  date.microsecond,
);

({DateTime start, DateTime end})? _lessonTimes(TimetableSession session) {
  final start = parseClockTime(session.slot.startTime);
  final end = parseClockTime(session.slot.endTime);
  if (start == null || end == null) return null;
  final date = session.date;
  final startAt = DateTime.utc(
    date.year,
    date.month,
    date.day,
    start.hour,
    start.minute,
  );
  final overnight = end.hour * 60 + end.minute < start.hour * 60 + start.minute;
  final endAt = DateTime.utc(
    date.year,
    date.month,
    date.day + (overnight ? 1 : 0),
    end.hour,
    end.minute,
  );
  return (start: startAt, end: endAt);
}

DateTime _sessionDate(TimetableSession session) =>
    DateTime.utc(session.date.year, session.date.month, session.date.day);

List<DateTime> upcomingSessionDates(List<TimetableSession> sessions) =>
    sessions.map(_sessionDate).toSet().toList(growable: false);

/// All unfinished lessons on the first two timetable dates.
List<TimetableSession> upcomingSessions(
  List<TimetableSession> sessions,
  DateTime now,
) {
  final wallNow = _wallTime(now);
  final candidates = [
    for (final session in sessions)
      if (_lessonTimes(session) case final times?
          when times.end.isAfter(wallNow))
        (session: session, start: times.start),
  ]..sort((a, b) => a.start.compareTo(b.start));
  final dates = <DateTime>{};
  final upcoming = <TimetableSession>[];
  for (final item in candidates) {
    dates.add(_sessionDate(item.session));
    if (dates.length > upcomingDayLimit) break;
    upcoming.add(item.session);
  }
  return upcoming;
}

/// The next visible end, or midnight when the date headers need updating.
Duration untilUpcomingBoundary(List<TimetableSession> visible, DateTime now) {
  final wallNow = _wallTime(now);
  var boundary = DateTime.utc(now.year, now.month, now.day + 1);
  for (final session in visible) {
    final end = _lessonTimes(session)?.end;
    if (end != null && end.isAfter(wallNow) && end.isBefore(boundary)) {
      boundary = end;
    }
  }
  return boundary.difference(wallNow);
}
