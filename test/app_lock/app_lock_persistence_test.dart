import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_binding.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/data/secure_app_lock_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';

import 'lock_fixture.dart';

void main() {
  test(
    'saved PIN survives new controller and changed encrypted student ID',
    () async {
      final storage = MemoryLockStorage();
      ProviderContainer process(String encryptedId) => ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(LockAuthRepository()),
          appLockRepositoryProvider.overrideWithValue(
            SecureAppLockRepository(storage: storage),
          ),
          biometricServiceProvider.overrideWithValue(FakeBiometrics()),
          scheduleRepositoryProvider.overrideWithValue(
            LockScheduleRepository()..id = encryptedId,
          ),
        ],
      );

      final first = process('ciphertext-before-refresh');
      try {
        await first.read(authStateProvider.notifier).checkSession();
        await first.read(appLockBindingProvider.future);
        expect(
          await first.read(appLockControllerProvider.notifier).savePin('1234'),
          true,
        );
        expect(first.read(appLockControllerProvider).settings.pinEnabled, true);
      } finally {
        first.dispose();
      }
      final savedRecord = storage.value;
      expect(savedRecord, isNotNull);

      final second = process('ciphertext-after-refresh');
      addTearDown(second.dispose);
      expect(await second.read(appLockStartupProvider.future), true);
      await second.read(appLockBindingProvider.future);
      expect(
        storage.value,
        savedRecord,
        reason: 'Restore must not rewrite the PIN record',
      );
      expect(second.read(appLockControllerProvider).stage, AppLockStage.locked);
      expect(second.read(appLockControllerProvider).settings.pinEnabled, true);
      expect(
        await second.read(appLockControllerProvider.notifier).checkPin('1234'),
        true,
      );
    },
  );

  test('storage read failure on restart stays closed and retry restores unchanged PIN', () async {
    final storage = MemoryLockStorage();
    ProviderContainer process() => ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(LockAuthRepository()),
        appLockRepositoryProvider.overrideWithValue(
          SecureAppLockRepository(storage: storage),
        ),
        biometricServiceProvider.overrideWithValue(FakeBiometrics()),
      ],
    );
    final first = process();
    try {
      await first.read(authStateProvider.notifier).checkSession();
      await first.read(appLockBindingProvider.future);
      final controller = first.read(appLockControllerProvider.notifier);
      await controller.savePin('1234');
      first.read(Provider<void>((ref) => invalidateUserSessionCache(ref)));
      expect(
        identical(first.read(appLockControllerProvider.notifier), controller),
        true,
      );
      expect(first.read(appLockControllerProvider).settings.pinEnabled, true);
    } finally {
      first.dispose();
    }
    final savedRecord = storage.value;
    storage.failRead = true;
    final second = process();
    addTearDown(second.dispose);
    await expectLater(
      second.read(appLockStartupProvider.future),
      throwsStateError,
    );
    expect(second.read(appLockControllerProvider).stage, AppLockStage.loading);
    expect(
      await second.read(appLockControllerProvider.notifier).checkPin('1234'),
      false,
    );
    expect(storage.value, savedRecord);
    storage.failRead = false;
    second.invalidate(appLockStartupProvider);
    expect(await second.read(appLockStartupProvider.future), true);
    await second.read(appLockBindingProvider.future);
    expect(second.read(appLockControllerProvider).stage, AppLockStage.locked);
    expect(storage.value, savedRecord);
    // A successful startup read followed by a transient null must not create
    // an empty record or treat known protection as disabled.
    storage.nullRead = true;
    second.invalidate(appLockBindingProvider);
    await expectLater(
      second.read(appLockBindingProvider.future),
      throwsStateError,
    );
    expect(second.read(appLockControllerProvider).stage, AppLockStage.locked);
    expect(storage.value, savedRecord);
    storage.nullRead = false;
    second.invalidate(appLockBindingProvider);
    await second.read(appLockBindingProvider.future);
    expect(second.read(appLockControllerProvider).settings.pinEnabled, true);
  });
}
