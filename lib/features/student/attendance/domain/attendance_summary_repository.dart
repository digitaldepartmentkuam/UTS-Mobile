import 'attendance_summary.dart';

/// Загружает агрегированную посещаемость текущего студента за учебный период.
abstract interface class AttendanceSummaryRepository {
  Future<MyAttendanceSummary> getMySummary(String termIdEnc);
}

/// Typed failure сводки посещаемости для выбора безопасного UI-состояния.
class AttendanceSummaryFailure implements Exception {
  const AttendanceSummaryFailure({required this.kind, this.statusCode});
  final AttendanceSummaryFailureKind kind;
  final int? statusCode;
}

enum AttendanceSummaryFailureKind { network, unauthorized, forbidden, invalid }
