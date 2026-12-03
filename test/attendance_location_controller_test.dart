import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_location.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';

class _Repo
    implements AttendanceCheckinRepository, AttendanceLocationRepository {
  bool ask = true;
  bool failSend = false;
  bool failCheckin = false;
  int checkins = 0;
  final locations = <AttendanceLocation>[];
  Completer<CheckinResult>? pending;
  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) async {
    checkins++;
    if (failCheckin) {
      throw const AttendanceFailure(
        statusCode: 400,
        serverCode: 'locked',
        minutes: 5,
      );
    }
    return pending?.future ??
        CheckinResult(
          status: 0,
          verdict: CheckinVerdict.present,
          previousStatus: null,
          askLocation: ask,
        );
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => checkinWithQr(sessionIdEnc: sessionIdEnc, token: code);
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async =>
      MyAttendanceStatusDto.fromJson({
        'marked': true,
        'status': 0,
        'codeState': 'open',
      });
  @override
  Future<AttendanceLocationReceipt> sendLocation({
    required String sessionIdEnc,
    required AttendanceLocation location,
  }) async {
    locations.add(location);
    if (failSend) throw StateError('network');
    return const AttendanceLocationReceipt(saved: true);
  }
}

class _Location implements AttendanceLocationService {
  @override
  bool isForeground = true;
  int calls = 0;
  int cancels = 0;
  @override
  void cancel() {
    cancels++;
  }

  bool throwTimeout = false;
  bool throwError = false;
  AttendanceLocation value = const AttendanceLocation(
    AttendanceLocationStatus.ok,
    lat: 53.28,
    lng: 69.38,
    accuracyM: 20,
  );
  Completer<AttendanceLocation>? pending;
  @override
  Future<AttendanceLocation> locate() async {
    calls++;
    if (throwTimeout) throw TimeoutException('GPS');
    if (throwError) throw StateError('GPS');
    return pending?.future ?? value;
  }
}

