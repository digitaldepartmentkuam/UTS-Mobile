import 'package:dio/dio.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final ApiClient _client;

  @override
  Future<bool> hasSession() => _client.hasSessionCookie();

  @override
  Future<AuthUser> login(String username, String password) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        '/api/auth/login',
        data: {'username': username, 'password': password},
      );
      final body = response.data;
      final data = body?['data'];
      final user = data is Map<String, dynamic> ? data['user'] : null;
      return _parseUser(user);
    } on DioException catch (error) {
      throw _mapDioFailure(error);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        '/api/auth/me',
      );
      return _parseUser(response.data?['data']);
    } on DioException catch (error) {
      throw _mapDioFailure(error);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
  }

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {
    try {
      await _client.dio.patch<Map<String, dynamic>>(
        '/api/auth/profile',
        data: update.toJson(),
      );
    } on DioException catch (error) {
      throw _mapDioFailure(error);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.dio.post<void>('/api/auth/logout');
    } on DioException catch (error) {
      throw _mapDioFailure(error);
    } finally {
      await clearLocalSession();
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

  AuthFailure _mapDioFailure(DioException error) {
    final status = error.response?.statusCode;
    if (status != null) {
      final body = error.response?.data;
      final message = body is Map<String, dynamic>
          ? body['message'] as String?
          : null;
      return AuthFailure(
        switch (status) {
          400 => AuthFailureType.invalidRequest,
          401 => AuthFailureType.invalidCredentials,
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

    return AuthFailure(switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => AuthFailureType.timeout,
      DioExceptionType.connectionError =>
        _isTlsError(error) ? AuthFailureType.tls : AuthFailureType.connection,
      DioExceptionType.badCertificate => AuthFailureType.tls,
      _ => AuthFailureType.unknown,
    });
  }

  bool _isTlsError(DioException error) {
    final text = '${error.error}'.toLowerCase();
    return text.contains('certificate') ||
        text.contains('handshake') ||
        text.contains('tls');
  }
}
