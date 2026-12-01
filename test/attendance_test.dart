import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/data/api_schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/attendance_qr_scanner.dart';

class _Spec {
  const _Spec(this.status, this.body);
  final int status;
  final Object body;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.responses);
  final List<_Spec> responses;
  final List<RequestOptions> requests = [];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final spec = responses.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(spec.body),
      spec.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _AttendanceRepo implements ScheduleRepository {
  int checkins = 0;
  int statusLoads = 0;
  String? receivedCode;
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    statusLoads++;
    return MyAttendanceStatus.fromJson({
      'marked': checkins > 0,
      'codeState': 'open',
      'codeWindowMin': 10,
    });
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) async {
    checkins++;
    receivedCode = code;
    return const CheckinResult(
      status: 1,
      verdict: CheckinVerdict.present,
      previousStatus: null,
    );
  }

  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) async {
    checkins++;
    return const CheckinResult(
      status: 1,
      verdict: CheckinVerdict.present,
      previousStatus: null,
    );
  }

  @override
  Future<StudentProfile> getStudent() => throw UnimplementedError();
  @override
  Future<List<AcademicTerm>> getTerms() => throw UnimplementedError();
  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) => throw UnimplementedError();
  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) => throw UnimplementedError();
  @override
  Future<Map<String, String>> getRooms() => throw UnimplementedError();
  @override
  Future<Map<String, String>> getTeachers() => throw UnimplementedError();
  @override
  Future<Map<String, String>> getGroups() => throw UnimplementedError();
}

void main() {
  test('parses MyStatusDTO and every code state', () {
    final status = MyAttendanceStatus.fromJson({
      'marked': true,
      'status': 1,
      'source': 2,
      'isMadeUp': false,
      'markedAt': '2026-10-30T09:01:00Z',
      'codeState': 'open',
      'codeWindowMin': 10,
      'codeOpensAt': '2026-10-30T09:00:00Z',
      'codeClosesAt': '2026-10-30T09:10:00Z',
      'codeSecondsToChange': 20,
    });
    expect(status.marked, isTrue);
    expect(status.codeSecondsToChange, 20);
    expect(AttendanceCodeState.fromServer('open'), AttendanceCodeState.open);
    expect(
      AttendanceCodeState.fromServer('notyet'),
      AttendanceCodeState.notYet,
    );
    expect(
      AttendanceCodeState.fromServer('closed'),
      AttendanceCodeState.closed,
    );
    expect(AttendanceCodeState.fromServer('off'), AttendanceCodeState.off);
    expect(
      AttendanceCodeState.fromServer('anything'),
      AttendanceCodeState.unavailable,
    );
  });

  test('preserves leading zero PIN and parses verdict', () async {
    final adapter = _Adapter([
      const _Spec(200, {
        'data': {'status': 1, 'verdict': 'present', 'previousStatus': null},
      }),
    ]);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final result = await ApiScheduleRepository(dio)
        .checkinWithPin(sessionIdEnc: 'session', code: '0123');
    expect((adapter.requests.single.data as Map)['code'], '0123');
    expect(result.verdict, CheckinVerdict.present);
  });

  test('validates trusted QR, domain and lesson', () {
    final origin = Uri.parse('https://uts.example.kz');
    expect(
      AttendanceQrPayload.parse(
        raw: 'https://uts.example.kz/checkin?s=lesson&t=token',
        trustedOrigin: origin,
        expectedSessionId: 'lesson',
      )?.token,
      'token',
    );
    expect(
      AttendanceQrPayload.parse(
        raw: 'https://evil.example/checkin?s=lesson&t=token',
        trustedOrigin: origin,
        expectedSessionId: 'lesson',
      ),
      isNull,
    );
    expect(
      AttendanceQrPayload.parse(
        raw: 'https://uts.example.kz/checkin?s=other&t=token',
        trustedOrigin: origin,
        expectedSessionId: 'lesson',
      ),
      isNull,
    );
  });

  test('QR is remembered only when the scanner asks to', () {
    final gate = QrSubmissionGate();
    expect(gate.alreadyHandled('qr'), isFalse);
    gate.remember('qr');
    expect(gate.alreadyHandled('qr'), isTrue);
  });

  test('parses all supported verdicts', () {
    expect(CheckinVerdict.fromServer('present'), CheckinVerdict.present);
    expect(CheckinVerdict.fromServer('late'), CheckinVerdict.late);
    expect(CheckinVerdict.fromServer('already'), CheckinVerdict.already);
    expect(
      CheckinVerdict.fromServer('already-teacher'),
      CheckinVerdict.alreadyTeacher,
    );
    expect(CheckinVerdict.fromServer('corrected'), CheckinVerdict.corrected);
  });

  test('maps HTTP details and never retries POST automatically', () async {
    final adapter = _Adapter([
      const _Spec(400, {
        'message': 'Invalid',
        'details': {'code': 'bad-pin'},
      }),
    ]);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    try {
      await ApiScheduleRepository(dio)
          .checkinWithPin(sessionIdEnc: 'session', code: '0000');
      fail('Expected failure');
    } on AttendanceFailure catch (error) {
      expect(error.statusCode, 400);
      expect(error.serverCode, 'bad-pin');
    }
    expect(adapter.requests, hasLength(1));
  });

  test(
    'controller refreshes server status after successful check-in',
    () async {
      final repository = _AttendanceRepo();
      final container = ProviderContainer(
        overrides: [scheduleRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(attendanceStatusProvider('session').future);
      await container
          .read(attendanceActionProvider.notifier)
          .submitPin('session', '0123');
      expect(repository.receivedCode, '0123');
      expect(repository.statusLoads, 2);
      expect(
        (await container.read(attendanceStatusProvider('session').future))
            .marked,
        isTrue,
      );
    },
  );

  test('camera lease stops and disposes exactly once', () async {
    var stops = 0;
    var disposes = 0;
    final lease = CameraLease(
      stop: () async => stops++,
      disposeResource: () async => disposes++,
    );
    await lease.close();
    await lease.close();
    expect(stops, 1);
    expect(disposes, 1);
  });
}
