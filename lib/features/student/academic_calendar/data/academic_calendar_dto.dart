import '../domain/academic_calendar.dart';

Map<String, dynamic> calendarObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Expected object');
  }
  return value;
}

List<T> calendarRows<T>(
  Object? value,
  T Function(Map<String, dynamic>) decode,
) {
  if (value is! List) throw const FormatException('Expected list');
  return List.unmodifiable(value.map((row) => decode(calendarObject(row))));
}

T _field<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! T) throw FormatException('Invalid $key');
  if (key.endsWith('_Enc') && value is String && value.trim().isEmpty) {
    throw FormatException('Empty $key');
  }
  return value;
}

String? _nullableText(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) throw FormatException('Missing $key');
  final value = json[key];
  if (value != null && value is! String) throw FormatException('Invalid $key');
  if (key.endsWith('_Enc') && value is String && value.trim().isEmpty) {
    throw FormatException('Empty $key');
  }
  return value as String?;
}

DateTime calendarDate(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Invalid calendar date');
  }
  final parts = value.split('-').map(int.parse).toList();
  final date = DateTime.utc(parts[0], parts[1], parts[2]);
  if (parts[0] < 1 ||
      date.year != parts[0] ||
      date.month != parts[1] ||
      date.day != parts[2]) {
    throw const FormatException('Invalid calendar date');
  }
  return date;
}

CalendarRange _range(Map<String, dynamic> json, {bool allowInvalid = false}) {
  final range = CalendarRange(
    calendarDate(json['dateStart']),
    calendarDate(json['dateEnd']),
  );
  if (!allowInvalid && range.end.isBefore(range.start)) {
    throw const FormatException('Reversed period');
  }
  return range;
}

CalendarYear decodeCalendarYear(Map<String, dynamic> json) {
  final id = _field<String>(json, 'academicYearID_Enc');
  if (id.trim().isEmpty) throw const FormatException('Empty year ID');
  // Only the ID is confirmed for this endpoint. academicYear is optional,
  // evidenced by existing project DTOs; no speculative field aliases.
  return CalendarYear(
    id,
    json.containsKey('academicYear')
        ? _nullableText(json, 'academicYear')
        : null,
  );
}

AcademicPeriodType decodeCalendarType(Map<String, dynamic> j) =>
    AcademicPeriodType(
      id: _field(j, 'periodTypeID_Enc'),
      value: _field(j, 'value'),
      code: _field(j, 'code'),
      nameRu: _field(j, 'nameRu'),
      nameKk: _field(j, 'nameKk'),
      nameEn: _field(j, 'nameEn'),
      color: _field(j, 'color'),
      isActive: _field(j, 'isActive'),
      isSystem: _field(j, 'isSystem'),
    );

AcademicCalendar decodeAcademicCalendar(Object? value) {
  final j = calendarObject(value);
  final c = calendarObject(j['calendar']);
  final v = calendarObject(j['version']);
  if (_field<int>(c, 'status') != 1) {
    throw const FormatException('Not published');
  }
  _field<int>(c, 'assignedGroupCount');
  _field<bool>(c, 'hasDraft');
  if (!c.containsKey('currentVersionNo') || !c.containsKey('semesterNumbers')) {
    throw const FormatException('Missing calendar metadata');
  }
  if (c['currentVersionNo'] != null) _field<int>(c, 'currentVersionNo');
  if (c['semesterNumbers'] != null &&
      (c['semesterNumbers'] is! List ||
          (c['semesterNumbers'] as List).any((x) => x is! int))) {
    throw const FormatException('Invalid semesterNumbers');
  }
  final published = _nullableText(v, 'publishedAt');
  DateTime? publishedAt;
  if (published != null) {
    if (!published.endsWith('Z')) {
      throw const FormatException('Expected UTC timestamp');
    }
    publishedAt = DateTime.parse(published);
  }
  final periods =
      calendarRows(c['periods'], (p) {
        final range = _range(p);
        return CalendarPeriod(
          id: _field(p, 'periodID_Enc'),
          termId: _nullableText(p, 'termID_Enc'),
          type: _field(p, 'periodType'),
          start: range.start,
          end: range.end,
          sortOrder: _field(p, 'sortOrder'),
        );
      }).toList()..sort((a, b) {
        final date = a.start.compareTo(b.start);
        return date == 0 ? a.sortOrder.compareTo(b.sortOrder) : date;
      });
  final terms = calendarRows(j['terms'], (t) {
    // InvalidTerm is a supported server warning: retain term and its empty weeks.
    final range = _range(t, allowInvalid: true);
    return CalendarTerm(
      id: _field(t, 'termID_Enc'),
      semester: _field(t, 'semesterNo'),
      weeksCount: _field(t, 'weeksCount'),
      start: range.start,
      end: range.end,
      weeks: calendarRows(t['weeks'], (w) {
        final r = _range(w);
        return CalendarWeek(_field(w, 'weekNo'), r.start, r.end);
      }),
      exceptions: calendarRows(
        t['exceptions'],
        (e) => CalendarException(
          _field(e, 'exceptionID_Enc'),
          calendarDate(e['date']),
          _nullableText(e, 'name'),
        ),
      ),
    );
  });
  final warnings = calendarRows(j['warnings'], (w) {
    final code = _field<String>(w, 'code');
    _field<String>(w, 'message');
    _nullableText(w, 'periodID_Enc');
    _nullableText(w, 'termID_Enc');
    return code;
  });
  return AcademicCalendar(
    id: _field(c, 'calendarID_Enc'),
    yearId: _field(c, 'academicYearID_Enc'),
    name: _field(c, 'name'),
    description: _nullableText(c, 'description'),
    versionId: _field(v, 'versionID_Enc'),
    version: _field(v, 'versionNo'),
    publishedAt: publishedAt,
    periods: List.unmodifiable(periods),
    terms: terms,
    warningCodes: warnings,
  );
}
