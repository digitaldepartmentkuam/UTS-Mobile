import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../../../../core/network/session_coordinator.dart';

import '../domain/schedule_models.dart';
import '../domain/schedule_repository.dart';
import '../domain/schedule_references.dart';
import '../domain/attendance_models.dart';

class ApiScheduleRepository implements ScheduleRepository {
  ApiScheduleRepository(this._dio);
  final Dio _dio;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> response) {
    final value = response.data?['data'];
    if (value is Map<String, dynamic>) return value;
    throw const ScheduleFailure(null, 'Invalid response');
  }

  List<Map<String, dynamic>> _rows(Object? value) {
    final raw = value is List
        ? value
        : value is Map<String, dynamic>
        ? (value['items'] ?? value['rows']) as List? ?? const []
        : const [];
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  @override
  Future<StudentProfile> getStudent() async {
    try {
      return StudentProfile.fromJson(
        _data(
          await _dio.get<Map<String, dynamic>>(
            '/api/student/me',
            options: protectedSessionOptions,
          ),
        ),
      );
    } on DioException catch (e) {
      throw ScheduleFailure(e.response?.statusCode, e);
    }
  }

  @override
  Future<List<AcademicTerm>> getTerms() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/timetable/terms/all',
        options: protectedSessionOptions,
      );
      final value = response.data?['data'];
      final list = value is List
          ? value
          : value is Map<String, dynamic>
          ? (value['items'] as List? ?? const [])
          : const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(AcademicTerm.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ScheduleFailure(e.response?.statusCode, e);
    }
  }

  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/timetable/grid/byGroup',
        queryParameters: {
          'termIdEnc': termIdEnc,
          'idEnc': groupIdEnc,
          'week': week,
          'publishedOnly': true,
        },
        options: protectedSessionOptions,
      );
      final grid = TimetableGrid.fromJson(_data(response));
      if (kDebugMode) {
        debugPrint(
          '[schedule] gridStatus=${response.statusCode} '
          'sourceSessions=${grid.rawSessionCount} '
          'invalidDates=${grid.invalidDateCount}',
        );
      }
      return grid;
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[schedule] gridStatus=${e.response?.statusCode ?? 'network-error'}',
        );
      }
      throw ScheduleFailure(e.response?.statusCode, e);
    } on FormatException catch (e) {
      throw ScheduleFailure(null, e);
    }
  }

  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/attendance/myStatus',
        queryParameters: {'sessionIdEnc': sessionIdEnc},
        options: protectedSessionOptions,
      );
      final value = response.data?['data'];
      if (value is! Map<String, dynamic>) {
        throw const AttendanceFailure(statusCode: null);
      }
      return MyAttendanceStatus.fromJson(value);
    } on DioException catch (e) {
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
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: body,
        options: protectedSessionOptions,
      );
      final value = response.data?['data'];
      if (value is! Map<String, dynamic>) {
        throw const AttendanceFailure(statusCode: null);
      }
      final result = CheckinResult.fromJson(value);
      if (result.verdict == CheckinVerdict.unknown) {
        throw const AttendanceFailure(
          statusCode: 200,
          serverCode: 'unknown-verdict',
        );
      }
      return result;
    } on DioException catch (e) {
      throw _attendanceFailure(e);
    }
  }

  AttendanceFailure _attendanceFailure(DioException error) {
    final body = error.response?.data;
    final map = body is Map<String, dynamic> ? body : const <String, dynamic>{};
    final details = map['details'];
    return AttendanceFailure(
      statusCode: error.response?.statusCode,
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
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/subject/all',
        queryParameters: {
          'pageNumber': pageNumber,
          'pageSize': pageSize,
          'sortBy': 'SubjectName',
        },
        options: protectedSessionOptions,
      );
      final data = response.data?['data'];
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
    } on DioException catch (e) {
      throw ScheduleFailure(e.response?.statusCode, e);
    }
  }

  @override
  Future<Map<String, String>> getRooms() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/room/all',
        options: protectedSessionOptions,
      );
      return _mapReferences(
        _rows(response.data?['data']),
        idField: 'roomID_Enc',
        nameFor: (row) => row['roomNumber']?.toString(),
      );
    } on DioException catch (e) {
      throw ScheduleFailure(e.response?.statusCode, e);
    }
  }

  @override
  Future<Map<String, String>> getTeachers() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/studentgroups/curatorCandidates',
        options: protectedSessionOptions,
      );
      return _mapReferences(
        _rows(response.data?['data']),
        idField: 'staffID_Enc',
        nameFor: (row) {
          final fullName = row['fullName'] as String?;
          if (fullName?.trim().isNotEmpty == true) return fullName;
          return '${row['lastName'] ?? ''} ${row['firstName'] ?? ''}'.trim();
        },
      );
    } on DioException catch (e) {
      throw ScheduleFailure(e.response?.statusCode, e);
    }
  }

  @override
  Future<Map<String, String>> getGroups() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/student/groups',
        options: protectedSessionOptions,
      );
      return _mapReferences(
        _rows(response.data?['data']),
        idField: 'groupID_Enc',
        nameFor: (row) => row['groupName'] as String?,
      );
    } on DioException catch (e) {
      throw ScheduleFailure(e.response?.statusCode, e);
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
