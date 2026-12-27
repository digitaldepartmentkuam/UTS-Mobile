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
}

/// Серверная сетка занятий для выбранного периода.
class TimetableGrid {
  const TimetableGrid({
    required this.weekNo,
    required this.dates,
    required this.sessions,
    required this.rawSessionCount,
    required this.invalidDateCount,
    this.isStudentWeek = false,
  });
  final int? weekNo;
  final List<DateTime> dates;
  final List<TimetableSession> sessions;
  final int rawSessionCount;
  final int invalidDateCount;
  final bool isStudentWeek;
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

/// Calendar days in campus wall time, independent of device DST.
DateTime weekMonday(AcademicTerm term, int week) {
  final start = DateTime.utc(
    term.startDate.year,
    term.startDate.month,
    term.startDate.day,
  );
  return start.add(
    Duration(days: 7 * (week - 1) + DateTime.monday - start.weekday),
  );
}

int academicWeek(AcademicTerm term, DateTime date) {
  final monday = weekMonday(term, 1);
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
