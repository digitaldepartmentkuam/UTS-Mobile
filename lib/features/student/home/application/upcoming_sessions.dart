import '../../schedule/domain/schedule_models.dart';

/// Ближайшие три занятия, которые ещё не закончились; входной список не меняется.
List<TimetableSession> upcomingSessions(
  List<TimetableSession> sessions,
  DateTime now,
) {
  final result =
      sessions.where((session) {
        final parts = session.slot.endTime.split(':');
        final end = DateTime(
          session.date.year,
          session.date.month,
          session.date.day,
          int.tryParse(parts.first) ?? 23,
          parts.length > 1 ? int.tryParse(parts[1]) ?? 59 : 59,
        );
        return end.isAfter(now);
      }).toList()..sort((a, b) {
        final date = a.date.compareTo(b.date);
        return date == 0 ? a.slot.startTime.compareTo(b.slot.startTime) : date;
      });
  return result.take(3).toList(growable: false);
}
