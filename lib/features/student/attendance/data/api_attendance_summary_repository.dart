import 'package:dio/dio.dart';

import '../../../../core/network/session_coordinator.dart';

import '../domain/attendance_summary.dart';
import '../domain/attendance_summary_repository.dart';

class ApiAttendanceSummaryRepository implements AttendanceSummaryRepository {
  const ApiAttendanceSummaryRepository(this._dio);
  final Dio _dio;

  @override
  Future<MyAttendanceSummary> getMySummary(String termIdEnc) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/attendance/mySummary',
        queryParameters: {'termIdEnc': termIdEnc},
        options: protectedSessionOptions,
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Missing data');
      }
      final summary = MyAttendanceSummary.fromJson(data);
      if (summary.termIdEnc != termIdEnc) {
        throw const FormatException('Unexpected term');
      }
      return summary;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      throw AttendanceSummaryFailure(
        statusCode: status,
        kind: switch (status) {
          401 => AttendanceSummaryFailureKind.unauthorized,
          403 => AttendanceSummaryFailureKind.forbidden,
          _ => AttendanceSummaryFailureKind.network,
        },
      );
    } on FormatException {
      throw const AttendanceSummaryFailure(
        kind: AttendanceSummaryFailureKind.invalid,
      );
    }
  }
}
