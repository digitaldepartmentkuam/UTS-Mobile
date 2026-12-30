import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/maintenance_http.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/maintenance/application/maintenance_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_lock/lock_fixture.dart';
import 'helpers/http.dart';

const maintenanceReply = JsonReply(503, {
  'success': false,
  'status': 503,
  'message': 'Administrator notice',
  'details': {'code': 'maintenance', 'endsAt': '2099-12-10T20:00:00Z'},
  'maintenance': {'isActive': true},
});

JsonReply config({
  required bool active,
  String? startsAt,
  String? endsAt,
  String? message,
}) => JsonReply(
  200,
  jsonEnvelope({
    'serverTime': '2026-12-10T19:00:00Z',
    'campus': {'timeZone': 'Asia/Almaty', 'utcOffsetMinutes': 300},
    'maintenance': {
      'isActive': active,
      'startsAt': startsAt,
      'endsAt': endsAt,
      'message': message,
    },
  }),
);

class _DelayedAdapter extends JsonQueueAdapter {
  _DelayedAdapter(super.responses);

  Duration delay = Duration.zero;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return super.fetch(options, stream, cancel);
  }
}

class _TrackedStore extends MemoryTokenStore {
  int clears = 0;

  @override
  Future<void> clearRefreshToken() {
    clears++;
    return super.clearRefreshToken();
  }
}

const _me = JsonReply(200, {
  'success': true,
  'data': {
    'userType': 'STUDENT',
    'username': 'student',
    'name': 'Test Student',
  },
});
const _rotatedTokens = JsonReply(200, {
  'success': true,
  'data': {
    'accessToken': 'updated-access',
    'refreshToken': 'updated-refresh',
    'accessExpiresAt': '2099-01-01T00:00:00Z',
    'refreshExpiresAt': '2099-02-01T00:00:00Z',
    'tokenType': 'Bearer',
  },
});

