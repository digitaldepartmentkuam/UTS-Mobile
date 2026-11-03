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

  factory SubjectAttendanceSummary.fromJson(Map<String, dynamic> json) {
    final id = json['subjectID_Enc'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Invalid subject identifier');
    }
    return SubjectAttendanceSummary(
      subjectIdEnc: id,
      marked: _integer(json, 'marked'),
      present: _integer(json, 'present'),
      late: _integer(json, 'late'),
      excused: _integer(json, 'excused'),
      absent: _integer(json, 'absent'),
      madeUp: _integer(json, 'madeUp'),
      ratePct: _percentage(json, 'ratePct'),
      rateWithExcusedPct: _percentage(json, 'rateWithExcusedPct'),
    );
  }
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

  factory AttendanceHistoryRecord.fromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse('${json['date'] ?? ''}');
    final id = json['subjectID_Enc'];
    final rawStatus = json['status'];
    if (date == null || id is! String || id.isEmpty || rawStatus is! num) {
      throw const FormatException('Invalid attendance history record');
    }
    return AttendanceHistoryRecord(
      date: date,
      weekNo: _integer(json, 'weekNo'),
      subjectIdEnc: id,
      status: AttendanceRecordStatus.fromServer(rawStatus),
      isMadeUp: json['isMadeUp'] == true,
      topicTitle:
          json['topicTitle'] is String &&
              (json['topicTitle'] as String).trim().isNotEmpty
          ? (json['topicTitle'] as String).trim()
          : null,
    );
  }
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

  factory MyAttendanceSummary.fromJson(Map<String, dynamic> json) {
    final termId = json['termID_Enc'];
    final rawSubjects = json['subjects'];
    final rawAbsences = json['absences'];
    if (termId is! String ||
        termId.isEmpty ||
        rawSubjects is! List ||
        rawAbsences is! List) {
      throw const FormatException('Invalid attendance summary');
    }
    return MyAttendanceSummary(
      termIdEnc: termId,
      subjects: rawSubjects
          .map((value) {
            if (value is! Map<String, dynamic>) {
              throw const FormatException('Invalid subject summary');
            }
            return SubjectAttendanceSummary.fromJson(value);
          })
          .toList(growable: false),
      absences: rawAbsences
          .map((value) {
            if (value is! Map<String, dynamic>) {
              throw const FormatException('Invalid history record');
            }
            return AttendanceHistoryRecord.fromJson(value);
          })
          .toList(growable: false),
    );
  }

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

int _integer(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num || value.toInt() < 0) {
    throw FormatException('Invalid $key');
  }
  return value.toInt();
}

double _percentage(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num || value < 0 || value > 100) {
    throw FormatException('Invalid $key');
  }
  return value.toDouble();
}
