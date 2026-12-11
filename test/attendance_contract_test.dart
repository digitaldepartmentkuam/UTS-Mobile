import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_location.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/features/student/attendance/data/device_attendance_location_service.dart';
import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/features/student/schedule/data/api_schedule_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'helpers/attendance_device.dart';
import 'helpers/http.dart';

class _Wire extends JsonQueueAdapter {
  _Wire(super.responses);
  final bodies = <Object?>[];
  bool emptyReply = false;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = await requestStream!.expand((bytes) => bytes).toList();
    bodies.add(jsonDecode(utf8.decode(bytes)));
    if (emptyReply) {
      requests.add(options);
      return ResponseBody.fromString(
        '',
        responses.removeAt(0).status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return super.fetch(options, requestStream, cancelFuture);
  }
}

class _BrokenIdentity implements DeviceIdentityService {
  @override
  Future<String> getOrCreateDeviceKey() async => throw StateError('storage');
}

class _PermissionDialogGeo extends GeolocatorPlatform {
  final permission = Completer<LocationPermission>();
  final positions = StreamController<Position>.broadcast();
  int starts = 0;
  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;
  @override
  Future<LocationPermission> requestPermission() {
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.inactive,
    );
    return permission.future;
  }

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    starts++;
    return positions.stream;
  }
}

