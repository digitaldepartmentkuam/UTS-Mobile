import 'dart:async';

import 'package:flutter_application_1/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lock_fixture.dart';

void main() {
  late ProviderContainer container;
  late FakeLockRepository repository;
  late FakeBiometrics biometrics;
  late AppLockController controller;
  AppLockState getState() => container.read(appLockControllerProvider);
  setUp(() {
    repository = FakeLockRepository();
    biometrics = FakeBiometrics();
    container = ProviderContainer(
      overrides: [
        appLockRepositoryProvider.overrideWithValue(repository),
        biometricServiceProvider.overrideWithValue(biometrics),
      ],
    );
    controller = container.read(appLockControllerProvider.notifier);
    addTearDown(container.dispose);
  });
  Future<void> locked({bool bio = false}) async {
    repository.settings = AppLockSettings(
      setupHandled: true,
      pinEnabled: true,
      biometricEnabled: bio,
    );
    await controller.attach('A', 1, passwordLogin: false);
    expect(getState().stage, AppLockStage.locked);
  }

  test(
    'fresh password login offers optional setup; skip is remembered',
    () async {
      await controller.attach('A', 1, passwordLogin: true);
      expect(getState().stage, AppLockStage.setup);
      expect(await controller.skipSetup(), true);
      expect(getState().stage, AppLockStage.unlocked);
      await controller.attach('A', 2, passwordLogin: true);
      expect(getState().stage, AppLockStage.unlocked);
    },
  );
  test(
    'restoration without PIN preserves entry; setup needs exactly four digits',
    () async {
      await controller.attach('A', 1, passwordLogin: false);
      expect(getState().stage, AppLockStage.unlocked);
      for (final pin in ['1', '12345', 'abcd']) {
        expect(await controller.savePin(pin), false);
      }
      expect(await controller.savePin('0123'), true);
      expect(repository.pin, '0123');
    },
  );
  test(
    'setup stays closed through biometric opt-in and explicit completion',
    () async {
      await controller.attach('A', 1, passwordLogin: true);
      expect(await controller.biometric('reason', enable: true), false);
      await controller.savePin('1234');
      expect(getState().stage, AppLockStage.setup);
      controller.finishSetup();
      expect(getState().stage, AppLockStage.unlocked);
    },
  );
  test(
    'wrong PIN stays locked; correct PIN opens; same session never relocks',
    () async {
      await locked();
      expect(await controller.checkPin('9999'), false);
      expect(getState().issue, AppLockIssue.wrongPin);
      expect(getState().stage, AppLockStage.locked);
      expect(await controller.checkPin('1234'), true);
      await controller.attach('A', 1, passwordLogin: false);
      expect(getState().stage, AppLockStage.unlocked);
      await controller.attach('A', 2, passwordLogin: false);
      expect(getState().stage, AppLockStage.locked);
    },
  );
  test('PIN operations are single-flight', () async {
    await locked();
    repository.pendingCheck = Completer<PinCheckResult>();
    final first = controller.checkPin('1234');
    expect(await controller.checkPin('1234'), false);
    expect(repository.checks, 1);
    repository.pendingCheck!.complete(
      PinCheckResult(PinCheck.accepted, repository.settings),
    );
    expect(await first, true);
  });
  test(
    'change and disable require current PIN; changing disables old biometrics',
    () async {
      await locked(bio: true);
      await controller.checkPin('1234');
      expect(await controller.savePin('5678'), false);
      expect(await controller.checkPin('9999', authorizeChange: true), false);
      expect(await controller.savePin('5678'), false);
      expect(await controller.checkPin('1234', authorizeChange: true), true);
      expect(await controller.savePin('5678'), true);
      expect(getState().settings.biometricEnabled, false);
      expect(
        await controller.savePin('0000'),
        false,
        reason: 'One-use authorization',
      );
      expect(await controller.checkPin('1234', disable: true), false);
      expect(await controller.checkPin('5678', disable: true), true);
      expect(getState().settings.pinEnabled, false);
    },
  );
  test('biometric auto prompt runs once; explicit retry is possible', () async {
    await locked(bio: true);
    biometrics.result = BiometricResult.canceled;
    await controller.biometric('reason', automatic: true);
    await controller.biometric('reason', automatic: true);
    expect(biometrics.calls, 1);
    expect(getState().stage, AppLockStage.locked);
    biometrics.result = BiometricResult.success;
    expect(await controller.biometric('reason'), true);
    expect(getState().stage, AppLockStage.unlocked);
  });
  for (final result in [
    BiometricResult.canceled,
    BiometricResult.unavailable,
    BiometricResult.lockedOut,
    BiometricResult.error,
  ]) {
    test('biometric $result retains app PIN fallback', () async {
      await locked(bio: true);
      biometrics.result = result;
      expect(await controller.biometric('reason'), false);
      expect(getState().stage, AppLockStage.locked);
      expect(getState().issue, isNotNull);
      expect(await controller.checkPin('1234'), true);
    });
  }
  test(
    'unavailable hardware does not prevent PIN; enable authenticates first',
    () async {
      biometrics.available = false;
      await locked();
      expect(getState().biometricAvailable, false);
      await controller.checkPin('1234');
      biometrics.result = BiometricResult.unavailable;
      expect(await controller.biometric('reason', enable: true), false);
      expect(getState().settings.biometricEnabled, false);
      biometrics.result = BiometricResult.success;
      expect(await controller.biometric('reason', enable: true), true);
      expect(getState().settings.biometricEnabled, true);
      await controller.disableBiometric();
      expect(getState().settings.biometricEnabled, false);
    },
  );
  test(
    'storage failures close the gate and retry still requires PIN',
    () async {
      await locked();
      repository.fail = true;
      expect(await controller.checkPin('1234'), false);
      expect(getState().stage, AppLockStage.failure);
      await controller.retry();
      expect(getState().stage, AppLockStage.failure);
      repository.fail = false;
      await controller.retry();
      expect(getState().stage, AppLockStage.locked);
    },
  );
  test('logout fences late PIN success and removes local protection', () async {
    await locked();
    final settings = repository.settings;
    repository.pendingCheck = Completer<PinCheckResult>();
    final pending = controller.checkPin('1234');
    await controller.endSession();
    repository.pendingCheck!.complete(
      PinCheckResult(PinCheck.accepted, settings),
    );
    expect(await pending, false);
    expect(getState().stage, AppLockStage.loading);
    expect(repository.settings.pinEnabled, false);
  });
  test('late biometric success cannot unlock a different account', () async {
    await locked(bio: true);
    biometrics.pending = Completer<BiometricResult>();
    final pending = controller.biometric('reason');
    await controller.endSession();
    await controller.attach('B', 2, passwordLogin: true);
    biometrics.pending!.complete(BiometricResult.success);
    expect(await pending, false);
    expect(getState().stage, AppLockStage.setup);
    expect(getState().settings.pinEnabled, false);
  });
  test(
    'logout fences pending load and deletion failures can be retried',
    () async {
      repository.pendingLoad = Completer<AppLockSettings>();
      final load = controller.attach('A', 1, passwordLogin: false);
      await controller.endSession();
      repository.pendingLoad!.complete(const AppLockSettings(pinEnabled: true));
      await load;
      expect(getState().stage, AppLockStage.loading);
      repository.pendingLoad = null;
      await controller.attach('A', 2, passwordLogin: false);
      repository.fail = true;
      await expectLater(controller.endSession(), throwsStateError);
      repository.fail = false;
      await controller.endSession();
      expect(repository.clears, 3);
    },
  );
  test('dispose fences asynchronous checks', () async {
    await locked();
    repository.pendingCheck = Completer<PinCheckResult>();
    final future = controller.checkPin('1234');
    container.dispose();
    repository.pendingCheck!.complete(
      PinCheckResult(PinCheck.accepted, repository.settings),
    );
    expect(await future, false);
    // ProviderContainer.dispose is idempotent, including the tear-down call.
  });
}
