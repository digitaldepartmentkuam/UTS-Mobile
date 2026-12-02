import 'package:dio/dio.dart';

import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';

/// Единственный HTTP-клиент приложения, привязанный к поколению сессии.
class ApiClient {
  ApiClient({
    TokenStore? tokenStore,
    SessionCoordinator? coordinator,
    Dio? refreshDio,
  }) : tokenStore = tokenStore ?? SecureTokenStore(),
       coordinator = coordinator ?? SessionCoordinator(),
       _refreshDio = refreshDio ?? Dio(_baseOptions()) {
    generation = this.coordinator.generation;
    dio = Dio(_baseOptions());
    dio.interceptors.add(_authInterceptor());
  }

  late final Dio dio;
  final Dio _refreshDio;
  final TokenStore tokenStore;
  final SessionCoordinator coordinator;
  late final int generation;
  String? _accessToken;
  String? _ambiguousRefreshToken;
  Future<bool>? _refreshFuture;
  bool _lastRefreshWasDefinitive = false;
  int? _clearGeneration;
  bool _clearCompleted = false;

  static BaseOptions _baseOptions() => BaseOptions(
    baseUrl: AppConfig.apiBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 15),
    headers: const {'Accept': 'application/json'},
  );

  void setAccessToken(String token) {
    if (!coordinator.isCurrent(generation)) return;
    if (token.isEmpty) throw ArgumentError('Access Token cannot be empty.');
    _accessToken = token;
  }

  bool get hasAccessToken => _accessToken?.isNotEmpty == true;

  Future<bool> hasRefreshToken() async {
    final token = await coordinator.runStorage<String?>(
      generation,
      tokenStore.readRefreshToken,
    );
    return coordinator.isCurrent(generation) && token?.isNotEmpty == true;
  }

  Future<void> acceptTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw const FormatException('Token response contains an empty token.');
    }
    await coordinator.runStorage<void>(
      generation,
      () => tokenStore.writeRefreshToken(refreshToken),
    );
    if (!coordinator.isCurrent(generation)) return;
    _ambiguousRefreshToken = null;
    setAccessToken(accessToken);
  }

  Interceptor _authInterceptor() => InterceptorsWrapper(
    onRequest: (options, handler) {
      if (!coordinator.isCurrent(generation)) {
        handler.reject(_staleRequest(options));
        return;
      }
      options.extra[sessionGenerationExtraKey] = generation;
      final policy = options.extra[sessionPolicyExtraKey];
      if (policy == SessionRequestPolicy.protected ||
          policy == SessionRequestPolicy.logout) {
        final token = _accessToken;
        if (token?.isNotEmpty == true) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      }
      handler.next(options);
    },
    onResponse: (response, handler) {
      if (!coordinator.isCurrent(generation)) {
        handler.reject(_staleRequest(response.requestOptions));
        return;
      }
      handler.next(response);
    },
    onError: (error, handler) async {
      final request = error.requestOptions;
      if (!coordinator.isCurrent(generation) ||
          error.response?.statusCode != 401 ||
          request.extra[sessionPolicyExtraKey] !=
              SessionRequestPolicy.protected ||
          request.extra[sessionGenerationExtraKey] != generation ||
          request.extra['uts.auth.retried'] == true) {
        handler.next(error);
        return;
      }
      final refreshed = await refreshAccessToken();
      if (!coordinator.isCurrent(generation)) {
        handler.reject(_staleRequest(request));
        return;
      }
      if (!refreshed || !hasAccessToken) {
        if (_lastRefreshWasDefinitive) {
          handler.next(error);
        } else {
          handler.next(
            DioException(
              requestOptions: request,
              type: DioExceptionType.connectionError,
              error: 'Token refresh is temporarily unavailable',
            ),
          );
        }
        return;
      }
      try {
        final response = await dio.fetch<dynamic>(
          request.copyWith(
            headers: {
              ...request.headers,
              'Authorization': 'Bearer $_accessToken',
            },
            extra: {...request.extra, 'uts.auth.retried': true},
          ),
        );
        handler.resolve(response);
      } on DioException catch (retryError) {
        handler.next(retryError);
      }
    },
  );

  Future<bool> refreshAccessToken() {
    if (!coordinator.isCurrent(generation)) return Future.value(false);
    return _refreshFuture ??= _refreshAccessTokenOnce().whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<bool> _refreshAccessTokenOnce() async {
    _lastRefreshWasDefinitive = false;
    final refreshToken = await coordinator.runStorage<String?>(
      generation,
      tokenStore.readRefreshToken,
    );
    if (!coordinator.isCurrent(generation) ||
        refreshToken?.isNotEmpty != true) {
      return false;
    }
    if (_ambiguousRefreshToken == refreshToken) return false;
    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/api/auth/mobile/refresh',
        data: {'refreshToken': refreshToken},
      );
      final tokens = _readTokens(response.data);
      if (!coordinator.isCurrent(generation)) return false;
      await acceptTokens(accessToken: tokens.$1, refreshToken: tokens.$2);
      return true;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        _lastRefreshWasDefinitive = true;
        coordinator.reportUnauthorized(generation);
      } else if (status == null) {
        // Потерянный ответ мог уже ротировать одноразовый токен.
        _ambiguousRefreshToken = refreshToken;
      }
      return false;
    } on FormatException {
      return false;
    }
  }

  (String, String) _readTokens(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (body?['success'] != true || data is! Map<String, dynamic>) {
      throw const FormatException('Invalid token envelope.');
    }
    final access = data['accessToken'];
    final refresh = data['refreshToken'];
    if (access is! String ||
        refresh is! String ||
        access.isEmpty ||
        refresh.isEmpty) {
      throw const FormatException('Invalid token response.');
    }
    return (access, refresh);
  }

  Future<bool> clearSession() async {
    _accessToken = null;
    _ambiguousRefreshToken = null;
    if (_clearCompleted) return false;
    final nextGeneration = _clearGeneration ?? coordinator.advance(generation);
    if (nextGeneration == null) return false;
    _clearGeneration = nextGeneration;
    await coordinator.runStorage<void>(
      nextGeneration,
      tokenStore.clearRefreshToken,
    );
    _clearCompleted = true;
    return true;
  }

  DioException _staleRequest(RequestOptions options) => DioException(
    requestOptions: options,
    type: DioExceptionType.cancel,
    error: 'Request belongs to an expired session generation',
  );

  void dispose() {
    dio.close(force: true);
    _refreshDio.close(force: true);
  }
}
