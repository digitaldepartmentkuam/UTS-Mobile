import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/network/session_cookie_store.dart';

class ApiClient {
  late final Dio dio;
  final CookieJar cookieJar;
  final SessionCookieStore sessionStore;
  bool _restored = false;

  ApiClient({CookieJar? cookieJar, SessionCookieStore? sessionStore})
    : cookieJar = cookieJar ?? CookieJar(),
      sessionStore = sessionStore ?? SecureSessionCookieStore() {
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
        onResponse: (response, handler) async {
          await persistSession();
          handler.next(response);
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
    if (_restored) return;
    _restored = true;
    final cookies = await sessionStore.read();
    if (cookies.isNotEmpty) {
      await cookieJar.saveFromResponse(
        Uri.parse(AppConfig.apiBaseUrl),
        cookies,
      );
    }
  }

  Future<void> persistSession() async {
    final cookies = await cookieJar.loadForRequest(
      Uri.parse(AppConfig.apiBaseUrl),
    );
    final sessionCookies = cookies
        .where((cookie) => cookie.name == 'access_token')
        .toList();
    if (sessionCookies.isEmpty) {
      await sessionStore.clear();
    } else {
      await sessionStore.write(sessionCookies);
    }
  }

  Future<void> clearSession() async {
    await cookieJar.deleteAll();
    await sessionStore.clear();
  }
}
