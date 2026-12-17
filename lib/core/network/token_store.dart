import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../config/app_config.dart';

/// One durable rotation record. Null expiry/access is allowed only for v1 migration.
class TokenRecord {
  const TokenRecord({
    required this.refreshToken,
    this.accessToken = '',
    this.accessExpiresAt,
    this.refreshExpiresAt,
    this.version = 0,
    this.pendingSince,
    this.recoveryAttempted = false,
    this.loginPending = false,
  });
  final String accessToken;
  final String refreshToken;
  final DateTime? accessExpiresAt;
  final DateTime? refreshExpiresAt;
  final int version;
  final DateTime? pendingSince;
  final bool recoveryAttempted;

  /// A password login may already have replaced this session on the server.
  final bool loginPending;

  bool get hasUsableAccess =>
      accessToken.isNotEmpty &&
      accessExpiresAt != null &&
      accessExpiresAt!.isAfter(
        DateTime.now().toUtc().add(const Duration(seconds: 30)),
      );

  TokenRecord pending(DateTime since, {bool attempted = false}) => TokenRecord(
    refreshToken: refreshToken,
    accessToken: accessToken,
    accessExpiresAt: accessExpiresAt,
    refreshExpiresAt: refreshExpiresAt,
    version: version,
    pendingSince: since,
    recoveryAttempted: attempted,
    loginPending: loginPending,
  );

  TokenRecord atVersion(int value) => TokenRecord(
    refreshToken: refreshToken,
    accessToken: accessToken,
    accessExpiresAt: accessExpiresAt,
    refreshExpiresAt: refreshExpiresAt,
    version: value,
  );

  TokenRecord withLoginPending(bool value) => TokenRecord(
    refreshToken: refreshToken,
    accessToken: accessToken,
    accessExpiresAt: accessExpiresAt,
    refreshExpiresAt: refreshExpiresAt,
    version: version,
    pendingSince: pendingSince,
    recoveryAttempted: recoveryAttempted,
    loginPending: value,
  );

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'accessExpiresAt': accessExpiresAt?.toIso8601String(),
    'refreshExpiresAt': refreshExpiresAt?.toIso8601String(),
    'version': version,
    'pendingSince': pendingSince?.toIso8601String(),
    'recoveryAttempted': recoveryAttempted,
    if (loginPending) 'loginPending': true,
  };

  factory TokenRecord.fromJson(Map<String, dynamic> json) {
    final refresh = json['refreshToken'];
    if (refresh is! String || refresh.isEmpty) {
      throw const FormatException('Invalid token record');
    }
    return TokenRecord(
      refreshToken: refresh,
      accessToken: json['accessToken'] as String? ?? '',
      accessExpiresAt: DateTime.tryParse(
        json['accessExpiresAt'] as String? ?? '',
      ),
      refreshExpiresAt: DateTime.tryParse(
        json['refreshExpiresAt'] as String? ?? '',
      ),
      version: json['version'] as int? ?? 0,
      pendingSince: DateTime.tryParse(json['pendingSince'] as String? ?? ''),
      recoveryAttempted: json['recoveryAttempted'] == true,
      loginPending: json['loginPending'] == true,
    );
  }

  /// Shared wire decoder for login and refresh; never guesses server lifetimes.
  static TokenRecord fromResponse(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (body?['success'] != true || data is! Map<String, dynamic>) {
      throw const FormatException('Invalid token envelope');
    }
    final record = TokenRecord.fromJson(data);
    if (record.accessToken.isEmpty ||
        record.accessExpiresAt == null ||
        record.refreshExpiresAt == null ||
        data['tokenType'] != 'Bearer') {
      throw const FormatException('Invalid mobile token response');
    }
    return record;
  }
}

abstract class TokenStore {
  Object get scope => this;
  Future<TokenRecord?> readRecord();
  Future<void> writeRecord(TokenRecord record);
  Future<void> beginSession(TokenRecord record) => writeRecord(record);
  Future<void> clearRefreshToken();
  Future<String?> readRefreshToken() async =>
      (await readRecord())?.refreshToken;
  Future<void> writeRefreshToken(String token) =>
      writeRecord(TokenRecord(refreshToken: token));
}

