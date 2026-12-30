import 'dart:convert';

import 'package:flutter_application_1/features/app_lock/data/secure_app_lock_repository.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lock_fixture.dart';

void main() {
  late String seed;
  late MemoryLockStorage storage;
  late Duration elapsed;
  late SecureAppLockRepository repository;
  setUpAll(() async {
    final store = MemoryLockStorage();
    await SecureAppLockRepository(storage: store).savePin('A', '1234');
    seed = store.value!;
  });
  setUp(() {
    storage = MemoryLockStorage(seed);
    elapsed = Duration.zero;
    repository = SecureAppLockRepository(
      storage: storage,
      elapsed: () => elapsed,
    );
  });

  test('versioned salted PBKDF2 record, independent random salts and account binding', () async {
    final before = jsonDecode(seed) as Map;
    expect(before.containsKey('pin'), false);
    expect(before['iterations'], 600000);
    expect(base64Decode(before['salt'] as String), hasLength(32));
    expect(base64Decode(before['hash'] as String), hasLength(32));
    await repository.savePin('A', '1234');
    final after = jsonDecode(storage.value!) as Map;
    expect(after['salt'], isNot(before['salt']));
    expect(after['hash'], isNot(before['hash']));
    await expectLater(repository.load('B'), throwsStateError);
    expect((await repository.verify('A', '1234')).result, PinCheck.accepted);
  });

  test(
    'five failures persist across restart, delay doubles and success resets',
    () async {
      for (var i = 0; i < 5; i++) {
        expect(
          (await repository.verify('A', '9999')).result,
          PinCheck.rejected,
        );
      }
      elapsed += const Duration(seconds: 20);
      expect(
        (await repository.load('A')).cooldown?.remaining,
        const Duration(seconds: 10),
      );
      // Resetting the monotonic epoch models both process restart and reboot.
      elapsed = Duration.zero;
      repository = SecureAppLockRepository(
        storage: storage,
        elapsed: () => elapsed,
      );
      expect(
        (await repository.load('A')).cooldown?.remaining,
        const Duration(seconds: 30),
      );
      expect((await repository.verify('A', '1234')).result, PinCheck.blocked);
      elapsed += const Duration(seconds: 30);
      expect((await repository.load('A')).cooldown, isNull);
      for (var i = 0; i < 5; i++) {
        await repository.verify('A', '9999');
      }
      expect(
        (await repository.load('A')).cooldown?.remaining,
        const Duration(seconds: 60),
      );
      elapsed += const Duration(seconds: 60);
      final accepted = await repository.verify('A', '1234');
      expect(accepted.result, PinCheck.accepted);
      expect(accepted.settings.failedAttempts, 0);
      expect(accepted.settings.cooldown, isNull);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('maximum delay is fifteen minutes', () async {
    final record = jsonDecode(seed) as Map<String, dynamic>;
    record['failures'] = 34;
    storage.value = jsonEncode(record);
    final result = await repository.verify('A', '9999');
    expect(result.settings.cooldown?.remaining, const Duration(minutes: 15));
  });

  for (final deadline in ['2000-01-01T00:00:00Z', '2099-01-01T00:00:00Z']) {
    test(
      'migrates legacy deadline $deadline without trusting the wall clock',
      () async {
        final record = jsonDecode(seed) as Map<String, dynamic>
          ..['version'] = 1
          ..['blockedUntil'] = deadline
          ..['failures'] = 10
          ..remove('cooldownSeconds');
        storage.value = jsonEncode(record);
        final settings = await repository.load('A');
        expect(settings.failedAttempts, 10);
        expect(settings.cooldown?.remaining, const Duration(seconds: 60));
        final saved = jsonDecode(storage.value!) as Map;
        expect(saved['version'], 2);
        expect(saved['cooldownSeconds'], 60);
        expect(saved.containsKey('blockedUntil'), isFalse);
        expect(saved['salt'], record['salt']);
        expect(saved['hash'], record['hash']);
        elapsed += const Duration(seconds: 59);
        expect((await repository.verify('A', '1234')).result, PinCheck.blocked);
        expect(
          (await repository.load('A')).cooldown?.remaining,
          const Duration(seconds: 1),
        );
        elapsed += const Duration(seconds: 1);
        expect((await repository.load('A')).cooldown, isNull);
        expect((await repository.load('A')).failedAttempts, 10);
      },
    );
  }

  test('read and write failures cannot grant access; attempt reserved before derivation', () async {
    storage.failRead = true;
    await expectLater(repository.verify('A', '1234'), throwsStateError);
    storage.failRead = false;
    storage.failWrite = true;
    await expectLater(repository.verify('A', '1234'), throwsStateError);
    storage.failWrite = false;
    // Successful verification needs a second write; failure leaves the reserved attempt.
    storage.failAtWrite = storage.writes + 2;
    await expectLater(repository.verify('A', '1234'), throwsStateError);
    expect((await repository.load('A')).failedAttempts, 1);
  });

  test('corrupt records fail closed, but safe logout can clear them', () async {
    final invalidType = Map<String, dynamic>.from(jsonDecode(seed) as Map)
      ..['hash'] = 42;
    for (final raw in [
      'bad json',
      '{}',
      seed.replaceFirst('600000', '1'),
      jsonEncode(invalidType),
      jsonEncode((jsonDecode(seed) as Map)..['cooldownSeconds'] = 9000),
    ]) {
      storage.value = raw;
      await expectLater(repository.hasProtection(), throwsA(anything));
      await expectLater(repository.load('A'), throwsA(anything));
      await repository.clear('A');
      expect(storage.value, isNull);
    }
    await repository.clear('A');
    expect(storage.value, isNull);
    expect(await repository.hasProtection(), false);
  });

  test(
    'skip survives restart; biometrics require PIN; disabling removes both',
    () async {
      storage.value = null;
      await expectLater(repository.setBiometric('A', true), throwsStateError);
      await repository.skipSetup('A');
      expect(
        (await SecureAppLockRepository(storage: storage).load('A'))
            .setupHandled,
        true,
      );
      storage.value = seed;
      await repository.setBiometric('A', true);
      expect((await repository.load('A')).biometricEnabled, true);
      await repository.disable('A');
      expect((await repository.load('A')).pinEnabled, false);
      expect((await repository.load('A')).biometricEnabled, false);
    },
  );

  test('logout deletion is queued after a concurrent verification', () async {
    final pending = repository.verify('A', '1234');
    final cleared = repository.clear('A');
    await pending;
    await cleared;
    expect(storage.value, isNull);
    storage.value = seed;
    await repository.clear('B');
    expect(
      storage.value,
      seed,
      reason: 'An old account cleanup cannot delete another account',
    );
  });

  test('restored local session keeps legacy binding; new password login gets no previous PIN', () async {
    expect(await repository.bindSession(passwordLogin: false), 'A');
    expect(storage.value, seed);
    final next = await repository.bindSession(passwordLogin: true);
    expect(next, startsWith('local-session:'));
    expect(next, isNot('A'));
    expect((await repository.load(next)).pinEnabled, false);
    expect(await repository.bindSession(passwordLogin: false), next);
    await expectLater(repository.verify('A', '1234'), throwsStateError);
  });

  test('binding read error and owner mismatch never disable or overwrite protection', () async {
    storage.failRead = true;
    await expectLater(
      repository.bindSession(passwordLogin: false),
      throwsStateError,
    );
    await expectLater(
      repository.bindSession(passwordLogin: true),
      throwsStateError,
    );
    expect(storage.value, seed);
    storage.failRead = false;
    for (final operation in [
      () => repository.load('unknown'),
      () => repository.skipSetup('unknown'),
      () => repository.savePin('unknown', '5678'),
      () => repository.disable('unknown'),
    ]) {
      await expectLater(operation(), throwsStateError);
      expect(storage.value, seed);
    }
    expect(await repository.hasProtection(), true);
  });
}
