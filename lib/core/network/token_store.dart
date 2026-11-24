import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Хранилище Refresh Token мобильной авторизации.
///
/// Access Token хранится в памяти ApiClient.
/// Refresh Token сохраняется между запусками приложения.
abstract interface class TokenStore {
  Future<String?> readRefreshToken();

  Future<void> writeRefreshToken(String token);

  Future<void> clearRefreshToken();
}

/// Реализация через Android Keystore / iOS Keychain.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const String _refreshTokenKey = 'uts.mobile.refresh_token.v1';
  static const String _legacyCookieKey = 'uts.secure.session.cookies.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readRefreshToken() async {
    await _storage.delete(key: _legacyCookieKey);
    final token = await _storage.read(key: _refreshTokenKey);

    if (token == null || token.isEmpty) {
      return null;
    }

    return token;
  }

  @override
  Future<void> writeRefreshToken(String token) async {
    if (token.isEmpty) {
      throw ArgumentError('Refresh Token cannot be empty.');
    }

    await _storage.write(key: _refreshTokenKey, value: token);
  }

  @override
  Future<void> clearRefreshToken() async {
    await _storage.delete(key: _refreshTokenKey);
  }
}

/// Хранилище в памяти для локальной разработки.
class MemoryTokenStore implements TokenStore {
  String? _refreshToken;

  @override
  Future<String?> readRefreshToken() async {
    return _refreshToken;
  }

  @override
  Future<void> writeRefreshToken(String token) async {
    if (token.isEmpty) {
      throw ArgumentError('Refresh Token cannot be empty.');
    }

    _refreshToken = token;
  }

  @override
  Future<void> clearRefreshToken() async {
    _refreshToken = null;
  }
}
