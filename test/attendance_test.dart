import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';

import 'dart:async';

import 'helpers/attendance_device.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_panel.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_qr_scanner.dart';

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

class _AttendanceRepo
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  int checkins = 0;
  int statusLoads = 0;
  bool failStatus = false;
  String? receivedCode;
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    statusLoads++;
    if (failStatus) throw const ScheduleFailure(503);
    return MyAttendanceStatusDto.fromJson({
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

class _PendingAttendanceRepo extends _AttendanceRepo {
  final pending = Completer<CheckinResult>();
  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => pending.future;
}

void main() {
  testWidgets('lesson start changes the UI while preserving server marks', (
    tester,
  ) async {
    final startsAt = DateTime(2026, 12, 11, 9);
    var now = startsAt.subtract(const Duration(minutes: 1));
    var marked = true;
    final l10n = lookupAppLocalizations(const Locale('en'));
    final container = ProviderContainer(
      overrides: [
        scheduleNowProvider.overrideWithValue(() => now),
        attendanceStatusProvider.overrideWith(
          (_, _) async => MyAttendanceStatusDto.fromJson({
            'marked': marked,
            'status': 3,
            'codeState': 'notyet',
            'codeOpensAt': '2026-12-11 09:00',
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AttendancePanel(sessionId: 'session', startsAt: startsAt),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.attendanceLessonNotStarted), findsOneWidget);
    expect(find.text(l10n.attendanceStatusExcused), findsOneWidget);
    expect(find.textContaining('9:00'), findsOneWidget);

    now = startsAt;
    await tester.pump(const Duration(minutes: 1));
    expect(find.text(l10n.attendanceLessonNotStarted), findsNothing);
    expect(find.text(l10n.attendanceStatusExcused), findsOneWidget);

    marked = false;
    container.invalidate(attendanceStatusProvider('session'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.attendanceNotMarked), findsOneWidget);
    expect(find.text(l10n.attendanceStatusExcused), findsNothing);
    expect(find.text(l10n.attendanceStatusAbsent), findsNothing);
  });

  testWidgets('PIN completion does not touch a disposed text controller', (
    tester,
  ) async {
    final repository = _PendingAttendanceRepo();
    final container = ProviderContainer(
      overrides: [
        attendanceCheckinRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AttendancePanel(sessionId: 'session')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('attendance-pin-field')),
      '0123',
    );
    await tester.tap(find.byKey(const Key('attendance-pin-submit')));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    repository.pending.complete(
      const CheckinResult(
        status: 1,
        verdict: CheckinVerdict.present,
        previousStatus: null,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('accepted PIN and QR survive a failed status refresh', () async {
    for (final useQr in [false, true]) {
      final repository = _AttendanceRepo()..failStatus = true;
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      final action = container.read(attendanceActionProvider.notifier);
      final result = await (useQr
          ? action.submitQr('session', 'token')
          : action.submitPin('session', '0123'));
      expect(result?.verdict, CheckinVerdict.present);
      await expectLater(
        container.read(attendanceStatusProvider('session').future),
        throwsA(isA<ScheduleFailure>()),
      );
      expect(
        container.read(attendanceActionProvider)['session']?.hasError,
        isFalse,
      );
      expect(
        container.read(attendanceStatusProvider('session')).hasError,
        isTrue,
      );
      expect(repository.checkins, 1);
      container.dispose();
    }
  });

  test('camera resource is disposed even if stopping fails', () async {
    var disposes = 0;
    final lease = CameraLease(
      stop: () async => throw StateError('stop failed'),
      disposeResource: () async => disposes++,
    );
    await expectLater(lease.close(), throwsStateError);
    await lease.close();
    expect(disposes, 1);
  });

  for (final failure in ['stop', 'submit', 'resume', 'none']) {
    test(
      'QR operation handles $failure and resumes only when needed',
      () async {
        final calls = <String>[];
        final future = runQrSubmission(
          stop: () async {
            calls.add('stop');
            if (failure == 'stop') throw StateError('stop');
          },
          submit: () async {
            calls.add('submit');
            if (failure == 'submit') throw StateError('submit');
            return failure == 'none';
          },
          resume: () async {
            calls.add('resume');
            if (failure == 'resume') throw StateError('resume');
          },
          isActive: () => true,
        );
        if (failure == 'none') {
          expect(await future, isTrue);
          expect(calls, ['stop', 'submit']);
        } else {
          await expectLater(future, throwsStateError);
          expect(calls.last, 'resume');
        }
      },
    );
  }

  test('QR does not submit or restart after disposal during stop', () async {
    var active = true;
    final calls = <String>[];
    final result = await runQrSubmission(
      stop: () async {
        active = false;
        calls.add('stop');
      },
      submit: () async {
        calls.add('submit');
        return false;
      },
      resume: () async {
        calls.add('resume');
      },
      isActive: () => active,
    );
    expect(result, isFalse);
    expect(calls, ['stop']);
  });

  test('QR does not restart after disposal during submission', () async {
    var active = true;
    var resumes = 0;
    await runQrSubmission(
      stop: () async {},
      submit: () async {
        active = false;
        throw StateError('disposed');
      },
      resume: () async => resumes++,
      isActive: () => active,
    ).catchError((Object _) => false);
    expect(resumes, 0);
  });

  test('parses MyStatusDTO and every code state', () {
    final status = MyAttendanceStatusDto.fromJson({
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
        'success': true,
        'data': {
          'status': 0,
          'verdict': 'present',
          'previousStatus': null,
          'askLocation': false,
        },
      }),
    ]);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final result = await attendanceTestRepository(dio)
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
      await attendanceTestRepository(dio)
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
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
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
