import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_application_1/features/app_lock/presentation/app_lock_screen.dart';
import 'package:flutter_application_1/features/app_lock/presentation/app_lock_settings_section.dart';
import 'package:flutter_application_1/features/app_lock/presentation/pin_setup_screen.dart';
import 'package:flutter_application_1/features/app_lock/presentation/widgets/pin_entry.dart';

import '../helpers/localized_app.dart';
import 'lock_fixture.dart';

Future<void> enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    final key = find.byKey(Key('pin-digit-$digit'));
    await tester.ensureVisible(key);
    await tester.tap(key);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  late ProviderContainer container;
  late FakeLockRepository repository;
  late FakeBiometrics biometrics;
  late AppLockController controller;
  setUp(() {
    repository = FakeLockRepository();
    biometrics = FakeBiometrics();
    container = ProviderContainer(
      overrides: [
        appLockRepositoryProvider.overrideWithValue(repository),
        biometricServiceProvider.overrideWithValue(biometrics),
      ],
    );
    controller = container.read(appLockControllerProvider.notifier);
    addTearDown(container.dispose);
  });

  testWidgets(
    'creation requires confirmation; mismatch restarts; voluntary skip persists',
    (tester) async {
      biometrics.available = false;
      await controller.attach('A', 1, passwordLogin: true);
      await tester.pumpWidget(
        localizedTestApp(
          home: const PinSetupScreen(onboarding: true),
          container: container,
          locale: const Locale('en'),
        ),
      );
      await enterPin(tester, '1234');
      expect(find.text('Confirm PIN'), findsOneWidget);
      expect(repository.settings.pinEnabled, false);
      expect(find.text('1234'), findsNothing);
      await enterPin(tester, '1235');
      expect(
        find.text('PINs do not match. Create your PIN again.'),
        findsOneWidget,
      );
      expect(repository.settings.pinEnabled, false);
      await enterPin(tester, '0123');
      await enterPin(tester, '0123');
      expect(repository.pin, '0123');
      expect(
        container.read(appLockControllerProvider).stage,
        AppLockStage.unlocked,
      );
      await controller.endSession();
      await controller.attach('A', 2, passwordLogin: true);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        localizedTestApp(
          home: const PinSetupScreen(onboarding: true),
          container: container,
          locale: const Locale('en'),
        ),
      );
      await tester.ensureVisible(find.text('Skip'));
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(repository.settings.setupHandled, true);
      expect(repository.settings.pinEnabled, false);
    },
  );

  testWidgets(
    'biometric opt-in follows PIN confirmation and remains optional',
    (tester) async {
      await controller.attach('A', 1, passwordLogin: true);
      await tester.pumpWidget(
        localizedTestApp(
          home: const PinSetupScreen(onboarding: true),
          container: container,
          locale: const Locale('en'),
        ),
      );
      await enterPin(tester, '1234');
      await enterPin(tester, '1234');
      expect(find.text('Enable biometrics?'), findsOneWidget);
      expect(biometrics.calls, 0);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(repository.settings.biometricEnabled, false);
      expect(
        container.read(appLockControllerProvider).stage,
        AppLockStage.unlocked,
      );
    },
  );

  for (final available in [true, false]) {
    testWidgets('lock screen ${available ? 'offers' : 'hides'} biometrics '
        'when available=$available', (tester) async {
      repository.settings = const AppLockSettings(
        setupHandled: true,
        pinEnabled: true,
        biometricEnabled: true,
      );
      biometrics
        ..available = available
        ..result = BiometricResult.canceled;
      await controller.attach('A', 1, passwordLogin: false);
      await tester.pumpWidget(
        localizedTestApp(
          home: const AppLockScreen(),
          container: container,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('pin-biometric')),
        available ? findsOneWidget : findsNothing,
      );
      expect(biometrics.calls, available ? 1 : 0);

      await enterPin(tester, '1234');
      expect(
        container.read(appLockControllerProvider).stage,
        AppLockStage.unlocked,
      );
    });
  }

  testWidgets('settings show biometrics only while the phone has them', (
    tester,
  ) async {
    repository.settings = const AppLockSettings(
      setupHandled: true,
      pinEnabled: true,
    );
    biometrics.available = false;
    await controller.attach('A', 1, passwordLogin: false);
    expect(await controller.checkPin('1234'), isTrue);
    await tester.pumpWidget(
      localizedTestApp(
        home: const Scaffold(
          body: SingleChildScrollView(child: AppLockSettingsSection()),
        ),
        container: container,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('app-lock-biometrics'));
    expect(row, findsNothing);
    expect(find.text('Change PIN'), findsOneWidget);

    Future<void> returnFromSystemSettings({required bool available}) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      biometrics.available = available;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    await returnFromSystemSettings(available: true);
    expect(row, findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(repository.settings.biometricEnabled, isTrue);

    await returnFromSystemSettings(available: false);
    expect(row, findsNothing);
    expect(
      container.read(appLockControllerProvider).stage,
      AppLockStage.unlocked,
    );
  });

  testWidgets('masked keypad deletes one digit and submits only four', (
    tester,
  ) async {
    String? entered;
    await tester.pumpWidget(
      localizedTestApp(
        home: PinLayout(
          title: 'PIN',
          children: [
            PinEntry(
              onCompleted: (pin) async {
                entered = pin;
              },
            ),
          ],
        ),
      ),
    );
    await enterPin(tester, '12');
    expect(entered, isNull);
    await tester.tap(find.byKey(const Key('pin-delete')));
    await tester.pump();
    await enterPin(tester, '345');
    expect(entered, '1345');
    expect(find.text('1345'), findsNothing);
  });

  for (final locale in ['ru', 'kk', 'en']) {
    for (final size in [const Size(320, 568), const Size(1000, 800)]) {
      testWidgets(
        '$locale $size supports safe area and large text without overflow',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          repository.settings = AppLockSettings(
            setupHandled: true,
            pinEnabled: true,
            cooldown: PinCooldown(
              const Duration(seconds: 30),
              () => Duration.zero,
            ),
          );
          await controller.attach('A', 1, passwordLogin: false);
          await tester.pumpWidget(
            localizedTestApp(
              container: container,
              locale: Locale(locale),
              home: const MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(2.5)),
                child: AppLockScreen(),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.byType(LinearProgressIndicator), findsOneWidget);
          await tester.ensureVisible(find.byKey(const Key('pin-digit-1')));
          await tester.tap(find.byKey(const Key('pin-digit-1')));
          expect(repository.checks, 0, reason: 'Locked keypad cannot submit');
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
