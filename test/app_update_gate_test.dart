import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/core/config/app_config_repository.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_binding.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_update/application/app_update_controller.dart';
import 'package:flutter_application_1/features/app_update/presentation/app_update_gate.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_lock/lock_fixture.dart';
import 'helpers/http.dart';

const _store = 'https://play.google.com/store/apps/details?id=example';

JsonReply _config(String update, {String? latest}) => JsonReply(
  200,
  jsonEnvelope({
    'serverTime': '2026-12-10T19:00:00Z',
    'maintenance': {'isActive': false},
    'releases': [
      {'platform': 'android', 'latestVersion': latest, 'storeUrl': null},
    ],
    'client': {
      'platform': 'android',
      'version': '1.0.0+1',
      'update': update,
      'storeUrl': _store,
    },
  }),
);

class _SignedOut extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();

  @override
  Future<void> checkSession() async {}
}

class _Fixture {
  _Fixture(List<JsonReply> replies, {Future<bool>? lockStartup})
    : adapter = JsonQueueAdapter(replies) {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..httpClientAdapter = adapter;
    container = ProviderContainer(
      overrides: [
        appUpdateConfigRepositoryProvider.overrideWithValue(
          AppConfigRepository(ApiHandler(dio)),
        ),
        appUpdateLauncherProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return launchResult;
        }),
        appUpdateClockProvider.overrideWithValue(() => now),
        authStateProvider.overrideWith(_SignedOut.new),
        appLockStartupProvider.overrideWith(
          (ref) => lockStartup ?? Future.value(false),
        ),
      ],
    );
  }

  final JsonQueueAdapter adapter;
  late final ProviderContainer container;
  final opened = <Uri>[];
  bool launchResult = true;
  DateTime now = DateTime.utc(2026, 12, 10, 12);

  AppUpdateController get controller =>
      container.read(appUpdateProvider.notifier);
}

Future<_Fixture> _mount(
  WidgetTester tester,
  List<JsonReply> replies, {
  Future<bool>? lockStartup,
  bool check = true,
}) async {
  tester.binding.platformDispatcher.localeTestValue = const Locale('en');
  addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
  final f = _Fixture(replies, lockStartup: lockStartup);
  addTearDown(f.container.dispose);
  if (check) await tester.runAsync(() => f.controller.check(force: true));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: f.container,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppUpdateGate(child: Scaffold(body: Text('The app'))),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return f;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('required update', () {
    testWidgets('replaces the app and opens the store', (tester) async {
      final f = await _mount(tester, [_config('required')]);
      expect(find.text('Update required'), findsOneWidget);
      expect(find.text('The app'), findsNothing);
      expect(find.byType(SoftUpdatePrompt), findsNothing);
      // Hidden, not removed: it keeps its state for when the update is lifted.
      expect(find.text('The app', skipOffstage: false), findsOneWidget);

      await tester.tap(find.byKey(const Key('force-update-button')));
      await tester.pumpAndSettle();
      expect(f.opened, [Uri.parse(_store)]);
      expect(find.textContaining('Could not open the store'), findsNothing);
    });

    testWidgets('says so when the store does not open', (tester) async {
      final f = await _mount(tester, [_config('required')]);
      f.launchResult = false;
      await tester.tap(find.byKey(const Key('force-update-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not open the store'), findsOneWidget);
      expect(find.text('Update required'), findsOneWidget);
    });

    testWidgets('has no way around it', (tester) async {
      await _mount(tester, [_config('required')]);
      expect(find.text('Later'), findsNothing);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('returning to the app asks again and lifts the block', (
      tester,
    ) async {
      final f = await _mount(tester, [_config('required'), _config('none')]);
      expect(find.text('Update required'), findsOneWidget);

      // Back from a quick look elsewhere: not asked again so soon.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(f.adapter.requests, hasLength(1));
      expect(find.text('Update required'), findsOneWidget);

      // Back from the store a while later.
      f.now = f.now.add(const Duration(minutes: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(f.adapter.requests, hasLength(2));
      expect(find.text('Update required'), findsNothing);
      expect(find.text('The app'), findsOneWidget);
    });

    testWidgets('returning before any startup check asks nothing', (
      tester,
    ) async {
      final f = await _mount(tester, [_config('required')], check: false);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(f.adapter.requests, isEmpty);
      expect(find.text('The app'), findsOneWidget);
    });
  });

  group('available update', () {
    testWidgets('shows a prompt over the app that can be postponed', (
      tester,
    ) async {
      final f = await _mount(tester, [_config('available', latest: '1.4.0')]);
      expect(find.text('Update available'), findsOneWidget);
      expect(find.text('The app'), findsOneWidget);

      await tester.tap(find.byKey(const Key('soft-update-later')));
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);
      expect(find.text('The app'), findsOneWidget);
      final prefs = await tester.runAsync(SharedPreferences.getInstance);
      expect(prefs!.getString(appUpdateDismissedKey), '1.4.0');
      expect(f.opened, isEmpty);
    });

    testWidgets('Update opens the store and keeps the prompt', (tester) async {
      final f = await _mount(tester, [_config('available', latest: '1.4.0')]);
      await tester.tap(find.byKey(const Key('soft-update-button')));
      await tester.pumpAndSettle();
      expect(f.opened, [Uri.parse(_store)]);
      expect(find.text('Update available'), findsOneWidget);
    });

    testWidgets('waits while the app decides whether to show the PIN', (
      tester,
    ) async {
      final startup = Completer<bool>();
      await _mount(tester, [
        _config('available', latest: '1.4.0'),
      ], lockStartup: startup.future);
      expect(find.text('Update available'), findsNothing);
      startup.complete(false);
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsOneWidget);
    });

    testWidgets('stays away when nothing is asked', (tester) async {
      await _mount(tester, [_config('none')]);
      expect(find.text('Update available'), findsNothing);
      expect(find.text('Update required'), findsNothing);
      expect(find.text('The app'), findsOneWidget);
    });
  });

  group('whole app', () {
    testWidgets('a required update closes the app, even to Back', (
      tester,
    ) async {
      tester.binding.platformDispatcher.localeTestValue = const Locale('en');
      addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
      final adapter = JsonQueueAdapter([_config('required')]);
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
          deviceIdentityProvider.overrideWithValue(
            MemoryDeviceIdentityService(),
          ),
          appLockRepositoryProvider.overrideWithValue(FakeLockRepository()),
          biometricServiceProvider.overrideWithValue(FakeBiometrics()),
          authStateProvider.overrideWith(_SignedOut.new),
          appUpdateLauncherProvider.overrideWithValue((_) async => true),
          apiClientProvider.overrideWith((ref) {
            final client = ApiClient(
              tokenStore: ref.watch(tokenStoreProvider),
              coordinator: ref.watch(sessionCoordinatorProvider),
              maintenanceHttp: ref.watch(maintenanceHttpProvider),
              refreshDio: Dio(BaseOptions(baseUrl: 'https://example.invalid'))
                ..httpClientAdapter = JsonQueueAdapter([]),
            );
            client.dio.httpClientAdapter = adapter;
            ref.onDispose(client.dispose);
            return client;
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.runAsync(
        () => container.read(appUpdateProvider.notifier).check(force: true),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const UtsApp()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update required'), findsOneWidget);
      expect(find.byKey(const Key('force-update-button')), findsOneWidget);
      // Back is swallowed: the app does not close and nothing behind opens.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Update required'), findsOneWidget);
    });
  });
}