Map<String, dynamic> _result({
  String verdict = 'present',
  int status = 0,
  int? previous,
  bool ask = false,
}) => jsonEnvelope({
  'status': status,
  'verdict': verdict,
  'previousStatus': previous,
  'askLocation': ask,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Wire wire;
  late ApiScheduleRepository repository;
  late MemoryDeviceIdentityService identity;
  void setup(List<JsonReply> replies) {
    wire = _Wire(replies);
    identity = MemoryDeviceIdentityService();
    repository = ApiScheduleRepository(
      Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = wire,
      deviceIdentity: identity,
      deviceInfo: const AttendanceDeviceInfo(),
    );
  }

  test('QR and PIN send actual POST JSON, stable deviceID and runtime X-UTS-Client', () async {
    setup([JsonReply(200, _result(ask: true)), JsonReply(200, _result())]);
    final key = await identity.getOrCreateDeviceKey();
    final qr = await repository.checkinWithQr(
      sessionIdEnc: 's+encoded',
      token: 't+encoded',
    );
    final pin = await repository.checkinWithPin(
      sessionIdEnc: 'lesson',
      code: '0123',
    );
    expect(qr.askLocation, true);
    expect(pin.askLocation, false);
    expect(wire.requests.map((r) => r.method), ['POST', 'POST']);
    expect(wire.requests.map((r) => r.path), [
      '/api/attendance/checkin',
      '/api/attendance/checkin/pin',
    ]);
    expect(wire.bodies, [
      {'sessionID_Enc': 's+encoded', 'token': 't+encoded', 'deviceID': key},
      {'sessionID_Enc': 'lesson', 'code': '0123', 'deviceID': key},
    ]);
    for (final request in wire.requests) {
      expect(request.contentType, Headers.jsonContentType);
      expect(request.headers['X-UTS-Client'], 'android/1.4.0+37');
      expect(
        request.extra['uts.session.policy'].toString(),
        contains('protected'),
      );
    }
  });

  test('device failure does not send check-in without deviceID', () async {
    setup([]);
    final broken = ApiScheduleRepository(
      Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = wire,
      deviceIdentity: _BrokenIdentity(),
      deviceInfo: const AttendanceDeviceInfo(),
    );
    await expectLater(
      broken.checkinWithQr(sessionIdEnc: 's', token: 't'),
      throwsA(
        isA<AttendanceFailure>().having(
          (e) => e.serverCode,
          'code',
          'device_unavailable',
        ),
      ),
    );
    expect(wire.requests, isEmpty);
  });

  test('request boundary rejects malformed attendance PIN and preserves leading zeroes', () async {
    setup([JsonReply(200, _result())]);
    for (final code in ['', '123', '12345', '12a4', ' 123', '１２３４']) {
      await expectLater(
        repository.checkinWithPin(sessionIdEnc: 'lesson', code: code),
        throwsA(
          isA<AttendanceFailure>().having(
            (e) => e.code,
            'code',
            AttendanceFailureCode.digits,
          ),
        ),
      );
    }
    expect(wire.requests, isEmpty);
    await repository.checkinWithPin(sessionIdEnc: 'lesson', code: '0123');
    expect((wire.bodies.single as Map)['code'], '0123');
    expect(wire.requests, hasLength(1));
  });

  test(
    'permission inactive/resumed leads to real location POST and saved receipt',
    () async {
      final originalPlatform = GeolocatorPlatform.instance;
      final geo = _PermissionDialogGeo();
      final service = DeviceAttendanceLocationService();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      GeolocatorPlatform.instance = geo;
      WidgetsBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      addTearDown(() async {
        service.cancel();
        GeolocatorPlatform.instance = originalPlatform;
        debugDefaultTargetPlatformOverride = null;
        await geo.positions.close();
      });
      setup([
        JsonReply(200, _result(ask: true)),
        const JsonReply(200, {'saved': true, 'reason': null}),
      ]);
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
          attendanceLocationRepositoryProvider.overrideWithValue(repository),
          attendanceLocationServiceProvider.overrideWithValue(service),
          attendanceStatusProvider.overrideWith(
            (ref, id) async =>
                MyAttendanceStatusDto.fromJson({'marked': true, 'status': 0}),
          ),
        ],
      );
      addTearDown(container.dispose);
      final action = container.read(attendanceActionProvider.notifier);
      final accepted = await action.submitQr(
        'synthetic-private-session',
        'synthetic-private-token',
      );
      expect(accepted?.verdict, CheckinVerdict.present);
      final pending = action.sendRequestedLocation(
        'synthetic-private-session',
        explain: () async => true,
      );
      await Future<void>.delayed(Duration.zero);
      geo.permission.complete(LocationPermission.whileInUse);
      await Future<void>.delayed(Duration.zero);
      expect(geo.starts, 0);
      expect(wire.requests, hasLength(1));
      WidgetsBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      await Future<void>.delayed(Duration.zero);
      expect(geo.starts, 1);
      geo.positions.add(
        Position(
          latitude: 53.28,
          longitude: 69.38,
          timestamp: DateTime.now(),
          accuracy: 20,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
      );
      await pending;
      expect(wire.requests.last.method, 'POST');
      expect(wire.requests.last.path, '/api/attendance/checkin/location');
      expect(wire.bodies.last, {
        'sessionID_Enc': 'synthetic-private-session',
        'status': 'ok',
        'lat': 53.28,
        'lng': 69.38,
        'accuracyM': 20.0,
      });
      expect(
        container.read(
          attendanceLocationProgressProvider,
        )['synthetic-private-session'],
        AttendanceLocationProgress.saved,
      );
    },
  );

  for (final verdict in [
    'present',
    'late',
    'already',
    'already-teacher',
    'corrected',
  ]) {
    test(
      'accepts $verdict and reads inner status instead of API 200',
      () async {
        setup([
          JsonReply(
            200,
            _result(
              verdict: verdict,
              status: verdict == 'late' ? 2 : 0,
              previous: verdict == 'corrected' ? 3 : null,
            ),
          ),
        ]);
        final result = await repository.checkinWithQr(
          sessionIdEnc: 's',
          token: 't',
        );
        expect(result.verdict, CheckinVerdict.fromServer(verdict));
        expect(result.status, verdict == 'late' ? 2 : 0);
        expect(result.previousStatus, verdict == 'corrected' ? 3 : null);
      },
    );
  }

  test(
    'malformed or success=false responses never become accepted attendance',
    () async {
      final valid = _result()['data'] as Map<String, dynamic>;
      for (final body in [
        {'success': false, 'data': valid},
        {'data': valid},
        jsonEnvelope({...valid, 'status': 200}),
        jsonEnvelope({...valid, 'status': 0.5}),
        jsonEnvelope({...valid, 'verdict': 'unexpected'}),
        jsonEnvelope({...valid, 'askLocation': 'true'}),
        jsonEnvelope({...valid, 'previousStatus': 2}),
      ]) {
        setup([JsonReply(200, body)]);
        await expectLater(
          repository.checkinWithPin(sessionIdEnc: 's', code: '1234'),
          throwsA(isA<AttendanceFailure>()),
        );
        expect(wire.requests, hasLength(1));
      }
    },
  );

  for (final code in [
    'bad_link',
    'signin',
    'not_found',
    'stale',
    'not_open',
    'notyet',
    'over',
    'not_student',
    'not_in_list',
    'shared_phone',
    'error',
    'bad_id',
    'digits',
    'off',
    'closed',
    'locked',
    'wrong',
    'maintenance',
    'not_for_app',
    'unrecognized',
  ]) {
    test(
      'details.code $code is preserved without POST retry or message guessing',
      () async {
        setup([
          JsonReply(400, {
            'message': 'present',
            'details': {
              'code': code,
              'opensAt': '2026-12-03 09:00',
              'closesAt': '2026-12-03 09:10',
              'minutes': 2,
              'left': 4,
            },
          }),
        ]);
        await expectLater(
          repository.checkinWithQr(sessionIdEnc: 's', token: 't'),
          throwsA(
            isA<AttendanceFailure>()
                .having((e) => e.serverCode, 'code', code)
                .having((e) => e.opensAt, 'campus time', '2026-12-03 09:00')
                .having((e) => e.closesAt, 'campus time', '2026-12-03 09:10')
                .having((e) => e.left, 'left', 4)
                .having((e) => e.minutes, 'minutes', 2),
          ),
        );
        expect(wire.requests, hasLength(1));
      },
    );
  }

  for (final status in [401, 503]) {
    test('empty HTTP $status is a typed failure', () async {
      setup([JsonReply(status, null)]);
      wire.emptyReply = true;
      await expectLater(
        repository.checkinWithPin(sessionIdEnc: 's', code: '1234'),
        throwsA(
          isA<AttendanceFailure>().having(
            (e) => e.statusCode,
            'HTTP status',
            status,
          ),
        ),
      );
    });
  }

  for (final status in AttendanceLocationStatus.values) {
    test(
      'location POST serializes $status with coordinates only for ok',
      () async {
        setup([
          const JsonReply(200, {'saved': true, 'reason': null}),
        ]);
        final location = status == AttendanceLocationStatus.ok
            ? const AttendanceLocation(
                AttendanceLocationStatus.ok,
                lat: 53.28,
                lng: 69.38,
                accuracyM: 20,
              )
            : AttendanceLocation(status);
        expect(
          (await repository.sendLocation(
            sessionIdEnc: 'same-session',
            location: location,
          )).saved,
          true,
        );
        expect(wire.requests.single.method, 'POST');
        expect(wire.requests.single.path, '/api/attendance/checkin/location');
        expect(
          wire.requests.single.headers['X-UTS-Client'],
          'android/1.4.0+37',
        );
        expect(wire.bodies.single, {
          'sessionID_Enc': 'same-session',
          'status': status.name,
          if (status == AttendanceLocationStatus.ok) ...{
            'lat': 53.28,
            'lng': 69.38,
            'accuracyM': 20.0,
          },
        });
      },
    );
  }

  test(
    'location no_checkin/already are receipts; invalid coordinates never sent',
    () async {
      setup([
        const JsonReply(200, {'saved': false, 'reason': 'no_checkin'}),
        const JsonReply(200, {'saved': false, 'reason': 'already'}),
      ]);
      for (final reason in ['no_checkin', 'already']) {
        expect(
          (await repository.sendLocation(
            sessionIdEnc: 's',
            location: const AttendanceLocation(AttendanceLocationStatus.denied),
          )).reason,
          reason,
        );
      }
      await expectLater(
        repository.sendLocation(
          sessionIdEnc: 's',
          location: const AttendanceLocation(
            AttendanceLocationStatus.ok,
            lat: 1000,
            lng: 0,
            accuracyM: 0,
          ),
        ),
        throwsA(isA<AttendanceFailure>()),
      );
      expect(wire.requests, hasLength(2));
    },
  );

  test('secure device identity survives new service instances and user cache invalidation', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final first = SecureDeviceIdentityService();
    final key = await first.getOrCreateDeviceKey();
    expect(key.length, 43);
    final container = ProviderContainer(
      overrides: [deviceIdentityProvider.overrideWithValue(first)],
    );
    addTearDown(container.dispose);
    final generation = container.read(sessionCoordinatorProvider).generation;
    container.read(sessionCoordinatorProvider).advance(generation);
    container.read(Provider<void>((ref) => invalidateUserSessionCache(ref)));
    expect(
      await container.read(deviceIdentityProvider).getOrCreateDeviceKey() ==
          key,
      true,
    );
    expect(
      await SecureDeviceIdentityService().getOrCreateDeviceKey() == key,
      true,
    );
  });
}