ProviderContainer _fixture(
  WidgetTester tester,
  JsonQueueAdapter adapter, {
  MemoryTokenStore? tokens,
  MemoryDeviceIdentityService? device,
  bool pinEnabled = false,
  JsonQueueAdapter? refresh,
}) {
  tester.binding.platformDispatcher.localeTestValue = const Locale('en');
  addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
  final origin = tester.binding.clock.now();
  final container = ProviderContainer(
    overrides: [
      maintenanceHttpProvider.overrideWith((ref) {
        final monitor = MaintenanceHttp(
          elapsed: () => tester.binding.clock.now().difference(origin),
        );
        ref.onDispose(monitor.dispose);
        return monitor;
      }),
      tokenStoreProvider.overrideWithValue(tokens ?? MemoryTokenStore()),
      deviceIdentityProvider.overrideWithValue(
        device ?? MemoryDeviceIdentityService(),
      ),
      appLockRepositoryProvider.overrideWithValue(
        FakeLockRepository(
          settings: AppLockSettings(
            pinEnabled: pinEnabled,
            setupHandled: pinEnabled,
          ),
        ),
      ),
      biometricServiceProvider.overrideWithValue(FakeBiometrics()),
      apiClientProvider.overrideWith((ref) {
        final client = ApiClient(
          tokenStore: ref.watch(tokenStoreProvider),
          coordinator: ref.watch(sessionCoordinatorProvider),
          maintenanceHttp: ref.watch(maintenanceHttpProvider),
          refreshDio: Dio(BaseOptions(baseUrl: 'https://example.invalid'))
            ..httpClientAdapter = refresh ?? JsonQueueAdapter([]),
        );
        client.dio.httpClientAdapter = adapter;
        ref.onDispose(client.dispose);
        return client;
      }),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _mount(WidgetTester tester, ProviderContainer container) =>
    tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const UtsApp()),
    );

Future<void> _coldCheck(
  WidgetTester tester,
  ProviderContainer container,
) async {
  final startup = container.read(maintenanceProvider.notifier).check();
  await tester.pump(Duration.zero);
  await startup;
}

void main() {
  // The storage coordinator serializes work process-wide. Keep the widget
  // scenarios in one fake-time zone, with a new app and container for each.
  testWidgets('maintenance through root navigation and session recovery', (
    tester,
  ) async {
    await _runtimeGate(tester);
    await _coldGate(tester);
    await _plannedBanner(tester);
    for (final scenario in ['valid', 'expired access', 'revoked']) {
      await _restoreSession(tester, scenario);
    }
  });
}

// A feature request can fail without displaying the global maintenance gate.
Future<void> _runtimeGate(WidgetTester tester) async {
  final adapter = JsonQueueAdapter([maintenanceReply, config(active: false)]);
  final container = _fixture(tester, adapter);
  final client = container.read(apiClientProvider);
  await _mount(tester, container);
  await tester.pumpAndSettle();
  appNavigatorKey.currentState!.push<void>(
    MaterialPageRoute(
      builder: (_) => const Scaffold(body: Text('Current route')),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('Current route'), findsOneWidget);
  final generation = container.read(sessionCoordinatorProvider).generation;
  final featureRequest = expectLater(
    client.dio.post<Object?>('/api/example', data: {'change': 1}),
    throwsException,
  );
  await tester.pumpAndSettle();
  await featureRequest;
  expect(find.text('Administrator notice'), findsOneWidget);
  expect(find.textContaining('Estimated end'), findsOneWidget);
  expect(find.text('Your session is saved on this device.'), findsNothing);
  expect(find.text('Current route'), findsNothing);
  expect(await tester.binding.handlePopRoute(), isTrue);
  await tester.tap(find.text('Check availability'));
  await tester.pumpAndSettle();
  expect(find.text('Administrator notice'), findsNothing);
  expect(find.text('Current route'), findsOneWidget);
  expect(adapter.requests.map((request) => request.path), [
    '/api/example',
    appConfigPath,
  ]);
  expect(container.read(sessionCoordinatorProvider).generation, generation);
  await tester.pumpWidget(const SizedBox.shrink());
}

// A failed manual check must preserve a cold gate, with progress and no
// invented ETA. Only an explicit open confirmation reveals navigation.
Future<void> _coldGate(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(640, 300);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final adapter = _DelayedAdapter([
    config(active: true),
    const JsonReply(504, {}),
    config(active: false),
  ]);
  final container = _fixture(tester, adapter);
  await _coldCheck(tester, container);
  await _mount(tester, container);
  await tester.pumpAndSettle();
  expect(appNavigatorKey.currentState, isNull);
  expect(find.text('Maintenance in progress'), findsOneWidget);
  expect(
    find.text(
      'UTS Mobile is temporarily unavailable while we update the platform.',
    ),
    findsOneWidget,
  );
  expect(find.textContaining('Estimated end'), findsNothing);
  adapter.delay = const Duration(milliseconds: 250);
  await tester.ensureVisible(find.text('Check availability'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Check availability'));
  await tester.pump(Duration.zero);
  expect(find.text('Checking availability…'), findsOneWidget);
  expect(find.byType(CircularProgressIndicator), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pumpAndSettle();
  expect(
    find.text('Could not check availability. Please try again.'),
    findsOneWidget,
  );
  expect(appNavigatorKey.currentState, isNull);
  expect(tester.takeException(), isNull);
  await tester.ensureVisible(find.text('Check availability'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Check availability'));
  await tester.pumpAndSettle();
  expect(find.text('Maintenance in progress'), findsNothing);
  expect(appNavigatorKey.currentState, isNotNull);
  await tester.pumpWidget(const SizedBox.shrink());
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
}

// A future window stays dismissible while the route and time data stay usable.
Future<void> _plannedBanner(WidgetTester tester) async {
  final adapter = JsonQueueAdapter([
    config(
      active: false,
      startsAt: '2026-12-10T20:00:00Z',
      endsAt: '2026-12-10T21:00:00Z',
      message: 'Planned update',
    ),
  ]);
  final container = _fixture(tester, adapter);
  await _coldCheck(tester, container);
  await _mount(tester, container);
  await tester.pumpAndSettle();
  expect(find.text('Upcoming maintenance'), findsOneWidget);
  expect(find.textContaining('Starts:'), findsOneWidget);
  expect(find.textContaining('Asia/Almaty'), findsNWidgets(2));
  expect(find.text('Planned update'), findsOneWidget);
  expect(appNavigatorKey.currentState, isNotNull);
  await tester.tap(find.byIcon(Icons.close));
  await tester.pumpAndSettle();
  expect(find.text('Upcoming maintenance'), findsNothing);
  expect(appNavigatorKey.currentState, isNotNull);
  await tester.pumpWidget(const SizedBox.shrink());
}

// Storage, generation, device identity and PIN must survive the gate.
// After reopening only the ordinary auth flow may rotate or end a session.
Future<void> _restoreSession(WidgetTester tester, String scenario) async {
  final store = _TrackedStore();
  final record = TokenRecord(
    accessToken: 'saved-access',
    refreshToken: 'saved-refresh',
    accessExpiresAt: DateTime.utc(scenario == 'valid' ? 2098 : 2000),
    refreshExpiresAt: DateTime.utc(2099),
  );
  await store.writeRecord(record);
  final device = MemoryDeviceIdentityService();
  final deviceKey = await device.getOrCreateDeviceKey();
  final adapter = JsonQueueAdapter([
    config(active: true, endsAt: '2026-12-10T18:00:00Z'),
    config(active: false),
    if (scenario != 'revoked') _me,
    if (scenario == 'valid') ...[maintenanceReply, config(active: false), _me],
  ]);
  final refresh = JsonQueueAdapter([
    if (scenario == 'expired access')
      _rotatedTokens
    else if (scenario == 'revoked')
      const JsonReply(401, {
        'details': {'code': 'refresh_invalid'},
      }),
  ]);
  final container = _fixture(
    tester,
    adapter,
    tokens: store,
    device: device,
    pinEnabled: true,
    refresh: refresh,
  );
  final coordinator = container.read(sessionCoordinatorProvider);
  final unauthorized = <Object>[];
  final subscription = coordinator.expiredSessions.listen(unauthorized.add);
  addTearDown(subscription.cancel);
  final generation = coordinator.generation;
  await _coldCheck(tester, container);
  await _mount(tester, container);
  await tester.pumpAndSettle();
  expect(find.text('Your session is saved on this device.'), findsOneWidget);
  expect(find.text('Maintenance is still in progress.'), findsOneWidget);
  expect(find.text('Enter PIN'), findsNothing);
  expect(await store.readRecord(), same(record));
  expect(store.clears, 0);
  expect(unauthorized, isEmpty);
  expect(refresh.requests, isEmpty);
  expect(coordinator.generation, generation);

  await tester.tap(find.text('Check availability'));
  await tester.pumpAndSettle();
  expect(find.text('Maintenance in progress'), findsNothing);
  expect(await device.getOrCreateDeviceKey(), deviceKey);
  expect(refresh.requests, hasLength(scenario == 'valid' ? 0 : 1));
  if (scenario == 'revoked') {
    expect(await store.readRefreshToken(), isNull);
    expect(find.text('Enter PIN'), findsNothing);
    expect(
      container.read(authStateProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(coordinator.generation, greaterThan(generation));
  } else {
    expect(find.text('Enter PIN'), findsOneWidget);
    expect(
      await store.readRefreshToken(),
      scenario == 'valid' ? 'saved-refresh' : 'updated-refresh',
    );
    expect(container.read(authStateProvider).status, AuthStatus.authenticated);
    expect(store.clears, 0);
    expect(coordinator.generation, generation);
  }
  if (scenario == 'valid') {
    await tester.pump(const Duration(seconds: 6));
    final client = container.read(apiClientProvider);
    final blocked = expectLater(
      client.dio.get<Object?>('/api/example'),
      throwsException,
    );
    await tester.pumpAndSettle();
    await blocked;
    expect(find.text('Administrator notice'), findsOneWidget);
    expect(find.text('Enter PIN'), findsNothing);
    expect(await store.readRecord(), same(record));
    expect(unauthorized, isEmpty);
    expect(coordinator.generation, generation);
    await tester.tap(find.text('Check availability'));
    await tester.pumpAndSettle();
    expect(find.text('Enter PIN'), findsOneWidget);
    expect(refresh.requests, isEmpty);
    expect(
      adapter.requests.where((request) => request.path == '/api/auth/me'),
      hasLength(2),
    );
  }
  await tester.pumpWidget(const SizedBox.shrink());
}
