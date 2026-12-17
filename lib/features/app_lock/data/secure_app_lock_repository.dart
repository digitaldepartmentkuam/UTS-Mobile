import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/app_lock_repository.dart';
import '../domain/app_lock_settings.dart';

abstract interface class AppLockStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class DeviceAppLockStorage implements AppLockStorage {
  static const key = 'uts.app_lock.v1';
  DeviceAppLockStorage({
    FlutterSecureStorage Function(AndroidOptions, IOSOptions)? storageFactory,
  }) : _storage =
           (storageFactory ??
           ((android, ios) =>
               FlutterSecureStorage(aOptions: android, iOptions: ios)))(
             // Same backend as the existing TokenStore/DeviceIdentity. Mixing modes
             // makes the plugin migrate a PIN out from under subsequent legacy reads.
             const AndroidOptions(
               encryptedSharedPreferences: true,
               resetOnError: false,
             ),
             const IOSOptions(
               accessibility: KeychainAccessibility.first_unlock_this_device,
             ),
           );
  final FlutterSecureStorage _storage;
  @override
  Future<String?> read() => _storage.read(key: key);
  @override
  Future<void> write(String value) => _storage.write(key: key, value: value);
  @override
  Future<void> delete() => _storage.delete(key: key);
}

/// One versioned secure record; queue survives controller disposal and serializes
/// logout after any in-flight derivation/write. No tokens or preferences involved.
class SecureAppLockRepository implements AppLockRepository {
  SecureAppLockRepository({
    AppLockStorage? storage,
    Duration Function()? elapsed,
  })
    : _storage = storage ?? DeviceAppLockStorage(),
      _elapsed = elapsed ?? (() => _processClock.elapsed);

  static final _processClock = Stopwatch()..start();
  static const iterations = 600000;
  static const _saltBytes = 32;
  static const _hashBits = 256;
  static const _attemptsPerSeries = 5;
  static const _maximumDelaySeconds = 15 * 60;
  final AppLockStorage _storage;
  final Duration Function() _elapsed;
  ({String account, int failures, PinCooldown timer})? _cooldown;
  Future<void> _tail = Future<void>.value();

  static int _penaltySeconds(int attempts) {
    if (attempts < _attemptsPerSeries) return 0;
    final series = (attempts ~/ _attemptsPerSeries - 1).clamp(0, 5);
    return min(30 * (1 << series), _maximumDelaySeconds);
  }

  Future<T> _serial<T>(Future<T> Function() work) {
    final result = _tail.then((_) => work());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<_Record> _read(String account) async {
    if (account.trim().isEmpty) {
      throw ArgumentError('Missing account identifier');
    }
    final raw = await _storage.read();
    if (raw == null) return _Record.empty(account);
    final record = _Record.decode(raw);
    if (record.account != account) {
      throw StateError('App lock session binding mismatch');
    }
    if (record.migrated) await _storage.write(jsonEncode(record.json));
    return record;
  }

  AppLockSettings _settings(_Record record) {
    final active = _cooldown;
    if (record.cooldownSeconds == 0) {
      _cooldown = null;
    } else if (active?.account != record.account ||
        active?.failures != record.failures) {
      // A restarted process cannot prove elapsed time from the previous one.
      // Restart just the bounded cooldown and keep the durable attempt count.
      _cooldown = (
        account: record.account,
        failures: record.failures,
        timer: PinCooldown(Duration(seconds: record.cooldownSeconds), _elapsed),
      );
    }
    return record.settings(cooldown: _cooldown?.timer);
  }

  Future<AppLockSettings> _write(_Record record) async {
    await _storage.write(jsonEncode(record.json));
    return _settings(record);
  }

  Future<bool> hasStoredBinding() =>
      _serial(() async => await _storage.read() != null);

  @override
  Future<bool> hasProtection() => _serial(() async {
    final raw = await _storage.read();
    return raw != null && _Record.decode(raw).pinEnabled;
  });

  @override
  Future<String> bindSession({
    required bool passwordLogin,
    bool protectionExpected = false,
  }) => _serial(() async {
    final raw = await _storage.read();
    final record = raw == null ? null : _Record.decode(raw);
    if (!passwordLogin &&
        protectionExpected &&
        record?.pinEnabled != true) {
      throw StateError('Expected protected app lock record is unavailable');
    }
    // Ciphertext is not an account identity. Retain the existing opaque owner
    // across restoration/refresh, including v1 records previously bound to Enc.
    // A new password-authenticated session never inherits the previous PIN.
    if (!passwordLogin && record != null) return record.account;
    final random = Random.secure();
    final account =
        'local-session:${base64UrlEncode(List<int>.generate(_saltBytes, (_) => random.nextInt(256)))}';
    await _write(_Record.empty(account));
    return account;
  });

  @override
  Future<AppLockSettings> load(String account) => _serial(() async {
    final record = await _read(account);
    final settings = _settings(record);
    if (settings.cooldown?.remaining == Duration.zero) {
      record.json['cooldownSeconds'] = 0;
      return _write(record);
    }
    return settings;
  });

  @override
  Future<AppLockSettings> skipSetup(String account) => _serial(() async {
    final record = await _read(account);
    record.json['setupHandled'] = true;
    return _write(record);
  });

  @override
  Future<AppLockSettings> savePin(String account, String pin) =>
      _serial(() async {
        if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
          throw ArgumentError('Invalid PIN length');
        }
        await _read(account);
        final random = Random.secure();
        final salt = List<int>.generate(_saltBytes, (_) => random.nextInt(256));
        final hash = await _derive(pin, salt);
        return _write(
          _Record({
            'version': 2,
            'account': account,
            'setupHandled': true,
            'salt': base64Encode(salt),
            'hash': base64Encode(hash),
            'iterations': iterations,
            'biometric': false,
            'failures': 0,
            'cooldownSeconds': 0,
          }),
        );
      });

