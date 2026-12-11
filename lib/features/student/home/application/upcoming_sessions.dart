import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../schedule/domain/schedule_models.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../schedule/application/schedule_controller.dart';

/// Look ahead by published weeks only when the dashboard has exhausted its snapshot.
final followingUpcomingSessionsProvider =
    FutureProvider.autoDispose<List<TimetableSession>>((ref) async {
      final clock = ref.watch(scheduleCampusNowProvider);
      final controller = ref.watch(currentScheduleProvider.notifier);
      final current = await ref.watch(currentScheduleProvider.future);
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
        final firstWeek = term.idEnc == current.term.idEnc
            ? current.week + 1
            : 1;
        for (var week = firstWeek; week <= term.weeksCount; week++) {
          if (!ref.mounted) return const [];
          final next = await controller.loadFollowingWeek(current, term, week);
          if (upcomingSessions(next.sessions, clock()).isNotEmpty) {
            return next.sessions;
          }
        }
      }
      return const [];
    }, retry: (_, _) => null);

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

/// Ближайшие три занятия, которые ещё не закончились; входной список не меняется.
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
  return candidates.take(3).map((item) => item.session).toList(growable: false);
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
