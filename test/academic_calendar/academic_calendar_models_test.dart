import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/academic_calendar/data/academic_calendar_dto.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/calendar_formatters.dart';

import 'calendar_fixture.dart';

void main() {
  test(
    'exact published API fixture, nullable fields, server weeks and exceptions',
    () {
      final c = sampleCalendar();
      expect(c.id, 'enc-calendar-42');
      expect(c.yearId, 'enc-year-2026');
      expect(c.versionId, 'enc-version-303');
      expect(c.publishedAt, DateTime.utc(2026, 8, 15, 9, 30));
      expect(c.periods.last.termId, isNull);
      expect(c.periods.last.type, 10);
      expect(c.terms.single.weeks.first.days, 6);
      expect(c.terms.single.weeks.last.number, 2);
      expect(
        c.exceptionsOn(DateTime(2026, 12, 16)).single.name,
        'День независимости',
      );
      expect(c.warningCodes, ['StudyTermMismatch']);
    },
  );
  test('nullable description, publishedAt and exception name', () {
    final j = calendarEnvelope()['data'];
    j['calendar']['description'] = null;
    j['version']['publishedAt'] = null;
    j['terms'][0]['exceptions'][0]['name'] = null;
    final c = decodeAcademicCalendar(j);
    expect(c.description, isNull);
    expect(c.publishedAt, isNull);
    expect(c.terms.single.exceptions.single.name, isNull);
  });
  test('custom and inactive types preserve IDs, names and metadata', () {
    final types = sampleTypes();
    expect(types.map((t) => t.value), [0, 10, 11]);
    expect(types.last.isActive, isFalse);
    expect(types.last.color, '#64748B');
    expect(types[1].name('en'), 'Military training');
    expect(types[1].name('kk'), 'Әскери дайындық');
    expect(types[1].name('ru'), 'Военная подготовка');
  });
  for (final language in ['ru', 'kk', 'en']) {
    test('$language type fallback RU then EN then KK then code', () {
      final j = Map<String, dynamic>.from(
        (typesEnvelope()['data'] as List).first,
      );
      j['nameKk'] = '';
      j['nameEn'] = '';
      j['nameRu'] = '';
      expect(decodeCalendarType(j).name(language), 'STUDY');
      j['nameKk'] = 'KK';
      expect(decodeCalendarType(j).name(language), 'KK');
      j['nameEn'] = 'EN';
      expect(decodeCalendarType(j).name('ru'), 'EN');
      j['nameRu'] = 'RU';
      expect(decodeCalendarType(j).name('ru'), 'RU');
    });
  }
  for (final color in [null, '', 'blue', '#bad', '#12345678', '#xxxxxx']) {
    test(
      'invalid HEX $color uses theme neutral',
      () => expect(calendarTypeColor(color), AppColors.textSecondary),
    );
  }
  test(
    'six digit HEX uses API color',
    () => expect(calendarTypeColor('#1677FF').toARGB32(), 0xff1677ff),
  );
  for (final date in [
    '2026-02-29',
    '2024-02-30',
    '2026-13-01',
    '2026-01-32',
    '2026-01-01T00:00:00Z',
    null,
  ]) {
    test(
      'reject invalid DateOnly $date',
      () => expect(() => calendarDate(date), throwsFormatException),
    );
  }
  test('inclusive leap February, month and year boundaries', () {
    final r = CalendarRange(
      calendarDate('2024-02-28'),
      calendarDate('2024-03-01'),
    );
    expect(r.days, 3);
    expect(r.contains(DateTime(2024, 2, 29, 23)), isTrue);
    expect(r.contains(DateTime(2024, 3, 1)), isTrue);
    expect(r.contains(DateTime(2024, 3, 2)), isFalse);
    expect(
      CalendarRange(
        calendarDate('2026-12-31'),
        calendarDate('2027-01-01'),
      ).days,
      2,
    );
    expect(r.progress(DateTime(2024, 2, 27)), 0);
    expect(r.progress(DateTime(2024, 3, 1)), 1);
    expect(r.remaining(DateTime(2024, 3, 1)), 0);
  });
  test(
    'overlaps return all active periods and all next periods with same start',
    () {
      final j = calendarEnvelope()['data'];
      j['calendar']['periods'][1]['dateStart'] = '2026-12-16';
      final c = decodeAcademicCalendar(j);
      expect(c.on(DateTime(2026, 12, 16)).length, 2);
      expect(c.currentOrNext(DateTime(2026, 12, 16)).length, 2);
      expect(c.currentOrNext(DateTime(2026, 1)).single.type, 0);
      j['calendar']['periods'][1]['dateStart'] = '2026-09-01';
      expect(
        decodeAcademicCalendar(j).currentOrNext(DateTime(2026, 1)).length,
        2,
      );
    },
  );
  test('year months September through August and actual outlying periods', () {
    final j = calendarEnvelope()['data'];
    j['calendar']['periods'][0]['dateStart'] = '2026-08-30';
    j['calendar']['periods'][1]['dateEnd'] = '2027-09-02';
    final months = decodeAcademicCalendar(j)
        .months(const CalendarYear('id', '2026–2027'));
    expect(months.first, DateTime.utc(2026, 8));
    expect(months.last, DateTime.utc(2027, 9));
    expect(months.length, 14);
  });
  test('initial academic year follows September boundary and server order fallback', () {
    const years = [
      CalendarYear('old', '2025-2026'),
      CalendarYear('new', '2026–2027'),
    ];
    expect(initialCalendarYear(years, DateTime(2026, 8, 31))!.id, 'old');
    expect(initialCalendarYear(years, DateTime(2026, 9, 1))!.id, 'new');
    expect(initialCalendarYear(years, DateTime(2030))!.id, 'old');
    expect(initialCalendarYear([], DateTime(2026)), isNull);
    expect(decodeCalendarYear({'academicYearID_Enc': 'id'}).name, isNull);
  });
  test('unknown warnings and InvalidTerm do not discard calendar', () {
    final j = calendarEnvelope()['data'];
    j['terms'][0]['dateEnd'] = '2025-01-01';
    j['terms'][0]['weeks'] = [];
    j['warnings'][0]['code'] = 'FutureServerWarning';
    expect(decodeAcademicCalendar(j).terms.single.weeks, isEmpty);
  });
  for (final key in ['calendar', 'version', 'terms', 'warnings']) {
    test('missing required $key is malformed', () {
      final j = calendarEnvelope()['data'];
      j.remove(key);
      expect(() => decodeAcademicCalendar(j), throwsFormatException);
    });
  }
  test('wrong primitive type and reversed period rejected', () {
    final j = calendarEnvelope()['data'];
    j['calendar']['periods'][0]['periodType'] = '0';
    expect(() => decodeAcademicCalendar(j), throwsFormatException);
    j['calendar']['periods'][0]['periodType'] = 0;
    j['calendar']['periods'][0]['dateEnd'] = '2020-01-01';
    expect(() => decodeAcademicCalendar(j), throwsFormatException);
  });
  test('missing nullable keys and empty encrypted IDs are malformed', () {
    final j = calendarEnvelope()['data'];
    j['version'].remove('publishedAt');
    expect(() => decodeAcademicCalendar(j), throwsFormatException);
    j['version']['publishedAt'] = null;
    j['calendar']['periods'][0]['periodID_Enc'] = '';
    expect(() => decodeAcademicCalendar(j), throwsFormatException);
  });
  test(
    'without year label use actual months, not an invented September year',
    () {
      final months = sampleCalendar().months(const CalendarYear('id', null));
      expect(months.first, DateTime.utc(2026, 9));
      expect(months.last, DateTime.utc(2026, 12));
      expect(months.length, 4);
    },
  );
}
