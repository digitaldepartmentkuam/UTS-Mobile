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
      lesson('ongoing', '2026-12-02', '09:30', '10:30'),
      lesson('future', '2026-12-03', '08:00', '09:00'),
    ], now);
    expect(result.map((item) => item.idEnc), ['ongoing', 'future']);
  });
  test(
    'orders by date then start, takes three, and preserves source order',
    () {
      final input = [
        lesson('d', '2026-12-04', '08:00', '09:00'),
        lesson('c', '2026-12-03', '12:00', '13:00'),
        lesson('b', '2026-12-03', '09:00', '10:00'),
        lesson('a', '2026-12-02', '12:00', '13:00'),
      ];
      expect(upcomingSessions(input, now).map((item) => item.idEnc), [
        'a',
        'b',
        'c',
      ]);
      expect(input.map((item) => item.idEnc), ['d', 'c', 'b', 'a']);
    },
  );
  test('retains the existing end-of-day fallback for malformed end time', () {
    expect(
      upcomingSessions([
        lesson('fallback', '2026-12-02', '09:00', 'invalid'),
      ], now).single.idEnc,
      'fallback',
    );
    expect(upcomingSessions([], now), isEmpty);
  });
}