  Future<List<int>> _derive(String pin, List<int> salt) async {
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: _hashBits,
    ).deriveKeyFromPassword(password: pin, nonce: salt);
    try {
      return List<int>.from(await key.extractBytes());
    } finally {
      key.destroy();
    }
  }

  @override
  Future<PinCheckResult> verify(String account, String pin) => _serial(
    () async {
      final record = await _read(account);
      final settings = _settings(record);
      if (!settings.pinEnabled) throw StateError('PIN is not configured');
      if ((settings.cooldown?.remaining ?? Duration.zero) > Duration.zero) {
        return PinCheckResult(PinCheck.blocked, settings);
      }
      if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
        return PinCheckResult(PinCheck.rejected, settings);
      }
      // Reserve an attempt durably before doing work: killing the process must
      // never give a free attempt. Failed writes cannot grant access.
      final attempts = settings.failedAttempts + 1;
      record.json['failures'] = attempts;
      record.json['cooldownSeconds'] = attempts % _attemptsPerSeries == 0
          ? _penaltySeconds(attempts)
          : 0;
      final reserved = await _write(record);
      final actual = await _derive(
        pin,
        base64Decode(record.json['salt'] as String),
      );
      final expected = base64Decode(record.json['hash'] as String);
      final accepted = constantTimeBytesEquality.equals(actual, expected);
      actual.fillRange(0, actual.length, 0);
      expected.fillRange(0, expected.length, 0);
      if (accepted) {
        record.json['failures'] = 0;
        record.json['cooldownSeconds'] = 0;
        return PinCheckResult(PinCheck.accepted, await _write(record));
      }
      return PinCheckResult(PinCheck.rejected, reserved);
    },
  );

  @override
  Future<AppLockSettings> setBiometric(String account, bool enabled) =>
      _serial(() async {
        final record = await _read(account);
        if (!record.pinEnabled) throw StateError('PIN is required');
        record.json['biometric'] = enabled;
        if (enabled) {
          record.json['failures'] = 0;
          record.json['cooldownSeconds'] = 0;
        }
        return _write(record);
      });

  @override
  Future<AppLockSettings> disable(String account) => _serial(() async {
    await _read(account);
    return _write(_Record.empty(account)..json['setupHandled'] = true);
  });

  @override
  Future<void> clear(String account) => _serial(() async {
    if (account == '*') {
      await _storage.delete();
      _cooldown = null;
      return;
    }
    final raw = await _storage.read();
    // A malformed record also needs to be removable after server logout.
    if (raw == null) return;
    if (account != '*') {
      try {
        if (_Record.decode(raw).account != account) return;
      } catch (_) {
        // Invalid records must not trap a user after safe server logout.
      }
    }
    await _storage.delete();
    _cooldown = null;
  });
}

class _Record {
  _Record(this.json, {this.migrated = false});
  factory _Record.empty(String account) => _Record({
    'version': 2,
    'account': account,
    'setupHandled': false,
    'salt': null,
    'hash': null,
    'iterations': SecureAppLockRepository.iterations,
    'biometric': false,
    'failures': 0,
    'cooldownSeconds': 0,
  });
  factory _Record.decode(String raw) {
    final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    final salt = json['salt'];
    final hash = json['hash'];
    final version = json['version'];
    if (!json.keys.toSet().containsAll(const {
          'version',
          'account',
          'setupHandled',
          'salt',
          'hash',
          'iterations',
          'biometric',
          'failures',
        }) ||
        (version != 1 && version != 2) ||
        json['account'] is! String ||
        (json['account'] as String).trim().isEmpty ||
        json['setupHandled'] is! bool ||
        json['biometric'] is! bool ||
        json['failures'] is! int ||
        (json['failures'] as int) < 0 ||
        json['iterations'] != SecureAppLockRepository.iterations ||
        (salt == null) != (hash == null) ||
        (hash == null && json['biometric'] == true) ||
        (hash == null && json['failures'] != 0) ||
        (hash != null &&
            (base64Decode(hash as String).length != 32 ||
                base64Decode(salt as String).length != 32))) {
      throw const FormatException('Invalid app lock record');
    }
    final penalty = SecureAppLockRepository._penaltySeconds(
      json['failures'] as int,
    );
    if (version == 1) {
      final deadline = json['blockedUntil'];
      if (!json.containsKey('blockedUntil') ||
          (deadline != null &&
              (deadline is! String ||
                  DateTime.tryParse(deadline) == null ||
                  penalty == 0))) {
        throw const FormatException('Invalid legacy PIN cooldown');
      }
      // A wall-clock date can say a cooldown existed, never that it expired.
      json.remove('blockedUntil');
      json['version'] = 2;
      json['cooldownSeconds'] = deadline == null ? 0 : penalty;
      return _Record(json, migrated: true);
    }
    final seconds = json['cooldownSeconds'];
    if (seconds is! int || (seconds != 0 && seconds != penalty)) {
      throw const FormatException('Invalid PIN cooldown');
    }
    return _Record(json);
  }
  final bool migrated;
  final Map<String, dynamic> json;
  String get account => json['account'] as String;
  bool get pinEnabled => json['hash'] != null;
  int get failures => json['failures'] as int;
  int get cooldownSeconds => json['cooldownSeconds'] as int;
  AppLockSettings settings({PinCooldown? cooldown}) => AppLockSettings(
    setupHandled: json['setupHandled'] as bool,
    pinEnabled: pinEnabled,
    biometricEnabled: json['biometric'] as bool,
    failedAttempts: failures,
    cooldown: cooldown,
  );
}