class SecureTokenStore extends TokenStore {
  SecureTokenStore({
    FlutterSecureStorage? storage,
    Future<SharedPreferences> Function()? preferences,
    this._environmentId,
  }) : _preferences = preferences ?? SharedPreferences.getInstance,
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.first_unlock_this_device,
             ),
           );
  factory SecureTokenStore.forCurrentEnvironment() {
    final environment = AppConfig.apiEnvironmentId(AppConfig.apiBaseUrl);
    if (environment == null) throw StateError('Invalid API environment');
    return SecureTokenStore(environmentId: environment);
  }

  final String? _environmentId;
  final FlutterSecureStorage _storage;
  final Future<SharedPreferences> Function() _preferences;
  static final _scope = Object();
  static const _recordKey = 'uts.mobile.tokens.v2';
  static const _legacyKey = 'uts.mobile.refresh_token.v1';
  static const _logoutKey = 'uts.mobile.local_logout.v1';
  static const _legacyCookiesKey = 'uts.secure.session.cookies.v1';
  static const _clearedRecord = '{"cleared":true}';
  static const _environmentField = 'apiEnvironment';
  static bool _logoutPending = false;
  @visibleForTesting
  static void debugResetProcessBarrier() {
    _logoutPending = false;
  }

  @override
  Object get scope => (_scope, _environmentId);

  /// Inspect old storage without resurrecting or migrating its credentials.
  Future<bool> hasStoredSessionState() async =>
      await _storage.read(key: _recordKey) != null ||
      await _storage.read(key: _legacyKey) != null ||
      await _storage.read(key: _legacyCookiesKey) != null ||
      (await _preferences()).containsKey(_logoutKey);

  /// Migration must remove old credentials even when a logout barrier alone
  /// would prevent normal restoration.
  Future<void> clearForEnvironmentChange() async {
    await clearRefreshToken();
    final record = await _storage.read(key: _recordKey);
    if (record != null && record != _clearedRecord) {
      await _storage.delete(key: _recordKey);
    }
    for (final key in [_legacyKey, _legacyCookiesKey]) {
      if (await _storage.read(key: key) != null) {
        await _storage.delete(key: key);
      }
    }
  }

  @override
  Future<TokenRecord?> readRecord() async {
    if (_logoutPending) return null;
    final preferences = await _preferences();
    await preferences.reload();
    if (preferences.getBool(_logoutKey) == true) return null;
    final raw = await _storage.read(key: _recordKey);
    if (raw != null) {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['cleared'] == true) return null;
      if (_environmentId != null && map[_environmentField] != _environmentId) {
        return null;
      }
      return TokenRecord.fromJson(map);
    }
    // An origin-scoped client must never adopt an unbound v1 token.
    if (_environmentId != null) return null;
    final legacy = await _storage.read(key: _legacyKey);
    if (legacy == null || legacy.isEmpty) return null;
    final record = TokenRecord(refreshToken: legacy);
    // Write first. Failed migration never deletes the only credential.
    await writeRecord(record);
    return record;
  }

  String _encodeRecord(TokenRecord record) => jsonEncode({
    ...record.toJson(),
    if (_environmentId != null) _environmentField: _environmentId,
  });

  @override
  Future<void> writeRecord(TokenRecord record) async {
    if (record.refreshToken.isEmpty) throw ArgumentError('Empty refresh token');
    final preferences = await _preferences();
    await preferences.reload();
    if (_logoutPending || preferences.getBool(_logoutKey) == true) {
      throw StateError('Local session has ended');
    }
    await _storage.write(key: _recordKey, value: _encodeRecord(record));
    try {
      await _storage.delete(key: _legacyKey);
    } catch (_) {
      /* v2 is durable */
    }
  }

  @override
  Future<void> beginSession(TokenRecord record) async {
    if (record.refreshToken.isEmpty) throw ArgumentError('Empty refresh token');
    await _storage.write(key: _recordKey, value: _encodeRecord(record));
    final preferences = await _preferences();
    if (!await preferences.remove(_logoutKey)) {
      throw StateError('Could not acknowledge new local session');
    }
    _logoutPending = false;
    try {
      await _storage.delete(key: _legacyKey);
    } catch (_) {
      /* v2 wins */
    }
  }

  @override
  Future<void> clearRefreshToken() async {
    _logoutPending = true;
    var durable = false;
    try {
      final preferences = await _preferences();
      durable = await preferences.setBool(_logoutKey, true);
    } catch (_) {
      /* Try the independent secure barrier below. */
    }
    try {
      await _storage.write(key: _recordKey, value: _clearedRecord);
      durable = true;
    } catch (_) {
      // Deleting both formats is a fallback when the tombstone cannot be written.
      try {
        await _storage.delete(key: _recordKey);
        await _storage.delete(key: _legacyKey);
        durable = true;
      } catch (_) {
        /* Keep the process barrier; never report durable success. */
      }
    }
    try {
      await _storage.delete(key: _legacyKey);
    } catch (_) {
      /* tombstone wins */
    }
    try {
      await _storage.delete(key: _legacyCookiesKey);
    } catch (_) {
      /* obsolete */
    }
    if (!durable) throw StateError('Local logout could not be persisted');
  }
}

class MemoryTokenStore extends TokenStore {
  TokenRecord? record;
  @override
  Future<TokenRecord?> readRecord() async => record;
  @override
  Future<void> writeRecord(TokenRecord value) async {
    if (value.refreshToken.isEmpty) throw ArgumentError('Empty refresh token');
    record = value;
  }

  @override
  Future<void> clearRefreshToken() async {
    record = null;
  }
}
