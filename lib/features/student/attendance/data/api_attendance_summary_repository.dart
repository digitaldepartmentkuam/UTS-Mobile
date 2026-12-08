import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';

import '../domain/attendance_summary.dart';
import '../domain/attendance_summary_repository.dart';

/// Protected ApiHandler-репозиторий сводки посещаемости.
///
/// Проверяет соответствие `termIdEnc` и сохраняет различие между 401, 403 и
/// повреждённым ответом.
class ApiAttendanceSummaryRepository implements AttendanceSummaryRepository {
  ApiAttendanceSummaryRepository(Dio dio) : this.withHandler(ApiHandler(dio));
  const ApiAttendanceSummaryRepository.withHandler(this._handler);
  final ApiHandler _handler;

  @override
  Future<MyAttendanceSummary> getMySummary(String termIdEnc) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/attendance/mySummary',
        method: 'GET',
        queryParameters: {'termIdEnc': termIdEnc},
        options: protectedSessionOptions,
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Missing data');
      }
      final summary = MyAttendanceSummaryDto.fromJson(data);
      if (summary.termIdEnc != termIdEnc) {
        throw const FormatException('Unexpected term');
      }
      return summary;
    } on ApiTransportException catch (error) {
      final status = error.statusCode;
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
