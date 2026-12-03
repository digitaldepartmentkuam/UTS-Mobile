import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';

import '../domain/schedule_models.dart';
import '../domain/schedule_repository.dart';
import '../domain/schedule_reference_repository.dart';
import '../../attendance/domain/attendance_checkin_repository.dart';
import '../domain/schedule_references.dart';

import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';

/// Dio-реализация расписания и check-in с endpoint-specific parsing.
///
/// Выполнение HTTP унифицировано через ApiHandler, а parsing verdict и
/// feature-specific failures остаются в этом репозитории.
class ApiScheduleRepository
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  ApiScheduleRepository(Dio dio) : this.withHandler(ApiHandler(dio));
  ApiScheduleRepository.withHandler(this._handler);
  final ApiHandler _handler;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> response) {
    final value = _payload(response);
    if (value is Map<String, dynamic>) return value;
    throw const ScheduleFailure(null, 'Invalid response');
  }

  Object? _payload(Response<Map<String, dynamic>> response) {
    final body = response.data;
    if (body == null ||
        (body.containsKey('success') && body['success'] != true) ||
        !body.containsKey('data')) {
      throw const ScheduleFailure(null, 'Invalid response');
    }
    return body['data'];
  }

  List<Map<String, dynamic>> _rows(Object? value) {
    final raw = value is Map<String, dynamic>
        ? (value['items'] ?? value['rows'])
        : value;
    if (raw is! List || raw.any((row) => row is! Map<String, dynamic>)) {
      throw const ScheduleFailure(null, 'Invalid response');
    }
    return raw.cast<Map<String, dynamic>>().toList(growable: false);
  }

  @override
  Future<StudentProfile> getStudent() async {
    try {
      return StudentProfileDto.fromJson(
        _data(
          await _handler.request<Map<String, dynamic>>(
            '/api/student/me',
            method: 'GET',
            options: protectedSessionOptions,
          ),
        ),
      );
    } on ApiTransportException catch (e) {
      throw ScheduleFailure(e.statusCode, e);
    }
  }

  @override
  Future<List<AcademicTerm>> getTerms() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/timetable/terms/all',
        method: 'GET',
        options: protectedSessionOptions,
      );
      final value = _payload(response);
      final list = _rows(value);
      return list
          .whereType<Map<String, dynamic>>()
          .map(AcademicTermDto.fromJson)
          .toList();
    } on ApiTransportException catch (e) {
      throw ScheduleFailure(e.statusCode, e);
    }
  }

  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) async {
    try {
      final (response, isStudentWeek) = await _requestGrid(
        termIdEnc: termIdEnc,
        groupIdEnc: groupIdEnc,
        week: week,
      );
      final grid = TimetableGridDto.fromJson(
        _data(response),
        isStudentWeek: isStudentWeek,
      );
      if (kDebugMode) {
        debugPrint(
          '[schedule] gridStatus=${response.statusCode} '
          'sourceSessions=${grid.rawSessionCount} '
          'invalidDates=${grid.invalidDateCount}',
        );
      }
      return grid;
    } on ApiTransportException catch (e) {
      if (kDebugMode) {
        final body = e.responseData;
        final requestId = body is Map ? body['requestId'] : null;
        final safeTag = RegExp(r'^[a-zA-Z0-9_-]{1,100}$');
        final code = e.details.code;
        debugPrint(
          '[schedule] gridStatus=${e.statusCode ?? 'none'} '
          'kind=${e.kind.name} '
          'code=${code != null && safeTag.hasMatch(code) ? code : '-'} '
          'requestId=${requestId is String && safeTag.hasMatch(requestId) ? requestId : '-'}',
        );
      }
      throw ScheduleFailure(e.statusCode, e);
    } on FormatException catch (e) {
      throw ScheduleFailure(null, e);
    }
  }

  Future<(Response<Map<String, dynamic>>, bool)> _requestGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/timetable/grid/byGroup',
        method: 'GET',
        queryParameters: {
          'termIdEnc': termIdEnc,
          'idEnc': groupIdEnc,
          'week': week,
          'publishedOnly': true,
        },
        options: protectedSessionOptions,
      );
      return (response, false);
    } on ApiTransportException catch (error) {
      if (error.statusCode != 403 || error.details.code != 'not_for_app') {
        rethrow;
      }
      // This endpoint authorizes the caller's own week on the server.
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/timetable/student/week',
        method: 'GET',
        queryParameters: {'termIdEnc': termIdEnc, 'week': week},
        options: protectedSessionOptions,
      );
      return (response, true);
    }
  }

  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/attendance/myStatus',
        method: 'GET',
        queryParameters: {'sessionIdEnc': sessionIdEnc},
        options: protectedSessionOptions,
      );
      final value = _payload(response);
      if (value is! Map<String, dynamic>) {
        throw const AttendanceFailure(statusCode: null);
      }
      return MyAttendanceStatusDto.fromJson(value);
    } on ApiTransportException catch (e) {
      throw _attendanceFailure(e);
    }
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => _checkin('/api/attendance/checkin/pin', {
    'sessionID_Enc': sessionIdEnc,
    'code': code,
  });

  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) => _checkin('/api/attendance/checkin', {
    'sessionID_Enc': sessionIdEnc,
    'token': token,
  });

  Future<CheckinResult> _checkin(String path, Map<String, String> body) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        path,
        method: 'POST',
        data: body,
        options: protectedSessionOptions,
      );
      final value = _payload(response);
      if (value is! Map<String, dynamic>) {
        throw const AttendanceFailure(statusCode: null);
      }
      final result = CheckinResultDto.fromJson(value);
      if (result.verdict == CheckinVerdict.unknown) {
        throw const AttendanceFailure(
          statusCode: 200,
          serverCode: 'unknown-verdict',
        );
      }
      return result;
    } on ApiTransportException catch (e) {
      throw _attendanceFailure(e);
    }
  }

  AttendanceFailure _attendanceFailure(ApiTransportException error) {
    final body = error.responseData;
    final map = body is Map<String, dynamic> ? body : const <String, dynamic>{};
    final details = map['details'];
    return AttendanceFailure(
      statusCode: error.statusCode,
      serverCode: details is Map<String, dynamic>
          ? details['code']?.toString()
          : null,
      safeMessage: map['message']?.toString(),
    );
  }

  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/subject/all',
        method: 'GET',
        queryParameters: {
          'pageNumber': pageNumber,
          'pageSize': pageSize,
          'sortBy': 'SubjectName',
        },
        options: protectedSessionOptions,
      );
      final data = _payload(response);
      final container = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      final entries = <String, String>{};
      for (final row in _rows(data)) {
        final id = row['subjectID_Enc'] as String?;
        final name = row['name'] as String?;
        if (id != null &&
            id.isNotEmpty &&
            name != null &&
            name.trim().isNotEmpty) {
          entries[id] = name.trim();
        }
      }
      return SubjectReferencePage(
        items: entries,
        pageNumber: (container['pageNumber'] as num?)?.toInt() ?? pageNumber,
        pageSize: (container['pageSize'] as num?)?.toInt() ?? pageSize,
        totalCount: (container['totalCount'] as num?)?.toInt(),
      );
    } on ApiTransportException catch (e) {
      throw ScheduleFailure(e.statusCode, e);
    }
  }

  @override
  Future<Map<String, String>> getRooms() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/room/all',
        method: 'GET',
        options: protectedSessionOptions,
      );
      return _mapReferences(
        _rows(_payload(response)),
        idField: 'roomID_Enc',
        nameFor: (row) => row['roomNumber']?.toString(),
      );
    } on ApiTransportException catch (e) {
      throw ScheduleFailure(e.statusCode, e);
    }
  }

  @override
  Future<Map<String, String>> getTeachers() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/studentgroups/curatorCandidates',
        method: 'GET',
        options: protectedSessionOptions,
      );
      return _mapReferences(
        _rows(_payload(response)),
        idField: 'staffID_Enc',
        nameFor: (row) {
          final fullName = row['fullName'] as String?;
          if (fullName?.trim().isNotEmpty == true) return fullName;
          return '${row['lastName'] ?? ''} ${row['firstName'] ?? ''}'.trim();
        },
      );
    } on ApiTransportException catch (e) {
      throw ScheduleFailure(e.statusCode, e);
    }
  }

  @override
  Future<Map<String, String>> getGroups() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/student/groups',
        method: 'GET',
        options: protectedSessionOptions,
      );
      return _mapReferences(
        _rows(_payload(response)),
        idField: 'groupID_Enc',
        nameFor: (row) => row['groupName'] as String?,
      );
    } on ApiTransportException catch (e) {
      throw ScheduleFailure(e.statusCode, e);
    }
  }

  Map<String, String> _mapReferences(
    List<Map<String, dynamic>> rows, {
    required String idField,
    required String? Function(Map<String, dynamic>) nameFor,
  }) {
    final result = <String, String>{};
    for (final row in rows) {
      final id = row[idField] as String?;
      final name = nameFor(row)?.trim();
      if (id != null && id.isNotEmpty && name != null && name.isNotEmpty) {
        result[id] = name;
      }
    }
    return result;
  }
}
