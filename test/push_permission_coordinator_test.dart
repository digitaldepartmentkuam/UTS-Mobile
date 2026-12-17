import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/constants/app_storage_keys.dart';
import 'package:flutter_application_1/features/notifications/application/push_permission_coordinator.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';

import 'support/notifications_fakes.dart';

class _IosGateway extends FakePushGateway {
  @override
  String get platform => 'ios';
}

class _PendingGateway extends FakePushGateway {
  final result = Completer<PushPermission>();
  @override
  Future<PushPermission> requestPermission() {
    requestPermissionCalls++;
    return result.future;
  }
}

class _ThrowingGateway extends FakePushGateway {
  @override
  Future<PushPermission> requestPermission() async {
    requestPermissionCalls++;
    throw StateError('native permission failure');
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Android first-launch denied status still gets its first native prompt',
    () async {
      final gateway = FakePushGateway(permissionState: PushPermission.denied);
      expect(
        await PushPermissionCoordinator(gateway).requestOnce(),
        PushPermission.granted,
      );
      expect(gateway.requestPermissionCalls, 1);
    },
  );

  test('iOS first launch requests its native prompt', () async {
    final gateway = _IosGateway()
      ..permissionState = PushPermission.notDetermined;
    expect(
      await PushPermissionCoordinator(gateway).requestOnce(),
      PushPermission.granted,
    );
    expect(gateway.requestPermissionCalls, 1);
  });

  test('iOS denial does not trigger another native request', () async {
    final gateway = _IosGateway()..permissionState = PushPermission.denied;
    expect(
      await PushPermissionCoordinator(gateway).requestOnce(),
      PushPermission.denied,
    );
    expect(gateway.requestPermissionCalls, 0);
  });

  test('already granted permission is never prompted, including after settings revocation', () async {
    final gateway = FakePushGateway();
    await PushPermissionCoordinator(gateway).requestOnce();
    gateway.permissionState = PushPermission.denied;
    await PushPermissionCoordinator(gateway).requestOnce();
    expect(gateway.requestPermissionCalls, 0);
  });

  test(
    'denial persists across launches, auth changes and notDetermined responses',
    () async {
      final gateway = FakePushGateway(
        permissionState: PushPermission.notDetermined,
        promptResult: PushPermission.denied,
      );
      final coordinator = PushPermissionCoordinator(gateway);
      await coordinator.requestOnce();
      await coordinator.requestOnce();
      gateway.permissionState = PushPermission.notDetermined;
      await PushPermissionCoordinator(gateway).requestOnce();
      expect(gateway.requestPermissionCalls, 1);
    },
  );

  test(
    'concurrent startup and role registration share a single prompt',
    () async {
      final gateway = _PendingGateway()
        ..permissionState = PushPermission.notDetermined;
      final coordinator = PushPermissionCoordinator(gateway);
      final first = coordinator.requestOnce();
      final second = coordinator.requestOnce();
      final third = coordinator.requestFromUser();
      await Future<void>.delayed(Duration.zero);
      expect(gateway.requestPermissionCalls, 1);
      gateway.result.complete(PushPermission.denied);
      expect(
        await Future.wait([first, second, third]),
        everyElement(PushPermission.denied),
      );
    },
  );

  test('missing Firebase never prompts and does not consume the future first request', () async {
    final gateway = FakePushGateway(
      available: false,
      permissionState: PushPermission.notDetermined,
    );
    final coordinator = PushPermissionCoordinator(gateway);
    await coordinator.requestOnce();
    expect(gateway.requestPermissionCalls, 0);
    expect(
      (await SharedPreferences.getInstance()).getBool(
        AppStorageKeys.pushPermissionRequested,
      ),
      isNull,
    );
    gateway.available = true;
    await coordinator.requestOnce();
    expect(gateway.requestPermissionCalls, 1);
  });

  test(
    'native failure does not block app or trigger repeated automatic requests',
    () async {
      final gateway = _ThrowingGateway()
        ..permissionState = PushPermission.notDetermined;
      final coordinator = PushPermissionCoordinator(gateway);
      expect(await coordinator.requestOnce(), PushPermission.notDetermined);
      await coordinator.requestOnce();
      expect(gateway.requestPermissionCalls, 1);
    },
  );

  test('user can explicitly enable later after an automatic refusal', () async {
    final gateway = FakePushGateway(
      permissionState: PushPermission.notDetermined,
      promptResult: PushPermission.denied,
    );
    final coordinator = PushPermissionCoordinator(gateway);
    await coordinator.requestOnce();
    gateway.promptResult = PushPermission.granted;
    expect(await coordinator.requestFromUser(), PushPermission.granted);
    expect(gateway.requestPermissionCalls, 2);
  });

  test('explicit in-app opt-out suppresses automatic request', () async {
    SharedPreferences.setMockInitialValues({AppStorageKeys.pushEnabled: false});
    final gateway = FakePushGateway(
      permissionState: PushPermission.notDetermined,
    );
    await PushPermissionCoordinator(gateway).requestOnce();
    expect(gateway.requestPermissionCalls, 0);
  });
}
