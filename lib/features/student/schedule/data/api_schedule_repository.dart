import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/session_coordinator.dart';
import '../../../../core/security/device_identity_service.dart';
import '../../../../core/security/mobile_device_info_service.dart';
import '../../attendance/data/attendance_dto.dart';
import '../../attendance/domain/attendance_checkin_repository.dart';
import '../../attendance/domain/attendance_location.dart';
import '../../attendance/domain/attendance_models.dart';
import '../domain/schedule_models.dart';
import '../domain/schedule_reference_repository.dart';
import '../domain/schedule_references.dart';
import '../domain/schedule_repository.dart';
import 'schedule_dto.dart';

/// Dio-реализация расписания и check-in с endpoint-specific parsing.
///
/// Выполнение HTTP унифицировано через ApiHandler, а parsing verdict и
/// feature-specific failures остаются в этом репозитории.
class ApiScheduleRepository
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository,
        AttendanceLocationRepository {
  ApiScheduleRepository(
    Dio dio, {
    DeviceIdentityService? deviceIdentity,
    MobileDeviceInfoService? deviceInfo,
  }) : this.withHandler(
         ApiHandler(dio),
         deviceIdentity: deviceIdentity,
         deviceInfo: deviceInfo,
       );
  ApiScheduleRepository.withHandler(
    this._handler, {
    DeviceIdentityService? deviceIdentity,
    MobileDeviceInfoService? deviceInfo,
  }) : _deviceIdentity = deviceIdentity ?? SecureDeviceIdentityService(),
       _deviceInfo = deviceInfo ?? PlatformMobileDeviceInfoService();
  final ApiHandler _handler;
  final DeviceIdentityService _deviceIdentity;
  final MobileDeviceInfoService _deviceInfo;
  static final _deviceKeyPattern = RegExp(r'^[A-Za-z0-9_-]{43}$');
  static final _campusTimePattern = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$');

  Future<MobileDeviceInfo> _readClientInfo() async {
    final info = await _deviceInfo.read();
    if (info.clientType.trim().isEmpty || info.appVersion.trim().isEmpty) {
      throw const AttendanceFailure(
        statusCode: null,
        code: AttendanceFailureCode.deviceUnavailable,
      );
    }
    return info;
  }

  Options _clientOptions(MobileDeviceInfo info, {bool singleAttempt = false}) =>
      protectedSessionOptions.copyWith(
        followRedirects: singleAttempt ? false : null,
        extra: {
          ...?protectedSessionOptions.extra,
          if (singleAttempt) sessionNoAuthReplayExtraKey: true,
        },
        contentType: Headers.jsonContentType,
        headers: {
          'X-UTS-Client': '${info.clientType.toLowerCase()}/${info.appVersion}',
        },
      );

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
  }) async {
    if (!isValidAttendancePin(code)) {
      throw const AttendanceFailure(
        statusCode: null,
        code: AttendanceFailureCode.digits,
      );
    }
    return _checkin('/api/attendance/checkin/pin', {
      'sessionID_Enc': sessionIdEnc,
      'code': code,
    });
  }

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
      String device;
      MobileDeviceInfo info;
      try {
        device = await _deviceIdentity.getOrCreateDeviceKey();
        if (!_deviceKeyPattern.hasMatch(device)) {
          throw const FormatException('Invalid device key');
        }
        info = await _readClientInfo();
      } catch (_) {
        throw const AttendanceFailure(
          statusCode: null,
          code: AttendanceFailureCode.deviceUnavailable,
        );
      }
      final response = await _handler.request<Map<String, dynamic>>(
        path,
        method: 'POST',
        data: {...body, 'deviceID': device},
        options: _clientOptions(info, singleAttempt: true),
      );
      final envelope = response.data;
      if (envelope == null || envelope['success'] != true) {
        throw _attendanceBodyFailure(
          response.statusCode,
          envelope,
          mayHaveCommitted: envelope?['success'] != false,
        );
      }
      final value = envelope['data'];
      if (value is! Map<String, dynamic>) {
        throw const AttendanceFailure(
          statusCode: null,
          code: AttendanceFailureCode.invalidResponse,
          mayHaveCommitted: true,
        );
      }
      return CheckinResultDto.fromJson(value);
    } on ApiTransportException catch (e) {
      final source = e.source;
      final refresh = source?.error;
      final notSent = source != null && _handler.wasNotSent(source);
      final retryableRefresh =
          refresh is RefreshResult &&
          (refresh.isSuccess ||
              refresh.status == RefreshStatus.temporary ||
              refresh.status == RefreshStatus.recoveryRequired);
      final retryAfter = e.details.retryAfter;
      final mayHaveCommitted = switch (e.kind) {
        ApiTransportFailureKind.timeout ||
        ApiTransportFailureKind.connection ||
        ApiTransportFailureKind.invalidResponse => true,
        ApiTransportFailureKind.http => (e.statusCode ?? 0) >= 500,
        _ => false,
      };
      throw _attendanceBodyFailure(
        e.statusCode,
        e.responseData,
        isRetryableCheckin: notSent || retryableRefresh || e.statusCode == 429,
        authorizationRefreshed: refresh is RefreshResult && refresh.isSuccess,
        retryAt: retryAfter == null
            ? null
            : DateTime.now().toUtc().add(Duration(seconds: retryAfter)),
        mayHaveCommitted:
            mayHaveCommitted &&
            !notSent &&
            refresh is! RefreshResult &&
            e.statusCode != 429 &&
            e.details.code != 'maintenance',
      );
    } on FormatException {
      throw const AttendanceFailure(
        statusCode: null,
        code: AttendanceFailureCode.invalidResponse,
        mayHaveCommitted: true,
      );
    }
  }

  AttendanceFailure _attendanceFailure(ApiTransportException error) {
    return _attendanceBodyFailure(error.statusCode, error.responseData);
  }

  AttendanceFailure _attendanceBodyFailure(
    int? statusCode,
    Object? body, {
    bool mayHaveCommitted = false,
    bool isRetryableCheckin = false,
    bool authorizationRefreshed = false,
    DateTime? retryAt,
  }) {
    final map = body is Map<String, dynamic> ? body : const <String, dynamic>{};
    final details = map['details'];
    return AttendanceFailure(
      statusCode: statusCode,
      mayHaveCommitted: mayHaveCommitted,
      isRetryableCheckin: isRetryableCheckin,
      authorizationRefreshed: authorizationRefreshed,
      retryAt: retryAt,
      serverCode: details is Map<String, dynamic>
          ? details['code']?.toString()
          : null,
      opensAt: details is Map && details['opensAt'] is String
          ? _campusTime(details['opensAt'] as String)
          : null,
      closesAt: details is Map && details['closesAt'] is String
          ? _campusTime(details['closesAt'] as String)
          : null,
      minutes: details is Map && details['minutes'] is int
          ? details['minutes'] as int
          : null,
      left: details is Map && details['left'] is int
          ? details['left'] as int
          : null,
    );
  }

  String? _campusTime(String value) {
    if (!_campusTimePattern.hasMatch(value)) return null;
    // UTC is only used to validate components, independently of device DST.
    // The original campus wall clock is returned without timezone conversion.
    final parsed = DateTime.tryParse('${value.replaceFirst(' ', 'T')}:00Z');
    if (parsed == null ||
        parsed.year != int.parse(value.substring(0, 4)) ||
        parsed.month != int.parse(value.substring(5, 7)) ||
        parsed.day != int.parse(value.substring(8, 10)) ||
        parsed.hour != int.parse(value.substring(11, 13)) ||
        parsed.minute != int.parse(value.substring(14, 16))) {
      return null;
    }
    return value;
  }

  @override
  Future<AttendanceLocationReceipt> sendLocation({
    required String sessionIdEnc,
    required AttendanceLocation location,
  }) async {
    if (!location.isValid) {
      throw const AttendanceFailure(
        statusCode: null,
        code: AttendanceFailureCode.badLocation,
      );
    }
    try {
      final info = await _readClientInfo();
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/attendance/checkin/location',
        method: 'POST',
        data: {
          'sessionID_Enc': sessionIdEnc,
          'status': location.status.name,
          if (location.status == AttendanceLocationStatus.ok) ...{
            'lat': location.lat,
            'lng': location.lng,
            'accuracyM': location.accuracyM,
          },
        },
        options: _clientOptions(info),
      );
      final body = response.data;
      if (body == null ||
          body['saved'] is! bool ||
          body['saved'] == false &&
              !{'no_checkin', 'already'}.contains(body['reason']) ||
          body['saved'] == true && body['reason'] != null) {
        throw const AttendanceFailure(
          statusCode: null,
          code: AttendanceFailureCode.invalidResponse,
        );
      }
      return AttendanceLocationReceipt(
        saved: body['saved'] as bool,
        reason: body['reason'] as String?,
      );
    } on ApiTransportException catch (e) {
      throw _attendanceFailure(e);
    }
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
