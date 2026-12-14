import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_binding.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/data/secure_app_lock_repository.dart';

import 'lock_fixture.dart';

/// Models flutter_secure_storage 9.2.4 Android checkAndMigrateToEncrypted:
/// an ESP read moves old entries; subsequent non-ESP reads cannot see them.
class _AndroidBackend {
  final legacy = <String, String>{};
  final encrypted = <String, String>{};
  int appDeletes = 0;
  int appWrites = 0;
  bool failRead = false;

  Map<String, String> open(bool useEncrypted) {
    if (!useEncrypted) return legacy;
    for (final entry in legacy.entries) {
      encrypted[entry.key] = entry.value;
    }
    legacy.clear();
    return encrypted;
  }

  String? read(bool useEncrypted, String key) {
    if (failRead) {
      throw PlatformException(
        code: 'read_failed',
        message: 'SYNTHETIC_PRIVATE_DETAILS',
      );
    }
    return open(useEncrypted)[key];
  }
}

class _AndroidStorage implements FlutterSecureStorage {
  _AndroidStorage(this.backend, AndroidOptions options)
    : useEncrypted = options.toMap()['encryptedSharedPreferences'] == 'true' {
    expect(options.toMap()['resetOnError'], 'false');
  }
  final _AndroidBackend backend;
  final bool useEncrypted;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String;
    if (invocation.memberName == #read) {
      return Future<String?>.sync(() => backend.read(useEncrypted, key));
    }
    if (invocation.memberName == #write) {
      backend.appWrites++;
      backend.open(useEncrypted)[key] =
          invocation.namedArguments[#value] as String;
      return Future<void>.value();
    }
    if (invocation.memberName == #delete) {
      backend.appDeletes++;
      backend.open(useEncrypted).remove(key);
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

class _RestoringAuth extends LockAuthRepository {
  _RestoringAuth(_AndroidBackend backend) {
    // Existing TokenStore uses encryptedSharedPreferences:true. Model its read
    // during restoreSession without touching auth/refresh implementation.
    beforeRestore = () {
      backend.read(true, 'synthetic-session-probe');
    };
  }
  late final void Function() beforeRestore;
  @override
  Future<AuthUser?> restoreSession() async {
    beforeRestore();
    return super.restoreSession();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String seed;
  setUpAll(() async {
    final storage = MemoryLockStorage();
    await SecureAppLockRepository(storage: storage)
        .savePin('legacy-student-ciphertext', '1234');
    seed = storage.value!;
  });

  ProviderContainer process(_AndroidBackend backend) => ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_RestoringAuth(backend)),
      biometricServiceProvider.overrideWithValue(FakeBiometrics()),
      appLockRepositoryProvider.overrideWithValue(
        SecureAppLockRepository(
          storage: DeviceAppLockStorage(
            storageFactory: (android, ios) => _AndroidStorage(backend, android),
          ),
        ),
      ),
    ],
  );

  for (final legacyOwner in [true, false]) {
    test(
      'cold launch migrates Android backend with ${legacyOwner ? "Enc" : "local-session"} owner without losing PIN',
      () async {
        final backend = _AndroidBackend();
        final record = jsonDecode(seed) as Map<String, dynamic>;
        if (!legacyOwner) record['account'] = 'local-session:synthetic-binding';
        record['failures'] = 3;
        final original = jsonEncode(record);
        backend.legacy[DeviceAppLockStorage.key] = original;
        final first = process(backend);
        try {
          expect(await first.read(appLockStartupProvider.future), true);
          await first.read(appLockBindingProvider.future);
          expect(
            first.read(appLockControllerProvider).stage,
            AppLockStage.locked,
          );
          expect(
            first.read(appLockControllerProvider).settings.failedAttempts,
            3,
          );
          expect(backend.encrypted[DeviceAppLockStorage.key] == original, true);
          expect(backend.appDeletes, 0);
          expect(backend.appWrites, 0);
        } finally {
          first.dispose();
        }
        final second = process(backend);
        addTearDown(second.dispose);
        expect(await second.read(appLockStartupProvider.future), true);
        await second.read(appLockBindingProvider.future);
        expect(
          second.read(appLockControllerProvider).stage,
          AppLockStage.locked,
        );
        expect(backend.encrypted[DeviceAppLockStorage.key] == original, true);
        expect(
          await second
              .read(appLockControllerProvider.notifier)
              .checkPin('1234'),
          true,
        );
      },
    );
  }

  test(
    'partial verifier fails closed without deleting or rewriting the record',
    () async {
      for (final missingFields in [
        ['salt'],
        ['salt', 'hash'],
      ]) {
        final backend = _AndroidBackend();
        final partial = jsonDecode(seed) as Map<String, dynamic>;
        for (final field in missingFields) {
          partial.remove(field);
        }
        final raw = jsonEncode(partial);
        backend.legacy[DeviceAppLockStorage.key] = raw;
        final container = process(backend);
        addTearDown(container.dispose);
        await expectLater(
          container.read(appLockStartupProvider.future),
          throwsFormatException,
        );
        expect(
          container.read(appLockControllerProvider).stage,
          AppLockStage.loading,
        );
        expect(backend.encrypted[DeviceAppLockStorage.key] == raw, true);
        expect(backend.appDeletes, 0);
        expect(backend.appWrites, 0);
      }
    },
  );

  test(
    'platform read failure retains PIN and diagnostics omit error details',
    () async {
      final backend = _AndroidBackend()..failRead = true;
      backend.legacy[DeviceAppLockStorage.key] = seed;
      final logs = <String>[];
      final previousPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
      addTearDown(() {
        debugPrint = previousPrint;
      });
      final container = process(backend);
      addTearDown(container.dispose);
      await expectLater(
        container.read(appLockStartupProvider.future),
        throwsA(isA<PlatformException>()),
      );
      expect(logs, ['[app_lock] phase=startup-read error=PlatformException']);
      expect(backend.legacy[DeviceAppLockStorage.key] == seed, true);
      expect(backend.appDeletes, 0);
      expect(backend.appWrites, 0);
      backend.failRead = false;
      container.invalidate(appLockStartupProvider);
      expect(await container.read(appLockStartupProvider.future), true);
      await container.read(appLockBindingProvider.future);
      expect(
        container.read(appLockControllerProvider).stage,
        AppLockStage.locked,
      );
    },
  );
}
