import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client, [ApiHandler? handler])
    : _handler = handler ?? ApiHandler(_client.dio);

  final ApiClient _client;
  final ApiHandler _handler;

  @override
  Future<bool> hasSession() => _client.hasSessionCookie();

  @override
  Future<AuthUser> login(String username, String password) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/auth/login',
        method: 'POST',
        data: {'username': username, 'password': password},
        options: sessionOptions(SessionRequestPolicy.login),
      );
      final body = response.data;
      final data = body?['data'];
      final user = data is Map<String, dynamic> ? data['user'] : null;
      return _parseUser(user);
    } on ApiTransportException catch (error) {
      throw _mapLoginFailure(error);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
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
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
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
        '/api/auth/logout',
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
  Future<void> clearLocalSession() async {
    await _client.clearSession();
  }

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

  AuthFailure _mapLoginFailure(ApiTransportException error) => _mapFailure(
    error,
    unauthorizedType: AuthFailureType.invalidCredentials,
  );

  AuthFailure _mapAuthenticatedFailure(ApiTransportException error) =>
      _mapFailure(
        error,
        unauthorizedType: AuthFailureType.sessionExpired,
      );

  AuthFailure _mapFailure(
    ApiTransportException error, {
    required AuthFailureType unauthorizedType,
  }) {
    final status = error.statusCode;
    if (status != null) {
      final body = error.responseData;
      final message = body is Map<String, dynamic>
          ? body['message'] as String?
          : null;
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
        message: message,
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