void main() {
  late ProviderContainer container;
  late AttendanceActionController action;
  late _Repo repo;
  late _Location location;
  setUp(() {
    repo = _Repo();
    location = _Location();
    container = ProviderContainer(
      overrides: [
        attendanceCheckinRepositoryProvider.overrideWithValue(repo),
        attendanceLocationRepositoryProvider.overrideWithValue(repo),
        attendanceLocationServiceProvider.overrideWithValue(location),
      ],
    );
    action = container.read(attendanceActionProvider.notifier);
    addTearDown(container.dispose);
  });
  Future<bool> allow() async => true;
  void accepted() => expect(
    container.read(attendanceActionProvider)['lesson']?.value?.verdict,
    CheckinVerdict.present,
  );
  void logout() {
    final coordinator = container.read(sessionCoordinatorProvider);
    coordinator.advance(coordinator.generation);
    container.read(Provider<void>((ref) => invalidateUserSessionCache(ref)));
  }

  test('QR is accepted before explanation/GPS; duplicate location requests cannot resubmit', () async {
    location.pending = Completer<AttendanceLocation>();
    expect(await action.submitQr('lesson', 'token'), isNotNull);
    accepted();
    expect(location.calls, 0);
    var explanations = 0;
    final pending = action.sendRequestedLocation(
      'lesson',
      explain: () async {
        explanations++;
        return true;
      },
    );
    await Future<void>.delayed(Duration.zero);
    accepted();
    expect(repo.locations, isEmpty);
    expect(location.calls, 1);
    await action.sendRequestedLocation('lesson', explain: allow);
    location.pending!.complete(location.value);
    await pending;
    expect(repo.checkins, 1);
    expect(repo.locations, hasLength(1));
    expect(explanations, 1);
    accepted();
  });

  test('askLocation=false never explains or requests GPS', () async {
    repo.ask = false;
    await action.submitPin('lesson', '1234');
    await action.sendRequestedLocation(
      'lesson',
      explain: () async => throw StateError('Unexpected prompt'),
    );
    expect(location.calls, 0);
    expect(repo.locations, isEmpty);
    accepted();
  });

  test(
    'declining explanation sends denied without requesting OS permission/GPS',
    () async {
      await action.submitPin('lesson', '1234');
      await action.sendRequestedLocation('lesson', explain: () async => false);
      expect(location.calls, 0);
      expect(repo.locations.single.status, AttendanceLocationStatus.denied);
      accepted();
    },
  );

  for (final status in [
    AttendanceLocationStatus.denied,
    AttendanceLocationStatus.timeout,
    AttendanceLocationStatus.unavailable,
    AttendanceLocationStatus.unsupported,
  ]) {
    test(
      '$status is sent without fake coordinates and preserves accepted check-in',
      () async {
        location.value = AttendanceLocation(status);
        await action.submitQr('lesson', 'token');
        await action.sendRequestedLocation('lesson', explain: allow);
        expect(repo.locations.single.status, status);
        expect(repo.locations.single.lat, isNull);
        accepted();
      },
    );
  }

  test('GPS exceptions map to statuses; location HTTP failure never cancels check-in', () async {
    location.throwTimeout = true;
    repo.failSend = true;
    await action.submitQr('lesson', 'token');
    await action.sendRequestedLocation('lesson', explain: allow);
    expect(repo.locations.single.status, AttendanceLocationStatus.timeout);
    expect(
      container.read(attendanceLocationProgressProvider)['lesson'],
      AttendanceLocationProgress.notSaved,
    );
    accepted();
    location.throwTimeout = false;
    location.throwError = true;
    await action.submitQr('another', 'token');
    await action.sendRequestedLocation('another', explain: allow);
    expect(repo.locations.last.status, AttendanceLocationStatus.unavailable);
    expect(repo.checkins, 2);
  });

  test('parallel PIN/QR submissions are single-flight per lesson', () async {
    repo.pending = Completer<CheckinResult>();
    final first = action.submitPin('lesson', '1234');
    expect(await action.submitQr('lesson', 'token'), isNull);
    expect(repo.checkins, 1);
    repo.pending!.complete(
      const CheckinResult(
        status: 0,
        verdict: CheckinVerdict.present,
        previousStatus: null,
      ),
    );
    await first;
  });

  test(
    'application validates attendance PIN before calling repository',
    () async {
      for (final code in ['123', '12345', '12a4']) {
        expect(await action.submitPin('lesson', code), isNull);
        final error = container.read(attendanceActionProvider)['lesson']?.error;
        expect(
          error,
          isA<AttendanceFailure>().having(
            (e) => e.code,
            'code',
            AttendanceFailureCode.digits,
          ),
        );
      }
      expect(repo.checkins, 0);
      expect(await action.submitPin('lesson', '0123'), isNotNull);
      expect(repo.checkins, 1);
    },
  );

  test(
    'server locked failure never requests location or becomes a success',
    () async {
      repo.failCheckin = true;
      expect(await action.submitPin('lesson', '1234'), isNull);
      await action.sendRequestedLocation('lesson', explain: allow);
      expect(location.calls, 0);
      expect(repo.locations, isEmpty);
      expect(
        container.read(attendanceActionProvider)['lesson']?.hasError,
        true,
      );
    },
  );

  test('logout during check-in discards response instead of exposing previous account result', () async {
    repo.pending = Completer<CheckinResult>();
    final pending = action.submitQr('lesson', 'token');
    logout();
    repo.pending!.complete(
      const CheckinResult(
        status: 0,
        verdict: CheckinVerdict.present,
        previousStatus: null,
        askLocation: true,
      ),
    );
    expect(await pending, isNull);
    expect(container.read(attendanceActionProvider), isEmpty);
  });

  test(
    'logout during GPS prevents location send and stale progress updates',
    () async {
      location.pending = Completer<AttendanceLocation>();
      await action.submitQr('lesson', 'token');
      final pending = action.sendRequestedLocation('lesson', explain: allow);
      await Future<void>.delayed(Duration.zero);
      logout();
      expect(location.cancels, greaterThan(0));
      location.pending!.complete(location.value);
      await pending;
      expect(repo.locations, isEmpty);
      expect(container.read(attendanceLocationProgressProvider), isEmpty);
    },
  );

  test('generation change before location start cannot reuse pending previous account evidence', () async {
    await action.submitQr('lesson', 'token');
    final coordinator = container.read(sessionCoordinatorProvider);
    coordinator.advance(coordinator.generation);
    await action.sendRequestedLocation(
      'lesson',
      explain: () async => throw StateError('stale prompt'),
    );
    expect(location.calls, 0);
    expect(repo.locations, isEmpty);
  });

  test(
    'backgrounding while explanation is open prevents GPS and sending',
    () async {
      await action.submitQr('lesson', 'token');
      await action.sendRequestedLocation(
        'lesson',
        explain: () async {
          location.isForeground = false;
          return true;
        },
      );
      expect(location.calls, 0);
      expect(repo.locations, isEmpty);
      accepted();
    },
  );
}
