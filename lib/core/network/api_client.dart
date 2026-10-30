import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

import 'package:flutter_application_1/core/config/app_config.dart';

class ApiClient {
  late final Dio dio;
  final CookieJar cookieJar;

  ApiClient({CookieJar? cookieJar}) : cookieJar = cookieJar ?? CookieJar() {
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
  }

  Future<bool> hasSessionCookie() async {
    final cookies = await cookieJar.loadForRequest(
      Uri.parse(AppConfig.apiBaseUrl),
    );
    return cookies.any((cookie) => cookie.name == 'access_token');
  }

  Future<void> clearSession() => cookieJar.deleteAll();
}
