import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Хранилище только сериализованных session cookie между запусками приложения.
abstract interface class SessionCookieStore {
  Future<List<Cookie>> read();
  Future<void> write(List<Cookie> cookies);
  Future<void> clear();
}

/// Сохраняет session cookie в платформенном secure storage.
///
/// Повреждённые и истёкшие записи не восстанавливаются.
class SecureSessionCookieStore implements SessionCookieStore {
  SecureSessionCookieStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const _key = 'uts.secure.session.cookies.v1';
  final FlutterSecureStorage _storage;

  @override
  Future<List<Cookie>> read() async {
    final value = await _storage.read(key: _key);
    if (value == null) return const [];
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) return const [];
      final now = DateTime.now().toUtc();
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(_cookieFromJson)
          .where(
            (cookie) =>
                cookie.expires == null || cookie.expires!.toUtc().isAfter(now),
          )
          .toList(growable: false);
    } catch (_) {
      await clear();
      return const [];
    }
  }

  @override
  Future<void> write(List<Cookie> cookies) async {
    await _storage.write(
      key: _key,
      value: jsonEncode(cookies.map(_cookieToJson).toList(growable: false)),
    );
  }

  @override
  Future<void> clear() => _storage.delete(key: _key);

  Map<String, Object?> _cookieToJson(Cookie cookie) => {
    'name': cookie.name,
    'value': cookie.value,
    'domain': cookie.domain,
    'path': cookie.path,
    'expires':
        (cookie.expires ??
                (cookie.maxAge == null
                    ? null
                    : DateTime.now().add(Duration(seconds: cookie.maxAge!))))
            ?.toUtc()
            .toIso8601String(),
    'secure': cookie.secure,
    'httpOnly': cookie.httpOnly,
  };

  Cookie _cookieFromJson(Map<String, dynamic> json) {
    final cookie = Cookie(json['name'] as String, json['value'] as String)
      ..domain = json['domain'] as String?
      ..path = json['path'] as String?
      ..secure = json['secure'] == true
      ..httpOnly = json['httpOnly'] == true;
    if (json['expires'] case final String expires) {
      cookie.expires = DateTime.tryParse(expires);
    }
    return cookie;
  }
}

/// In-memory реализация для unit-тестов без доступа к secure storage.
class MemorySessionCookieStore implements SessionCookieStore {
  List<Cookie> cookies = const [];

  @override
  Future<void> clear() async => cookies = const [];

  @override
  Future<List<Cookie>> read() async => List.of(cookies);

  @override
  Future<void> write(List<Cookie> cookies) async =>
      this.cookies = List.of(cookies);
}
