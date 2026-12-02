/// Нормализованный status записи истории посещаемости.
enum AttendanceRecordStatus {
  present(1),
  late(2),
  absent(3),
  excused(4),
  unknown(-1);

  const AttendanceRecordStatus(this.serverValue);
  final int serverValue;

  static AttendanceRecordStatus fromServer(Object? value) {
    final number = value is num ? value.toInt() : int.tryParse('$value');
    return values.firstWhere(
      (status) => status.serverValue == number,
      orElse: () => unknown,
    );
  }
}

/// Агрегированная посещаемость по одной дисциплине.
class SubjectAttendanceSummary {
  const SubjectAttendanceSummary({
    required this.subjectIdEnc,
    required this.marked,
    required this.present,
    required this.late,
    required this.excused,
    required this.absent,
    required this.madeUp,
    required this.ratePct,
    required this.rateWithExcusedPct,
  });

  final String subjectIdEnc;
  final int marked;
  final int present;
  final int late;
  final int excused;
  final int absent;
  final int madeUp;
  final double ratePct;
  final double rateWithExcusedPct;
}

/// Одна серверная запись истории посещаемости.
class AttendanceHistoryRecord {
  const AttendanceHistoryRecord({
    required this.date,
    required this.weekNo,
    required this.subjectIdEnc,
    required this.status,
    required this.isMadeUp,
    required this.topicTitle,
  });

  final DateTime date;
  final int weekNo;
  final String subjectIdEnc;
  final AttendanceRecordStatus status;
  final bool isMadeUp;
  final String? topicTitle;
}

/// Полная сводка текущего студента за подтверждённый учебный период.
class MyAttendanceSummary {
  const MyAttendanceSummary({
    required this.termIdEnc,
    required this.subjects,
    required this.absences,
  });

  final String termIdEnc;
  final List<SubjectAttendanceSummary> subjects;
  final List<AttendanceHistoryRecord> absences;

  int get marked => subjects.fold(0, (sum, item) => sum + item.marked);
  int get present => subjects.fold(0, (sum, item) => sum + item.present);
  int get late => subjects.fold(0, (sum, item) => sum + item.late);
  int get absent => subjects.fold(0, (sum, item) => sum + item.absent);
  int get excused => subjects.fold(0, (sum, item) => sum + item.excused);
  int get madeUp => subjects.fold(0, (sum, item) => sum + item.madeUp);

  double? get ratePct => _weighted((item) => item.ratePct);
  double? get rateWithExcusedPct =>
      _weighted((item) => item.rateWithExcusedPct);

  double? _weighted(double Function(SubjectAttendanceSummary) value) {
    final total = marked;
    if (total == 0) return null;
    return subjects.fold<double>(
          0,
          (sum, item) => sum + value(item) * item.marked,
        ) /
        total;
  }
}
