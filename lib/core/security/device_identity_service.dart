import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class DeviceIdentityService {
  Future<String> getOrCreateDeviceKey();
}

class SecureDeviceIdentityService implements DeviceIdentityService {
  SecureDeviceIdentityService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const String _deviceKeyStorageKey = 'uts.mobile.device_key.v1';

  final FlutterSecureStorage _storage;

  Future<String>? _pendingKey;

  @override
  Future<String> getOrCreateDeviceKey() {
    return _pendingKey ??= _loadOrCreate().whenComplete(() {
      _pendingKey = null;
    });
  }

  Future<String> _loadOrCreate() async {
    final existing = await _storage.read(key: _deviceKeyStorageKey);

    if (_isValidKey(existing)) {
      return existing!;
    }

    final random = Random.secure();

    final bytes = List<int>.generate(32, (_) => random.nextInt(256));

    final deviceKey = base64UrlEncode(bytes).replaceAll('=', '');

    await _storage.write(key: _deviceKeyStorageKey, value: deviceKey);

    return deviceKey;
  }

  bool _isValidKey(String? value) {
    if (value == null || value.length != 43) {
      return false;
    }

    return RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(value);
  }
}

/// Реализация в памяти для локальной разработки.
class MemoryDeviceIdentityService implements DeviceIdentityService {
  String? _deviceKey;

  @override
  Future<String> getOrCreateDeviceKey() async {
    if (_deviceKey != null) {
      return _deviceKey!;
    }

    final random = Random.secure();

    final bytes = List<int>.generate(32, (_) => random.nextInt(256));

    _deviceKey = base64UrlEncode(bytes).replaceAll('=', '');

    return _deviceKey!;
  }
}
