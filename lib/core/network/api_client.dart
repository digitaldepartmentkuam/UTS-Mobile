import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/network/session_cookie_store.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';

/// Владеет настроенным Dio, CookieJar и сохранением серверной сессии.
///
/// Каждый экземпляр привязан к одному поколению [SessionCoordinator]. Его
/// interceptor-ы отклоняют устаревшие ответы и передают protected HTTP 401 в
/// централизованный поток завершения сессии.
class ApiClient {
  late final Dio dio;
  final CookieJar cookieJar;
  final SessionCookieStore sessionStore;
  final SessionCoordinator coordinator;
  late final int generation;
  Future<void>? _restoreFuture;
  int? _clearGeneration;
  bool _clearCompleted = false;

  ApiClient({
    CookieJar? cookieJar,
    SessionCookieStore? sessionStore,
    SessionCoordinator? coordinator,
  })
    : cookieJar = cookieJar ?? CookieJar(),
      sessionStore = sessionStore ?? SecureSessionCookieStore(),
      coordinator = coordinator ?? SessionCoordinator() {
    generation = this.coordinator.generation;
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(CookieManager(this.cookieJar));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (!this.coordinator.isCurrent(generation)) {
            handler.reject(_staleRequest(options));
            return;
          }
          options.extra[sessionGenerationExtraKey] = generation;
          handler.next(options);
        },
        onResponse: (response, handler) async {
          if (!this.coordinator.isCurrent(generation)) {
            handler.reject(_staleRequest(response.requestOptions));
            return;
          }
          await persistSession();
          if (!this.coordinator.isCurrent(generation)) {
            handler.reject(_staleRequest(response.requestOptions));
            return;
          }
          handler.next(response);
        },
        onError: (error, handler) {
          final request = error.requestOptions;
          final requestGeneration =
              request.extra[sessionGenerationExtraKey] as int?;
          final policy = request.extra[sessionPolicyExtraKey];
          if (error.response?.statusCode == 401 &&
              policy == SessionRequestPolicy.protected &&
              requestGeneration != null) {
            this.coordinator.reportUnauthorized(requestGeneration);
          }
          handler.next(error);
        },
      ),
    );
  }

  Future<bool> hasSessionCookie() async {
    await restoreSession();
    final cookies = await cookieJar.loadForRequest(
      Uri.parse(AppConfig.apiBaseUrl),
    );
    return cookies.any((cookie) => cookie.name == 'access_token');
  }

  Future<void> restoreSession() async {
    return _restoreFuture ??= _restoreSessionOnce();
  }

  Future<void> _restoreSessionOnce() async {
    final cookies =
        await coordinator.runStorage<List<Cookie>>(
          generation,
          sessionStore.read,
        ) ??
        const [];
    if (!coordinator.isCurrent(generation)) return;
    if (cookies.isNotEmpty) {
      await cookieJar.saveFromResponse(
        Uri.parse(AppConfig.apiBaseUrl),
        cookies,
      );
    }
  }

  Future<void> persistSession() async {
    if (!coordinator.isCurrent(generation)) return;
    final cookies = await cookieJar.loadForRequest(
      Uri.parse(AppConfig.apiBaseUrl),
    );
    final sessionCookies = cookies
        .where((cookie) => cookie.name == 'access_token')
        .toList();
    if (sessionCookies.isEmpty) {
      await coordinator.runStorage<void>(generation, sessionStore.clear);
    } else {
      await coordinator.runStorage<void>(
        generation,
        () => sessionStore.write(sessionCookies),
      );
    }
  }

  Future<bool> clearSession() async {
    if (_clearCompleted) {
      await cookieJar.deleteAll();
      return false;
    }
    final nextGeneration =
        _clearGeneration ?? coordinator.advance(generation);
    await cookieJar.deleteAll();
    if (nextGeneration == null) return false;
    _clearGeneration = nextGeneration;
    await coordinator.runStorage<void>(nextGeneration, sessionStore.clear);
    _clearCompleted = true;
    return true;
  }

  DioException _staleRequest(RequestOptions options) => DioException(
    requestOptions: options,
    type: DioExceptionType.cancel,
    error: 'Request belongs to an expired session generation',
  );

  void dispose() => dio.close(force: true);
}
