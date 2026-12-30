import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_binding.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_application_1/features/app_lock/presentation/app_lock_gate.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import '../support/notifications_fakes.dart';
import 'app_lock_screen_test.dart' show enterPin;
import 'lock_fixture.dart';

void main() {
  late ProviderContainer container;
  late FakeLockRepository lock;
  late FakeBiometrics biometrics;
  late LockAuthRepository auth;
  late LockScheduleRepository schedule;
  late GlobalKey<NavigatorState> navigator;
  late ValueNotifier<Locale> locale;
  int protectedBuilds = 0;
  setUp(() {
    // Logout clears the stored push flag in SharedPreferences; without mocks that call never completes.
    SharedPreferences.setMockInitialValues({});
    lock = FakeLockRepository(
      settings: const AppLockSettings(setupHandled: true, pinEnabled: true),
    );
    biometrics = FakeBiometrics();
    auth = LockAuthRepository();
    schedule = LockScheduleRepository();
    navigator = GlobalKey<NavigatorState>();
    locale = ValueNotifier(const Locale('en'));
    protectedBuilds = 0;
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        appLockRepositoryProvider.overrideWithValue(lock),
        biometricServiceProvider.overrideWithValue(biometrics),
        scheduleRepositoryProvider.overrideWithValue(schedule),
        // Logout unregisters this phone from push first; keep that off the network and off Firebase.
        notificationsRepositoryProvider.overrideWithValue(
          FakeNotificationsRepository(),
        ),
        pushGatewayProvider.overrideWithValue(
          FakePushGateway(available: false),
        ),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(locale.dispose);
  });

  Future<void> pumpRoot(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ValueListenableBuilder<Locale>(
          valueListenable: locale,
          builder: (context, value, _) => Consumer(
            builder: (context, ref, _) {
              final authenticated =
                  ref.watch(authStateProvider).status ==
                  AuthStatus.authenticated;
              return MaterialApp(
                navigatorKey: navigator,
                locale: value,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: authenticated
                    ? Builder(
                        builder: (_) {
                          protectedBuilds++;
                          return const Scaffold(body: Text('protected-home'));
                        },
                      )
                    : const Scaffold(body: Text('server-login')),
                routes: {
                  '/private': (_) =>
                      const Scaffold(body: Text('private-deep-link')),
                },
                builder: (_, child) => AppLockGate(child: child!),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'cold launch restores server session, blocks Back/deep links and nested routes',
    (tester) async {
      await pumpRoot(tester);
      expect(auth.restores, 1);
      expect(find.text('Enter PIN'), findsOneWidget);
      expect(protectedBuilds, 0);
      expect(
        navigator.currentState,
        isNull,
        reason: 'Protected navigator is not mounted',
      );
      await tester.binding.handlePopRoute();
      await tester.binding.handlePushRoute('/private');
      await tester.pumpAndSettle();
      expect(find.text('private-deep-link'), findsNothing);
      expect(find.text('Enter PIN'), findsOneWidget);
      await enterPin(tester, '1234');
      expect(find.text('protected-home'), findsOneWidget);
      expect(protectedBuilds, greaterThan(0));
      unawaited(navigator.currentState!.pushNamed('/private'));
      await tester.pumpAndSettle();
      expect(find.text('private-deep-link'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('private-deep-link'), findsOneWidget);
      expect(auth.restores, 1);
      expect(
        container.read(appLockControllerProvider).stage,
        AppLockStage.unlocked,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'disabled protection preserves startup and does not restore server automatically',
    (tester) async {
      lock.settings = const AppLockSettings(setupHandled: true);
      await pumpRoot(tester);
      expect(auth.restores, 0);
      expect(find.text('server-login'), findsOneWidget);
      await container.read(authStateProvider.notifier).checkSession();
      await tester.pumpAndSettle();
      expect(find.text('protected-home'), findsOneWidget);
      expect(
        find.text('Create a PIN'),
        findsNothing,
        reason: 'Skip is remembered',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'locale change and rebuild never repeat automatic biometric prompt',
    (tester) async {
      lock.settings = const AppLockSettings(
        setupHandled: true,
        pinEnabled: true,
        biometricEnabled: true,
      );
      biometrics.result = BiometricResult.canceled;
      await pumpRoot(tester);
      expect(biometrics.calls, 1);
      locale.value = const Locale('kk');
      await tester.pumpAndSettle();
      expect(find.text('PIN кодын енгізіңіз'), findsOneWidget);
      expect(biometrics.calls, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(biometrics.calls, 1);
      await tester.ensureVisible(find.byKey(const Key('pin-biometric')));
      biometrics.result = BiometricResult.success;
      await tester.tap(find.byKey(const Key('pin-biometric')));
      await tester.pumpAndSettle();
      expect(find.text('protected-home'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'forgot PIN requires confirmation and server logout before setup again',
    (tester) async {
      await pumpRoot(tester);
      await tester.ensureVisible(find.text('Forgot PIN?'));
      await tester.tap(find.text('Forgot PIN?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(auth.logouts, 0);
      expect(find.text('Enter PIN'), findsOneWidget);
      await tester.tap(find.text('Forgot PIN?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out and sign in again'));
      await tester.pumpAndSettle();
      expect(auth.logouts, 1);
      expect(auth.session, false);
      expect(lock.settings.pinEnabled, false);
      expect(find.text('server-login'), findsOneWidget);
      expect(protectedBuilds, 0);
      await container
          .read(authStateProvider.notifier)
          .login('name', 'password');
      await tester.pumpAndSettle();
      expect(find.text('Create a PIN'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('revoked server session cannot be restored by late correct PIN', (
    tester,
  ) async {
    await pumpRoot(tester);
    final savedSettings = lock.settings;
    lock.pendingCheck = Completer<PinCheckResult>();
    final check = container
        .read(appLockControllerProvider.notifier)
        .checkPin('1234');
    final coordinator = container.read(sessionCoordinatorProvider);
    coordinator.reportUnauthorized(coordinator.generation);
    await tester.pumpAndSettle();
    lock.pendingCheck!.complete(
      PinCheckResult(PinCheck.accepted, savedSettings),
    );
    expect(await check, false);
    await tester.pumpAndSettle();
    expect(
      container.read(authStateProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(lock.clears, 1);
    expect(find.text('protected-home'), findsNothing);
    expect(find.text('server-login'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'startup storage error fails closed and can be cleared through logout',
    (tester) async {
      lock.fail = true;
      await pumpRoot(tester);
      expect(find.text('Retry'), findsOneWidget);
      expect(protectedBuilds, 0);
      lock.fail = false;
      await tester.tap(find.text('Sign out and sign in again'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Sign out and sign in again'),
      );
      await tester.pumpAndSettle();
      expect(auth.logouts, 1);
      expect(lock.clears, 1);
      expect(find.text('server-login'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'late persistent binding after logout never attaches previous user',
    () async {
      await container
          .read(authStateProvider.notifier)
          .login('name', 'password');
      lock.pendingBinding = Completer<String>();
      unawaited(container.read(appLockBindingProvider.future));
      await container.read(authStateProvider.notifier).logout();
      lock.pendingBinding!.complete('previous-local-session');
      await container.pump();
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(appLockControllerProvider).stage,
        AppLockStage.loading,
      );
      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
    },
  );

  test('password change clears local protection through existing session lifecycle', () async {
    await container.read(authStateProvider.notifier).login('name', 'password');
    await container
        .read(appLockControllerProvider.notifier)
        .attach('A', 1, passwordLogin: true);
    await container
        .read(authStateProvider.notifier)
        .updateProfile(
          const AuthProfileUpdate(
            currentPassword: 'old-password',
            newPassword: 'new-password',
          ),
        );
    expect(lock.settings.pinEnabled, false);
    expect(
      container.read(authStateProvider).status,
      AuthStatus.unauthenticated,
    );
  });
}
