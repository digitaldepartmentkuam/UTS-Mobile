import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';

import '../../helpers/http.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApiClient client;
  late SessionCoordinator sessions;
  late JsonQueueAdapter adapter;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    SecureTokenStore.debugResetProcessBarrier();

    sessions = SessionCoordinator();
    adapter = JsonQueueAdapter([JsonReply(200, jsonEnvelope(null))]);

    client = ApiClient(coordinator: sessions, tokenStore: SecureTokenStore());

    client.dio.httpClientAdapter = adapter;
    client.setAccessToken('test-access-token');
  });

  tearDown(() {
    client.dispose();
    sessions.dispose();
  });

  group('UTS-05: API transport security', () {
    test('trusted API receives access token', () async {
      await client.dio.get<dynamic>(
        '/api/auth/me',
        options: sessionOptions(SessionRequestPolicy.protected),
      );

      final request = adapter.requests.single;

      expect(request.uri.origin, AppConfig.endpoints.api.origin);

      expect(request.headers['Authorization'], 'Bearer test-access-token');

      expect(request.followRedirects, isFalse);
    });

    for (final url in [
      'https://example.com/api/auth/me',
      'http://uts.kuam.kz/api/auth/me',
      'https://uts.kuam.kz.example.com/api/auth/me',
      'https://uts.kuam.kz:8443/api/auth/me',
      'https://user@uts.kuam.kz/api/auth/me',
    ]) {
      test('blocks untrusted request: $url', () async {
        await expectLater(
          client.dio.get<dynamic>(
            url,
            options: sessionOptions(SessionRequestPolicy.protected),
          ),
          throwsA(
            isA<DioException>().having(
              (error) => error.type,
              'type',
              DioExceptionType.cancel,
            ),
          ),
        );

        expect(adapter.requests, isEmpty);
      });
    }

    test('public requests do not contain credentials', () async {
      await client.dio.get<dynamic>(
        '/api/app/config',
        options: Options(
          headers: {
            'Authorization': 'Bearer test-secret',
            'Cookie': 'session=test-secret',
          },
          extra: {sessionPolicyExtraKey: SessionRequestPolicy.public},
        ),
      );

      final request = adapter.requests.single;

      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')),
      );

      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('cookie')),
      );
    });

    test('request cannot enable redirects', () async {
      await client.dio.get<dynamic>(
        '/api/auth/me',
        options: Options(
          followRedirects: true,
          extra: {sessionPolicyExtraKey: SessionRequestPolicy.protected},
        ),
      );

      expect(adapter.requests.single.followRedirects, isFalse);
    });
  });
}
