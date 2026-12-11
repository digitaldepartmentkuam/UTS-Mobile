import '../domain/attendance_models.dart';
import '../domain/attendance_summary.dart';

abstract final class MyAttendanceStatusDto {
  static MyAttendanceStatus fromJson(Map<String, dynamic> json) {
    final marked = json['marked'];
    if (marked is! bool) {
      throw const FormatException('Missing attendance mark state');
    }
    if (marked && json['status'] is! int) {
      throw const FormatException('Missing recorded attendance status');
    }
    return MyAttendanceStatus(
      marked: marked,
      status: (json['status'] as num?)?.toInt(),
      source: (json['source'] as num?)?.toInt(),
      isMadeUp: json['isMadeUp'] == true,
      markedAt: DateTime.tryParse('${json['markedAt'] ?? ''}'),
      codeState: AttendanceCodeState.fromServer(json['codeState']),
      codeWindowMin: (json['codeWindowMin'] as num?)?.toInt() ?? 0,
      codeOpensAt: DateTime.tryParse('${json['codeOpensAt'] ?? ''}'),
      codeClosesAt: DateTime.tryParse('${json['codeClosesAt'] ?? ''}'),
      codeSecondsToChange: (json['codeSecondsToChange'] as num?)?.toInt(),
    );
  }
}

abstract final class CheckinResultDto {
  static CheckinResult fromJson(Map<String, dynamic> json) {
    final status = json['status'];
    final previous = json['previousStatus'];
    final attendanceStatus = AttendanceCheckinStatus.fromServer(status);
    final previousStatus = AttendanceCheckinStatus.fromServer(previous);
    final verdict = CheckinVerdict.fromServer(json['verdict']);
    if (!{
          AttendanceCheckinStatus.present,
          AttendanceCheckinStatus.late,
        }.contains(attendanceStatus) ||
        verdict == CheckinVerdict.unknown ||
        !json.containsKey('previousStatus') ||
        previous != null &&
            !{
              AttendanceCheckinStatus.absent,
              AttendanceCheckinStatus.excused,
            }.contains(previousStatus) ||
        json['askLocation'] is! bool ||
        verdict == CheckinVerdict.present &&
            attendanceStatus != AttendanceCheckinStatus.present ||
        verdict == CheckinVerdict.late &&
            attendanceStatus != AttendanceCheckinStatus.late) {
      throw const FormatException('Invalid attendance result');
    }
    return CheckinResult(
      status: status as int,
      verdict: verdict,
      previousStatus: previous as int?,
      askLocation: json['askLocation'] as bool,
    );
  }
}

abstract final class SubjectAttendanceSummaryDto {
  static SubjectAttendanceSummary fromJson(Map<String, dynamic> json) {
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

abstract final class AttendanceHistoryRecordDto {
  static AttendanceHistoryRecord fromJson(Map<String, dynamic> json) {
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

abstract final class MyAttendanceSummaryDto {
  static MyAttendanceSummary fromJson(Map<String, dynamic> json) {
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
            return SubjectAttendanceSummaryDto.fromJson(value);
          })
          .toList(growable: false),
      absences: rawAbsences
          .map((value) {
            if (value is! Map<String, dynamic>) {
              throw const FormatException('Invalid history record');
            }
            return AttendanceHistoryRecordDto.fromJson(value);
          })
          .toList(growable: false),
    );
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
