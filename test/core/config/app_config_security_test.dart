import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/config/app_config.dart';

void main() {
  group('UTS-05: trusted API configuration', () {
    for (final origin in [
      AppConfig.productionOrigin,
      AppConfig.stagingOrigin,
    ]) {
      test('accepts trusted origin: $origin', () {
        final endpoints = AppConfig.resolveEndpoints(
          apiUrl: origin,
          debug: false,
        );

        expect(endpoints, isNotNull);
        expect(endpoints!.api.origin, origin);
        expect(endpoints.notificationsRealtime.scheme, 'wss');
        expect(endpoints.notificationsRealtime.host, Uri.parse(origin).host);
        expect(endpoints.notificationsRealtime.path, '/hubs/notifications');
      });
    }

    test('normalizes trusted HTTPS origin', () {
      final endpoints = AppConfig.resolveEndpoints(
        apiUrl: 'HTTPS://UTS.KUAM.KZ:443/',
        debug: false,
      );

      expect(endpoints?.api.origin, AppConfig.productionOrigin);
    });

    for (final url in [
      '',
      'http://uts.kuam.kz',
      'https://example.com',
      'https://uts.kuam.kz.example.com',
      'https://example.uts.kuam.kz',
      'https://uts.kuam.kz:8443',
      'https://user@uts.kuam.kz',
      'https://uts.kuam.kz@example.com',
      'https://uts.kuam.kz/api',
      'https://uts.kuam.kz?test=1',
      'https://uts.kuam.kz#fragment',
      'https://uts.kuam.kz/../',
      ' https://uts.kuam.kz',
      'https://uts.kuam.kz\n',
      'ftp://uts.kuam.kz',
      'http://localhost:5000',
      'http://127.0.0.1:5000',
      'http://10.0.2.2:5000',
    ]) {
      test('rejects untrusted release URL: $url', () {
        expect(AppConfig.resolveEndpoints(apiUrl: url, debug: false), isNull);
      });
    }

    for (final url in [
      'http://127.0.0.1:5000',
      'http://10.0.2.2:5000',
      'http://localhost:5000',
      'http://localhost:5173',
    ]) {
      test('allows local development only in debug: $url', () {
        final endpoints = AppConfig.resolveEndpoints(apiUrl: url, debug: true);

        expect(endpoints, isNotNull);
        expect(endpoints!.notificationsRealtime.scheme, 'ws');

        expect(AppConfig.resolveEndpoints(apiUrl: url, debug: false), isNull);
      });
    }

    test('rejects unknown HTTPS origin even in debug', () {
      expect(
        AppConfig.resolveEndpoints(apiUrl: 'https://example.com', debug: true),
        isNull,
      );
    });

    test('rejects mismatched API and QR origins', () {
      expect(
        AppConfig.resolveEndpoints(
          apiUrl: AppConfig.productionOrigin,
          qrUrl: AppConfig.stagingOrigin,
          debug: false,
        ),
        isNull,
      );
    });

    test('rejects untrusted QR origin', () {
      expect(
        AppConfig.resolveEndpoints(
          apiUrl: AppConfig.productionOrigin,
          qrUrl: 'https://example.com',
          debug: false,
        ),
        isNull,
      );
    });

    test('accepts matching trusted API and QR origins', () {
      expect(
        AppConfig.resolveEndpoints(
          apiUrl: AppConfig.productionOrigin,
          qrUrl: '${AppConfig.productionOrigin}/',
          debug: false,
        ),
        isNotNull,
      );
    });

    test('external App Links reject local debug origins', () {
      expect(
        AppConfig.attendanceAppLinkOrigin(
          apiUrl: 'http://localhost:5000',
          qrUrl: 'http://localhost:5000',
        ),
        isNull,
      );
    });
  });
}
