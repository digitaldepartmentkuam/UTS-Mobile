import '../domain/schedule_models.dart';

final _calendarDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[Tt ].*)?$');

DateTime? _calendarDate(Object? value) {
  if (value is! String) return null;
  final parts = _calendarDatePattern.firstMatch(value);
  if (parts == null || DateTime.tryParse(value) == null) return null;
  final year = int.parse(parts[1]!);
  final month = int.parse(parts[2]!);
  final day = int.parse(parts[3]!);
  final date = DateTime.utc(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
}

abstract final class StudentProfileDto {
  static StudentProfile fromJson(Map<String, dynamic> json) => StudentProfile(
    idEnc: json['studentID_Enc'] as String? ?? '',
    fullName: json['fullName'] as String? ?? '',
    groupIdEnc: json['groupID_Enc'] as String? ?? '',
    groupName: json['groupName'] as String? ?? '',
    subgroupIdsEnc: (json['subgroupIDs_Enc'] as List? ?? const [])
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet(),
  );
}

abstract final class AcademicTermDto {
  /// No term is longer than a calendar year.
  static const _maxWeeks = 53;

  /// One damaged term must not hide the timetable of the others.
  static List<AcademicTerm> parseAll(List<Map<String, dynamic>> rows) {
    final terms = <AcademicTerm>[];
    for (final row in rows) {
      try {
        terms.add(fromJson(row));
      } on FormatException {
        // Skipped: reported below only when nothing is left.
      } on TypeError {
        // Skipped: reported below only when nothing is left.
      }
    }
    if (terms.isEmpty && rows.isNotEmpty) {
      throw const FormatException('No valid academic terms');
    }
    return terms;
  }

  static AcademicTerm fromJson(Map<String, dynamic> json) {
    final start = DateTime.tryParse('${json['dateStart'] ?? ''}');
    final end = DateTime.tryParse('${json['dateEnd'] ?? ''}');
    if (start == null || end == null) {
      throw const FormatException('Invalid academic term dates');
    }
    final weeks = (json['weeksCount'] as num?)?.toInt() ?? 0;
    if (weeks < 1 || weeks > _maxWeeks) {
      throw FormatException('Invalid academic term weeksCount: $weeks');
    }
    final semester = (json['semesterNo'] as num?)?.toInt() ?? 0;
    return AcademicTerm(
      idEnc: json['termID_Enc'] as String? ?? '',
      name: '$semester',
      startDate: start,
      endDate: end,
      weeksCount: weeks,
      isActive: json['status'] == 1,
    );
  }
}

abstract final class LessonSlotDto {
  static LessonSlot fromJson(Map<String, dynamic> json) => LessonSlot(
    number: (json['slotNo'] as num?)?.toInt(),
    startTime: json['timeStart'] as String? ?? '',
    endTime: json['timeEnd'] as String? ?? '',
  );
}

abstract final class SessionTeacherDto {
  static SessionTeacher fromJson(Map<String, dynamic> json) => SessionTeacher(
    idEnc: json['teacherID_Enc'] as String? ?? '',
    isPrimary: json['isPrimary'] == true,
    name: (json['fullName'] ?? json['teacherName']) as String?,
  );
}

abstract final class SessionGroupDto {
  static SessionGroup fromJson(Map<String, dynamic> json) => SessionGroup(
    idEnc: json['groupID_Enc'] as String? ?? '',
    name: json['groupName'] as String?,
    subgroupIdEnc: json['subgroupID_Enc'] as String?,
    isAllActive: json['isAllActive'] == true,
  );
}

abstract final class TimetableSessionDto {
  static TimetableSession? tryFromJson(Map<String, dynamic> json) {
    final date = _calendarDate(json['date']);
    if (date == null) return null;
    final teachers = (json['teachers'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SessionTeacherDto.fromJson)
        .toList(growable: false);
    final groups = (json['groups'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SessionGroupDto.fromJson)
        .toList(growable: false);
    return TimetableSession(
      idEnc: json['sessionID_Enc'] as String? ?? '',
      date: date,
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt(),
      weekNo: (json['weekNo'] as num?)?.toInt(),
      slot: LessonSlotDto.fromJson(json),
      subjectName: (json['subjectName'] ?? json['disciplineName']) as String?,
      subjectIdEnc: json['subjectID_Enc'] as String? ?? '',
      lessonType: LessonType.fromServer(json['activityType']),
      roomName: (json['roomName'] ?? json['auditoriumName']) as String?,
      roomIdEnc: json['roomID_Enc'] as String?,
      topic: json['topicTitle'] as String?,
      teachers: teachers,
      groups: groups,
      state: TimetableSessionState.fromServer(json['state']),
      publishStatus: (json['publishStatus'] as num?)?.toInt(),
      cancelReason: json['cancelReason'] as String?,
      note: json['note'] as String?,
      hasAttendance: json['hasAttendance'] == true,
    );
  }
}

abstract final class TimetableGridDto {
  static TimetableGrid fromJson(
    Map<String, dynamic> json, {
    bool isStudentWeek = false,
  }) {
    final rows = json[isStudentWeek ? 'classes' : 'sessions'];
    if (json['dates'] is! List ||
        rows is! List ||
        (json['weekNo'] != null && json['weekNo'] is! num)) {
      throw const FormatException('Invalid timetable grid');
    }
    final dates = <DateTime>[];
    var invalid = 0;
    for (final value in (json['dates'] as List? ?? const [])) {
      final date = _calendarDate(value);
      if (date == null) {
        invalid++;
      } else {
        dates.add(date);
      }
    }
    final sessions = <TimetableSession>[];
    final rawSessions = rows;
    for (final value in rawSessions) {
      TimetableSession? session;
      try {
        if (value is Map<String, dynamic>) {
          session = TimetableSessionDto.tryFromJson(
            isStudentWeek ? _studentClassFields(value) : value,
          );
        }
      } on TypeError {
        // Preserve valid rows and report malformed rows to the UI.
      } on FormatException {
        // Preserve valid rows and report malformed rows to the UI.
      }
      if (session == null) {
        invalid++;
      } else {
        sessions.add(session);
      }
    }
    dates.sort();
    return TimetableGrid(
      weekNo: (json['weekNo'] as num?)?.toInt(),
      dates: dates,
      sessions: sessions,
      rawSessionCount: rawSessions.length,
      invalidDateCount: invalid,
      isStudentWeek: isStudentWeek,
    );
  }

  // The server resolves names and returns only the signed-in student's classes.
  static Map<String, dynamic> _studentClassFields(Map<String, dynamic> row) {
    final id = row['sessionID_Enc'];
    final teachers = row['teachers'];
    if (id is! String ||
        id.isEmpty ||
        teachers is! List ||
        teachers.any((name) => name is! String) ||
        row['cancelled'] is! bool) {
      throw const FormatException('Invalid student timetable class');
    }
    return {
      ...row,
      'dayOfWeek': row['day'],
      'subjectName': row['subject'],
      'roomName': row['room'],
      'teachers': [
        for (var i = 0; i < teachers.length; i++)
          {'fullName': teachers[i], 'isPrimary': i == 0},
      ],
      'state': row['cancelled'] == true
          ? TimetableSessionState.cancelled.serverValue
          : TimetableSessionState.scheduled.serverValue,
    };
  }
}
