import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_test/flutter_test.dart';

AcademicTerm parseTerm(Object? weeks) => AcademicTermDto.fromJson({
  'dateStart': '2026-09-07',
  'dateEnd': '2027-04-04',
  'weeksCount': weeks,
});

void main() {
  for (final weeks in [1, 18, 23, 30]) {
    test('academic week stops at the selected term length of $weeks', () {
      final term = parseTerm(weeks);
      expect(term.weeksCount, weeks);
      expect(academicWeek(term, term.startDate), 1);
      expect(academicWeek(term, DateTime(2027, 4, 5)), weeks);
    });
  }

  for (final weeks in [0, 31, 23.5, '23', null]) {
    test('rejects weeksCount $weeks', () {
      expect(() => parseTerm(weeks), throwsFormatException);
    });
  }
}
