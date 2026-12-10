/// Calendar-only values use UTC midnight as an arithmetic representation.
/// Construct from date components; never timezone-convert server DateOnly values.
DateTime calendarDay(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

class CalendarYear {
  const CalendarYear(this.id, this.name);
  final String id;
  final String? name;
  int? get startYear => int.tryParse(
    RegExp(r'^\s*(\d{4})').firstMatch(name ?? '')?.group(1) ?? '',
  );
}

CalendarYear? initialCalendarYear(List<CalendarYear> years, DateTime now) {
  if (years.isEmpty) return null;
  final start = now.month >= DateTime.september ? now.year : now.year - 1;
  return years.where((year) => year.startYear == start).firstOrNull ??
      years.first;
}

class AcademicPeriodType {
  const AcademicPeriodType({
    required this.id,
    required this.value,
    required this.code,
    required this.nameRu,
    required this.nameKk,
    required this.nameEn,
    required this.color,
    required this.isActive,
    required this.isSystem,
  });
  final String id, code, nameRu, nameKk, nameEn, color;
  final int value;
  final bool isActive, isSystem;
  String name(String language) {
    final preferred = switch (language) {
      'kk' => nameKk,
      'en' => nameEn,
      _ => nameRu,
    };
    return [
      preferred,
      nameRu,
      nameEn,
      nameKk,
      code,
    ].firstWhere((text) => text.trim().isNotEmpty, orElse: () => code);
  }
}

class CalendarRange {
  const CalendarRange(this.start, this.end);
  final DateTime start, end;
  bool contains(DateTime day) {
    final date = calendarDay(day);
    return !date.isBefore(start) && !date.isAfter(end);
  }

  int get days => end.difference(start).inDays + 1;
  int remaining(DateTime now) =>
      end.difference(calendarDay(now)).inDays.clamp(0, days);
  double progress(DateTime now) =>
      ((calendarDay(now).difference(start).inDays + 1) / days).clamp(0, 1);
}

class CalendarPeriod extends CalendarRange {
  const CalendarPeriod({
    required this.id,
    required this.termId,
    required this.type,
    required DateTime start,
    required DateTime end,
    required this.sortOrder,
  }) : super(start, end);
  final String id;
  final String? termId;
  final int type, sortOrder;
}

class CalendarWeek extends CalendarRange {
  const CalendarWeek(this.number, super.start, super.end);
  final int number;
}

class CalendarException {
  const CalendarException(this.id, this.date, this.name);
  final String id;
  final DateTime date;
  final String? name;
}

class CalendarTerm extends CalendarRange {
  const CalendarTerm({
    required this.id,
    required this.semester,
    required this.weeksCount,
    required DateTime start,
    required DateTime end,
    required this.weeks,
    required this.exceptions,
  }) : super(start, end);
  final String id;
  final int semester, weeksCount;
  final List<CalendarWeek> weeks;
  final List<CalendarException> exceptions;
}

class AcademicCalendar {
  const AcademicCalendar({
    required this.id,
    required this.yearId,
    required this.name,
    required this.description,
    required this.versionId,
    required this.version,
    required this.publishedAt,
    required this.periods,
    required this.terms,
    required this.warningCodes,
  });
  final String id, yearId, name, versionId;
  final String? description;
  final int version;
  final DateTime? publishedAt;
  final List<CalendarPeriod> periods;
  final List<CalendarTerm> terms;
  final List<String> warningCodes;
  List<CalendarPeriod> on(DateTime date) =>
      periods.where((p) => p.contains(date)).toList();
  List<CalendarException> exceptionsOn(DateTime date) => [
    for (final term in terms)
      ...term.exceptions.where((e) => e.date == calendarDay(date)),
  ];
  List<CalendarPeriod> currentOrNext(DateTime now) {
    final current = on(now);
    if (current.isNotEmpty) return current;
    final next =
        periods.where((p) => p.start.isAfter(calendarDay(now))).toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    return next.isEmpty
        ? []
        : next.where((p) => p.start == next.first.start).toList();
  }

  List<DateTime> months(CalendarYear year) {
    final startYear = year.startYear;
    DateTime? start = startYear == null ? null : DateTime.utc(startYear, 9);
    DateTime? end = startYear == null ? null : DateTime.utc(startYear + 1, 8);
    for (final p in periods) {
      if (start == null || p.start.isBefore(start)) {
        start = DateTime.utc(p.start.year, p.start.month);
      }
      if (end == null || p.end.isAfter(end)) {
        end = DateTime.utc(p.end.year, p.end.month);
      }
    }
    if (start == null || end == null) return [];
    return [
      for (
        var m = start;
        !m.isAfter(end);
        m = DateTime.utc(m.year, m.month + 1)
      )
        m,
    ];
  }
}
