import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/data/api_auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_lock/lock_fixture.dart' show FakeLockRepository, FakeBiometrics;
import 'helpers/http.dart';

const _tokens = JsonReply(200, {
  'success': true,
  'data': {
    'accessToken': 'test-access',
    'refreshToken': 'test-refresh',
    'accessExpiresAt': '2099-01-01T00:00:00Z',
    'refreshExpiresAt': '2099-02-01T00:00:00Z',
    'tokenType': 'Bearer',
  },
});
const _me = JsonReply(200, {
  'success': true,
  'data': {
    'userType': 'STUDENT',
    'username': 'student-test',
    'name': 'Test Student',
  },
});

void main() {
  testWidgets('cold startup keeps saved tokens with fresh and expired access', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    for (final expiredAccess in [false, true]) {
      var now = DateTime.utc(2026, 12, 10);
      final store = MemoryTokenStore();
      await store.writeRecord(
        TokenRecord(
          accessToken: 'saved-access',
          refreshToken: 'saved-refresh',
          accessExpiresAt: DateTime.utc(expiredAccess ? 2000 : 2099),
          refreshExpiresAt: DateTime.utc(2099),
        ),
      );
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final refresh = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
        ..httpClientAdapter = JsonQueueAdapter([
          const JsonReply(503, {
            'details': {'code': 'mobile_signin_unavailable'},
          }),
          _tokens,
        ]);
      final client = ApiClient(
        tokenStore: store,
        coordinator: coordinator,
        now: () => now,
        refreshDio: refresh,
      );
      addTearDown(client.dispose);
      final requests = OfflineJsonQueueAdapter([_me])..offline = !expiredAccess;
      client.dio.httpClientAdapter = requests;
      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          authRepositoryProvider.overrideWithValue(
            ApiAuthRepository(
              client,
              MemoryDeviceIdentityService(),
              PlatformMobileDeviceInfoService(),
            ),
          ),
          appLockRepositoryProvider.overrideWithValue(
            FakeLockRepository(
              settings: const AppLockSettings(
                setupHandled: true,
                pinEnabled: true,
              ),
            ),
          ),
          biometricServiceProvider.overrideWithValue(FakeBiometrics()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const UtsApp()),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(authStateProvider).status,
        AuthStatus.sessionUnavailable,
      );
      expect(await store.readRefreshToken(), 'saved-refresh');
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Check session again'), findsOneWidget);

      if (!expiredAccess) {
        expect(
          find.text('Could not connect to the UTS server.'),
          findsOneWidget,
        );
        requests.offline = false;
      } else {
        expect((await store.readRecord())!.pendingSince, isNull);
        expect(requests.requests, isEmpty);
        now = now.add(const Duration(seconds: 2));
      }
      await tester.tap(find.text('Check session again'));
      await tester.pumpAndSettle();
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
      expect(find.text('Enter PIN'), findsOneWidget);
      expect(requests.requests.map((r) => r.path), [
        if (!expiredAccess) '/api/auth/me',
        '/api/auth/me',
      ]);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
