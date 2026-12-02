import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(
    this._client,
    this._deviceIdentity,
    this._deviceInfo, [
    ApiHandler? handler,
  ]) : _handler = handler ?? ApiHandler(_client.dio);

  final ApiClient _client;
  final DeviceIdentityService _deviceIdentity;
  final MobileDeviceInfoService _deviceInfo;
  final ApiHandler _handler;

  @override
  Future<AuthUser?> restoreSession() async {
    if (!await _client.hasRefreshToken()) return null;
    if (!await _client.refreshAccessToken()) {
      // Definitive rejection is propagated by SessionCoordinator; transient
      // failures keep the refresh token and surface as a recoverable failure.
      throw const AuthFailure(AuthFailureType.connection);
    }
    return getCurrentUser();
  }

  @override
  Future<AuthUser> login(String username, String password) async {
    try {
      final device = await _deviceInfo.read();
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/auth/mobile/login',
        method: 'POST',
        data: {
          'username': username,
          'password': password,
          'deviceKey': await _deviceIdentity.getOrCreateDeviceKey(),
          'clientType': device.clientType,
          'deviceModel': device.deviceModel,
          'osVersion': device.osVersion,
          'appVersion': device.appVersion,
        },
        options: sessionOptions(SessionRequestPolicy.login),
      );
      final tokens = _parseTokens(response.data);
      await _client.acceptTokens(
        accessToken: tokens.$1,
        refreshToken: tokens.$2,
      );
      // The repository owns the single post-login profile request.
      try {
        return await getCurrentUser();
      } on AuthFailure catch (failure) {
        throw AuthLoginProfileSyncFailure(failure);
      }
    } on ApiTransportException catch (error) {
      throw _mapLoginFailure(error);
    } on AuthFailure {
      rethrow;
    } on AuthLoginProfileSyncFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
  }

  (String, String) _parseTokens(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (body?['success'] != true || data is! Map<String, dynamic>) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
    final access = data['accessToken'];
    final refresh = data['refreshToken'];
    if (access is! String ||
        refresh is! String ||
        access.isEmpty ||
        refresh.isEmpty) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
    return (access, refresh);
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/auth/me',
        method: 'GET',
        options: protectedSessionOptions,
      );
      return _parseUser(response.data?['data']);
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    }
  }

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {
    try {
      await _handler.request<Map<String, dynamic>>(
        '/api/auth/profile',
        method: 'PATCH',
        data: update.toJson(),
        options: protectedSessionOptions,
      );
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _handler.request<void>(
        '/api/auth/mobile/logout',
        method: 'POST',
        options: sessionOptions(SessionRequestPolicy.logout),
      );
    } on ApiTransportException catch (error) {
      final failure = _mapAuthenticatedFailure(error);
      if (failure.type != AuthFailureType.sessionExpired) throw failure;
    } finally {
      await clearLocalSession();
    }
  }

  @override
  Future<List<MobileSession>> getMobileSessions() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/auth/mobile/sessions',
        method: 'GET',
        options: protectedSessionOptions,
      );
      final data = response.data?['data'];
      final items = data is List
          ? data
          : data is Map<String, dynamic>
          ? data['items']
          : null;
      if (items is! List) {
        throw const AuthFailure(AuthFailureType.invalidResponse);
      }
      return items
          .whereType<Map>()
          .map(
            (item) => MobileSession.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false);
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    }
  }

  @override
  Future<void> revokeMobileSession(String sessionIdEnc) => _protectedAction(
    '/api/auth/mobile/sessions/${Uri.encodeComponent(sessionIdEnc)}',
    method: 'DELETE',
  );

  @override
  Future<void> logoutAll(String currentPassword) => _protectedAction(
    '/api/auth/mobile/logout-all',
    method: 'POST',
    data: {'currentPassword': currentPassword},
  );

  @override
  Future<void> logoutOthers(String currentPassword) => _protectedAction(
    '/api/auth/mobile/logout-others',
    method: 'POST',
    data: {'currentPassword': currentPassword},
  );

  Future<void> _protectedAction(
    String path, {
    required String method,
    Object? data,
  }) async {
    try {
      await _handler.request<void>(
        path,
        method: method,
        data: data,
        options: protectedSessionOptions,
      );
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    }
  }

  @override
  Future<void> clearLocalSession() => _client.clearSession();

  AuthUser _parseUser(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
    final user = AuthUser.fromJson(value);
    if (user.userType.isEmpty) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
    return user;
  }

  AuthFailure _mapLoginFailure(ApiTransportException error) =>
      _mapFailure(error, unauthorizedType: AuthFailureType.invalidCredentials);
  AuthFailure _mapAuthenticatedFailure(ApiTransportException error) =>
      _mapFailure(error, unauthorizedType: AuthFailureType.sessionExpired);

  AuthFailure _mapFailure(
    ApiTransportException error, {
    required AuthFailureType unauthorizedType,
  }) {
    final status = error.statusCode;
    if (status != null) {
      final body = error.responseData;
      return AuthFailure(
        switch (status) {
          400 => AuthFailureType.invalidRequest,
          401 => unauthorizedType,
          403 => AuthFailureType.forbidden,
          404 => AuthFailureType.routeUnavailable,
          429 => AuthFailureType.rateLimited,
          >= 500 => AuthFailureType.server,
          _ => AuthFailureType.unknown,
        },
        message: body is Map<String, dynamic>
            ? body['message'] as String?
            : null,
        statusCode: status,
      );
    }
    return AuthFailure(switch (error.kind) {
      ApiTransportFailureKind.timeout => AuthFailureType.timeout,
      ApiTransportFailureKind.connection => AuthFailureType.connection,
      ApiTransportFailureKind.tls => AuthFailureType.tls,
      ApiTransportFailureKind.invalidResponse =>
        AuthFailureType.invalidResponse,
      _ => AuthFailureType.unknown,
    });
  }
}
