import 'attendance_summary.dart';

abstract interface class AttendanceSummaryRepository {
  Future<MyAttendanceSummary> getMySummary(String termIdEnc);
}

class AttendanceSummaryFailure implements Exception {
  const AttendanceSummaryFailure({required this.kind, this.statusCode});
  final AttendanceSummaryFailureKind kind;
  final int? statusCode;
}

enum AttendanceSummaryFailureKind { network, unauthorized, forbidden, invalid }
