/// Нормализованный тип занятия для отображения и фильтрации.
enum LessonType {
  unknown(-1),
  lecture(0),
  practice(1),
  laboratory(2),
  seminar(3);

  const LessonType(this.serverValue);
  final int serverValue;
  static LessonType fromServer(Object? value) {
    final number = value is num ? value.toInt() : int.tryParse('$value');
    return values.firstWhere(
      (item) => item.serverValue == number,
      orElse: () => unknown,
    );
  }
}

enum TimetableSessionState {
  unknown(-1),
  scheduled(0),
  cancelled(1),
  moved(2);

  const TimetableSessionState(this.serverValue);
  final int serverValue;
  static TimetableSessionState fromServer(Object? value) {
    final number = value is num ? value.toInt() : int.tryParse('$value');
    return values.firstWhere(
      (item) => item.serverValue == number,
      orElse: () => unknown,
    );
  }
}

/// Минимальные данные студента, необходимые расписанию.
class StudentProfile {
  const StudentProfile({
    required this.idEnc,
    required this.fullName,
    required this.groupIdEnc,
    required this.groupName,
    required this.subgroupIdsEnc,
  });
  final String idEnc;
  final String fullName;
  final String groupIdEnc;
  final String groupName;
  final Set<String> subgroupIdsEnc;
  factory StudentProfile.fromJson(Map<String, dynamic> json) => StudentProfile(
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

/// Учебный период с серверными идентификаторами и календарными границами.
class AcademicTerm {
  const AcademicTerm({
    required this.idEnc,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.weeksCount,
    required this.isActive,
  });
  final String idEnc;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final int weeksCount;
  final bool isActive;
  factory AcademicTerm.fromJson(Map<String, dynamic> json) {
    final start = DateTime.tryParse('${json['dateStart'] ?? ''}');
    final end = DateTime.tryParse('${json['dateEnd'] ?? ''}');
    if (start == null || end == null) {
      throw const FormatException('Invalid academic term dates');
    }
    final weeks = (json['weeksCount'] as num?)?.toInt() ?? 0;
    if (weeks < 1 || weeks > 18) {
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
  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }
}

/// Временной слот учебного дня.
class LessonSlot {
  const LessonSlot({
    required this.number,
    required this.startTime,
    required this.endTime,
  });
  final int? number;
  final String startTime;
  final String endTime;
  factory LessonSlot.fromJson(Map<String, dynamic> json) => LessonSlot(
    number: (json['slotNo'] as num?)?.toInt(),
    startTime: json['timeStart'] as String? ?? '',
    endTime: json['timeEnd'] as String? ?? '',
  );
}

class SessionTeacher {
  const SessionTeacher({
    required this.idEnc,
    required this.isPrimary,
    this.name,
  });
  final String idEnc;
  final bool isPrimary;
  final String? name;
  factory SessionTeacher.fromJson(Map<String, dynamic> json) => SessionTeacher(
    idEnc: json['teacherID_Enc'] as String? ?? '',
    isPrimary: json['isPrimary'] == true,
    name: (json['fullName'] ?? json['teacherName']) as String?,
  );
}

class SessionGroup {
  const SessionGroup({
    required this.idEnc,
    required this.isAllActive,
    this.name,
    this.subgroupIdEnc,
  });
  final String idEnc;
  final String? name;
  final String? subgroupIdEnc;
  final bool isAllActive;
  factory SessionGroup.fromJson(Map<String, dynamic> json) => SessionGroup(
    idEnc: json['groupID_Enc'] as String? ?? '',
    name: json['groupName'] as String?,
    subgroupIdEnc: json['subgroupID_Enc'] as String?,
    isAllActive: json['isAllActive'] == true,
  );
}

/// Одно занятие расписания с группой, преподавателем и аудиторией.
class TimetableSession {
  const TimetableSession({
    required this.idEnc,
    required this.date,
    required this.dayOfWeek,
    required this.weekNo,
    required this.slot,
    required this.subjectName,
    required this.subjectIdEnc,
    required this.lessonType,
    required this.roomName,
    required this.roomIdEnc,
    required this.topic,
    required this.teachers,
    required this.groups,
    required this.state,
    required this.publishStatus,
    required this.cancelReason,
    required this.note,
    required this.hasAttendance,
  });
  final String idEnc;
  final DateTime date;
  final int? dayOfWeek;
  final int? weekNo;
  final LessonSlot slot;
  final String? subjectName;
  final String subjectIdEnc;
  final LessonType lessonType;
  final String? roomName;
  final String? roomIdEnc;
  final String? topic;
  final List<SessionTeacher> teachers;
  final List<SessionGroup> groups;
  final TimetableSessionState state;
  final int? publishStatus;
  final String? cancelReason;
  final String? note;
  final bool hasAttendance;
  SessionTeacher? get primaryTeacher {
    for (final teacher in teachers) {
      if (teacher.isPrimary) return teacher;
    }
    return teachers.firstOrNull;
  }

  static TimetableSession? tryFromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse('${json['date'] ?? ''}');
    if (date == null) return null;
    final teachers = (json['teachers'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SessionTeacher.fromJson)
        .toList(growable: false);
    final groups = (json['groups'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SessionGroup.fromJson)
        .toList(growable: false);
    return TimetableSession(
      idEnc: json['sessionID_Enc'] as String? ?? '',
      date: date,
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt(),
      weekNo: (json['weekNo'] as num?)?.toInt(),
      slot: LessonSlot.fromJson(json),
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

/// Серверная сетка занятий для выбранного периода.
class TimetableGrid {
  const TimetableGrid({
    required this.weekNo,
    required this.dates,
    required this.sessions,
    required this.rawSessionCount,
    required this.invalidDateCount,
  });
  final int? weekNo;
  final List<DateTime> dates;
  final List<TimetableSession> sessions;
  final int rawSessionCount;
  final int invalidDateCount;
  factory TimetableGrid.fromJson(Map<String, dynamic> json) {
    if (json['dates'] is! List ||
        json['sessions'] is! List ||
        (json['weekNo'] != null && json['weekNo'] is! num)) {
      throw const FormatException('Invalid timetable grid');
    }
    final dates = <DateTime>[];
    var invalid = 0;
    for (final value in (json['dates'] as List? ?? const [])) {
      final date = DateTime.tryParse('$value');
      if (date == null) {
        invalid++;
      } else {
        dates.add(date);
      }
    }
    final sessions = <TimetableSession>[];
    final rawSessions = json['sessions'] as List? ?? const [];
    for (final value in rawSessions) {
      TimetableSession? session;
      try {
        if (value is Map<String, dynamic>) {
          session = TimetableSession.tryFromJson(value);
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
    );
  }
}

/// Результат применения локальных фильтров к загруженному расписанию.
class ScheduleFilterResult {
  const ScheduleFilterResult({
    required this.sessions,
    required this.undeterminedCount,
  });
  final List<TimetableSession> sessions;
  final int undeterminedCount;
}

AcademicTerm? selectTerm(List<AcademicTerm> terms, DateTime now) {
  for (final term in terms) {
    if (term.contains(now)) return term;
  }
  for (final term in terms) {
    if (term.isActive) return term;
  }
  return terms.firstOrNull;
}

int academicWeek(AcademicTerm term, DateTime date) {
  final start = DateTime.utc(
    term.startDate.year,
    term.startDate.month,
    term.startDate.day,
  );
  final monday = start.subtract(
    Duration(days: start.weekday - DateTime.monday),
  );
  final today = DateTime.utc(date.year, date.month, date.day);
  return (today.difference(monday).inDays ~/ 7 + 1).clamp(1, term.weeksCount);
}

ScheduleFilterResult filterForStudent(
  List<TimetableSession> sessions,
  StudentProfile student,
) {
  final visible = <TimetableSession>[];
  var undetermined = 0;
  for (final session in sessions) {
    if (session.groups.isEmpty) {
      undetermined++;
      continue;
    }
    final ownGroup = session.groups
        .where((group) => group.idEnc == student.groupIdEnc)
        .toList();
    if (ownGroup.isEmpty) continue;
    final wholeGroup = ownGroup.any(
      (group) => group.isAllActive || (group.subgroupIdEnc?.isEmpty ?? true),
    );
    final ownSubgroup = ownGroup.any(
      (group) =>
          group.subgroupIdEnc != null &&
          student.subgroupIdsEnc.contains(group.subgroupIdEnc),
    );
    if (wholeGroup || ownSubgroup) visible.add(session);
  }
  return ScheduleFilterResult(
    sessions: visible,
    undeterminedCount: undetermined,
  );
}
