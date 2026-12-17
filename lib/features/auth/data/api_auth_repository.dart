import 'auth_dto.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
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
    final result = await _client.restoreAccessToken();
    if (result.status == RefreshStatus.noSession) return null;
    if (!result.isSuccess) {
      throw _refreshFailure(result);
    }
    return getCurrentUser();
  }

  @override
  Future<AuthUser> login(String username, String password) async {
    TokenRecord? previous;
    try {
      final device = await _deviceInfo.read();
      final deviceKey = await _deviceIdentity.getOrCreateDeviceKey();
      previous = await _markLoginPending();
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/auth/mobile/login',
        method: 'POST',
        data: {
          'username': username,
          'password': password,
          'deviceKey': deviceKey,
          'clientType': device.clientType,
          'deviceModel': device.deviceModel,
          'osVersion': device.osVersion,
          'appVersion': device.appVersion,
        },
        options: sessionOptions(SessionRequestPolicy.login)
            .copyWith(followRedirects: false),
      );
      _checkedData(response.data, login: true);
      final tokens = TokenRecord.fromResponse(response.data);
      try {
        await _client.acceptTokens(
          accessToken: tokens.accessToken,
          refreshToken: tokens.refreshToken,
          record: tokens,
        );
      } catch (_) {
        throw const AuthFailure(AuthFailureType.storageFailure);
      }
      // The repository owns the single post-login profile request.
      try {
        return await getCurrentUser();
      } on AuthFailure catch (failure) {
        throw AuthLoginProfileSyncFailure(failure);
      }
    } on ApiTransportException catch (error) {
      final failure = _mapLoginFailure(error);
      await _restoreRejectedLogin(
        previous,
        failure,
        notSent:
            error.source != null &&
            requestWasNotSent(_client.dio, error.source!),
      );
      throw failure;
    } on AuthFailure catch (failure) {
      await _restoreRejectedLogin(previous, failure);
      rethrow;
    } on AuthLoginProfileSyncFailure {
      rethrow;
    } on FormatException {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    } on TypeError {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    } catch (_) {
      throw const AuthFailure(AuthFailureType.storageFailure);
    }
  }

  Future<TokenRecord?> _markLoginPending() async {
    try {
      return await _client.markLoginPending();
    } catch (_) {
      throw const AuthFailure(AuthFailureType.storageFailure);
    }
  }

  Future<void> _restoreRejectedLogin(
    TokenRecord? previous,
    AuthFailure failure, {
    bool notSent = false,
  }) async {
    const rejectedCodes = {
      'invalid_credentials',
      'credentials_required',
      'too_many_attempts',
      'mobile_signin_unavailable',
      'client_invalid',
      'password_change_required',
      'activation_required',
      'not_for_app',
      'account_not_found',
    };
    final maintenance =
        failure.statusCode == 503 && failure.code == 'maintenance';
    if (!notSent && !maintenance && !rejectedCodes.contains(failure.code)) {
      return;
    }
    try {
      await _client.restoreRejectedLogin(previous);
    } catch (_) {
      throw const AuthFailure(AuthFailureType.storageFailure);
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
      return _parseUser(_checkedData(response.data));
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    } on FormatException {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    } on TypeError {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
  }

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/auth/profile',
        method: 'PATCH',
        data: update.toJson(),
        options: protectedSessionOptions,
      );
      _parseUser(_checkedData(response.data));
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    }
  }

  @override
  Future<void> logout() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/auth/mobile/logout',
        method: 'POST',
        options: sessionOptions(SessionRequestPolicy.logout),
      );
      _checkedData(response.data);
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
      final items = _checkedData(response.data);
      if (items is! List) {
        throw const AuthFailure(AuthFailureType.invalidResponse);
      }
      return items
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const AuthFailure(AuthFailureType.invalidResponse);
            }
            final session = mobileSessionFromJson(item);
            if (session.id.isEmpty) {
              throw const AuthFailure(AuthFailureType.invalidResponse);
            }
            return session;
          })
          .toList(growable: false);
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    }
  }

  @override
  Future<void> revokeMobileSession(String sessionIdEnc) => _protectedAction(
    '/api/auth/mobile/sessions/revoke',
    method: 'POST',
    data: {'sessionIdEnc': sessionIdEnc},
  );

  @override
  Future<void> logoutAll(String currentPassword) => _protectedAction(
    '/api/auth/mobile/logout-all',
    method: 'POST',
    data: {'password': currentPassword},
  );

  @override
  Future<void> logoutOthers(String currentPassword) => _protectedAction(
    '/api/auth/mobile/logout-others',
    method: 'POST',
    data: {'password': currentPassword},
  );

  Future<void> _protectedAction(
    String path, {
    required String method,
    Object? data,
  }) async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        path,
        method: method,
        data: data,
        options: protectedSessionOptions,
      );
      final result = _checkedData(response.data);
      if (path.endsWith('logout-all') || path.endsWith('logout-others')) {
        if (result is! int || result < 0) {
          throw const AuthFailure(AuthFailureType.invalidResponse);
        }
      }
    } on ApiTransportException catch (error) {
      throw _mapAuthenticatedFailure(error);
    }
  }

  @override
  Future<void> clearLocalSession() => _client.clearSession();

  Object? _checkedData(Map<String, dynamic>? body, {bool login = false}) {
    if (body?['success'] != true) {
      if (body?['success'] == false) {
        throw (login ? _mapLoginFailure : _mapAuthenticatedFailure)(
          ApiTransportException(
            kind: ApiTransportFailureKind.http,
            statusCode: body?['status'] is int ? body!['status'] as int : 500,
            responseData: body,
          ),
        );
      }
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
    return body?['data'];
  }

  AuthUser _parseUser(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
    final user = authUserFromJson(value);
    if (user.userType.isEmpty) {
      throw const AuthFailure(AuthFailureType.invalidResponse);
    }
    return user;
  }

  AuthFailure _mapLoginFailure(ApiTransportException error) =>
      _mapFailure(error, unauthorizedType: AuthFailureType.invalidCredentials);
  AuthFailure _mapAuthenticatedFailure(ApiTransportException error) {
    final result = error.source?.error;
    if (result is RefreshResult) return _refreshFailure(result);
    return _mapFailure(
      error,
      unauthorizedType: AuthFailureType.unconfirmedSession,
    );
  }

  AuthFailure _refreshFailure(RefreshResult result) {
    final type = switch (result.status) {
      RefreshStatus.expired => AuthFailureType.sessionExpired,
      RefreshStatus.recoveryRequired => AuthFailureType.recoveryRequired,
      RefreshStatus.superseded => AuthFailureType.refreshSuperseded,
      RefreshStatus.invalidResponse => AuthFailureType.invalidResponse,
      RefreshStatus.storageFailure => AuthFailureType.storageFailure,
      RefreshStatus.unconfirmedUnauthorized =>
        AuthFailureType.unconfirmedSession,
      RefreshStatus.loginUncertain => AuthFailureType.loginUncertain,
      _ => null,
    };
    if (type != null) return AuthFailure(type);
    final error = result.error;
    if (error != null) {
      return _mapFailure(
        _handler.classify(error),
        unauthorizedType: AuthFailureType.unconfirmedSession,
      );
    }
    return const AuthFailure(AuthFailureType.connection);
  }

  AuthFailure _mapFailure(
    ApiTransportException error, {
    required AuthFailureType unauthorizedType,
  }) {
    if (error.kind == ApiTransportFailureKind.invalidResponse) {
      return const AuthFailure(AuthFailureType.invalidResponse);
    }
    final status = error.statusCode;
    final body = error.responseData;

    if (status != null) {
      final details = error.details;
      final code = details.code;
      final field = details.field;
      final retryAfter = details.retryAfter;

      final message = body is Map && body['message'] is String
          ? body['message'] as String
          : null;

      final type = switch (code) {
        'sign_in' => unauthorizedType,
        'bad_id' => AuthFailureType.badSessionId,
        'not_found' => AuthFailureType.sessionNotFound,
        'account_not_found' => AuthFailureType.accountNotFound,
        'not_for_app' => AuthFailureType.forbidden,
        'error' => AuthFailureType.server,
        'client_invalid' => AuthFailureType.clientInvalid,

        'password_change_required' => AuthFailureType.passwordChangeRequired,
        'activation_required' => AuthFailureType.activationRequired,

        'too_many_attempts' => AuthFailureType.rateLimited,

        'session_ended'
            when unauthorizedType != AuthFailureType.invalidCredentials &&
                error.source?.response?.statusCode == 401 =>
          AuthFailureType.sessionExpired,

        'refresh_superseded' => AuthFailureType.refreshSuperseded,

        'password_wrong' => AuthFailureType.passwordWrong,

        'mobile_signin_unavailable' => AuthFailureType.mobileSignInUnavailable,

        'credentials_required' => AuthFailureType.invalidRequest,

        'invalid_credentials' => AuthFailureType.invalidCredentials,

        _ => switch (status) {
          400 => AuthFailureType.invalidRequest,
          401 => unauthorizedType,
          403 => AuthFailureType.forbidden,
          404 => AuthFailureType.routeUnavailable,
          429 => AuthFailureType.rateLimited,
          >= 500 => AuthFailureType.server,
          _ => AuthFailureType.unknown,
        },
      };

      return AuthFailure(
        type,
        message: message,
        statusCode: status,
        code: code,
        field: field,
        retryAfter: retryAfter,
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
