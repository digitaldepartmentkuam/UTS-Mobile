import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/student/home/application/upcoming_sessions.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';

TimetableSession lesson(String id, String date, String start, String end) =>
    TimetableSessionDto.tryFromJson({
      'sessionID_Enc': id,
      'date': date,
      'timeStart': start,
      'timeEnd': end,
    })!;

void main() {
  final now = DateTime(2026, 12, 2, 10);
  test('keeps ongoing lessons and excludes a lesson ending exactly now', () {
    final result = upcomingSessions([
      lesson('ended', '2026-12-02', '09:00', '10:00'),
      lesson('ended-a-minute-ago', '2026-12-02', '09:00', '09:59'),
      lesson('ongoing', '2026-12-02', '09:30', '10:30'),
      lesson('future', '2026-12-03', '08:00', '09:00'),
    ], now);
    expect(result.map((item) => item.idEnc), ['ongoing', 'future']);
  });
  test('uses the next calendar day for a lesson that ends after midnight', () {
    final overnight = lesson('overnight', '2026-12-02', '23:30', '00:20');
    final morning = lesson('morning', '2026-12-03', '08:00', '09:00');
    expect(
      upcomingSessions([
        morning,
        overnight,
      ], DateTime(2026, 12, 3, 0, 19)).map((session) => session.idEnc),
      ['overnight', 'morning'],
    );
    expect(
      upcomingSessions([
        morning,
        overnight,
      ], DateTime(2026, 12, 3, 0, 20)).map((session) => session.idEnc),
      ['morning'],
    );
  });
  test('sorts unpadded start times by their actual minutes', () {
    expect(
      upcomingSessions([
        lesson('late', '2026-12-03', '10:00', '10:50'),
        lesson('early', '2026-12-03', '9:05', '9:50'),
      ], now).map((session) => session.idEnc),
      ['early', 'late'],
    );
  });
  test(
    'keeps the timetable calendar date from an offset-bearing legacy date',
    () {
      final session = lesson(
        'lesson',
        '2026-12-03T00:00:00+05:00',
        '09:00',
        '10:00',
      );
      expect(session.date.day, 3);
      expect(upcomingSessions([session], DateTime(2026, 12, 3, 9, 59)), [
        session,
      ]);
    },
  );
  test(
    'keeps all lessons on the first two school dates across a year boundary',
    () {
      final input = [
        lesson('third-day', '2027-01-05', '08:00', '09:00'),
        lesson('second-late', '2027-01-04', '12:00', '13:00'),
        lesson('first-late', '2026-12-31', '12:00', '13:00'),
        lesson('second-early', '2027-01-04', '09:00', '10:00'),
        lesson('first-early', '2026-12-31', '09:30', '10:30'),
        lesson('finished', '2026-12-30', '12:00', '13:00'),
      ];
      final original = List.of(input);
      final result = upcomingSessions(input, DateTime(2026, 12, 31, 10));
      expect(result.map((item) => item.idEnc), [
        'first-early',
        'first-late',
        'second-early',
        'second-late',
      ]);
      expect(input, original);
    },
  );
  test('does not guess an end-of-day time for an invalid lesson end', () {
    expect(
      upcomingSessions([
        lesson('fallback', '2026-12-02', '09:00', 'invalid'),
      ], now),
      isEmpty,
    );
    expect(upcomingSessions([], now), isEmpty);
  });
}
