import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/account_profile.dart';
import 'package:flutter_application_1/shared/widgets/quick_settings_sheet.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_detail_screens.dart'
    show ProfileContactsScreen;
import 'package:flutter_application_1/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_application_1/features/app_lock/presentation/app_lock_settings_section.dart';
import 'package:flutter_application_1/features/app_lock/presentation/pin_setup_screen.dart';

import '../app_lock/lock_fixture.dart';
import '../app_lock/app_lock_screen_test.dart' show enterPin;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/applicant_profile_content.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';

import '../support/support_fakes.dart';

import 'package:flutter_application_1/features/student/profile/presentation/profile_edit_forms.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

import '../support/notifications_fakes.dart';
import 'application_submission_test.dart' as fixture;
import 'mobile_lifecycle_test.dart' as lifecycle;

class _Account extends lifecycle.ApplicantAuth {
  AuthUser user = const AuthUser(
    userType: 'APPLICANT',
    username: 'applicant.login',
    fullName: 'Applicant Name',
    email: 'applicant@example.test',
    phoneNumber: '77010000000',
  );
  final updates = <AuthProfileUpdate>[];
  int logoutCalls = 0;
  @override
  Future<AuthUser> login(String username, String password) async => user;
  @override
  Future<AuthUser> getCurrentUser() async => user;
  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {
    updates.add(update);
    user = AuthUser(
      userType: 'APPLICANT',
      username: update.username ?? user.username,
      fullName: user.fullName,
      email: user.email,
      phoneNumber: update.phoneNumber ?? user.phoneNumber,
    );
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<
    ({
      ProviderContainer container,
      _Account account,
      fixture.ScriptedAdapter adapter,
      FakeLockRepository lock,
      FakeBiometrics biometrics,
    })
  >
  mount(
    WidgetTester tester, {
    String language = 'ru',
    double scale = 1,
    bool pinEnabled = false,
    bool contactsMissing = false,
  }) async {
    final account = _Account();
    if (contactsMissing) {
      account.user = const AuthUser(
        userType: 'APPLICANT',
        username: 'applicant.login',
        fullName: 'Applicant Name',
        email: '   ',
      );
    }
    final lock = FakeLockRepository(
      settings: AppLockSettings(setupHandled: true, pinEnabled: pinEnabled),
    );
    final biometrics = FakeBiometrics();
    final adapter = fixture.ScriptedAdapter([]);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(account),
        supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
        appLockRepositoryProvider.overrideWithValue(lock),
        biometricServiceProvider.overrideWithValue(biometrics),
        apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
        notificationsRepositoryProvider.overrideWithValue(
          FakeNotificationsRepository(),
        ),
        pushGatewayProvider.overrideWithValue(
          FakePushGateway(available: false),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(localeProvider.notifier).changeLocale(Locale(language));
    await c
        .read(authStateProvider.notifier)
        .login('applicant.login', 'not-retained');
    await c
        .read(appLockControllerProvider.notifier)
        .attach(
          'A',
          c.read(sessionCoordinatorProvider).generation,
          passwordLogin: false,
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeProvider),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const Scaffold(body: ApplicantProfileContent()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (
      container: c,
      account: account,
      adapter: adapter,
      lock: lock,
      biometrics: biometrics,
    );
  }

  Future<void> expand(WidgetTester tester, String key) async {
    await tester.scrollUntilVisible(
      find.byKey(Key(key)),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ApplicantProfileContent),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final header = find
        .descendant(of: find.byKey(Key(key)), matching: find.byType(InkWell))
        .first;
    await tester.ensureVisible(header);
    await tester.pumpAndSettle();
    await tester.tap(header);
    await tester.pumpAndSettle();
  }

  for (final language in ['ru', 'kk', 'en']) {
    testWidgets(
      'Applicant profile matches Student structure at 320dp/200%: $language',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final session = await mount(tester, language: language, scale: 2);
        expect(find.byType(StudentGlassCard), findsWidgets);
        expect(
          tester.getSize(find.byKey(const Key('profile-photo-avatar'))),
          const Size(92, 92),
        );
        expect(find.byType(AccountProfile), findsOneWidget);
        expect(find.text('Applicant Name'), findsOneWidget);
        expect(
          tester
              .widget<SelectableText>(
                find.byKey(const Key('applicant-profile-login')),
              )
              .data,
          'applicant.login',
        );
        expect(find.byType(SwitchListTile), findsNothing);
        expect(
          find.byKey(const Key('profile-language')).hitTestable(),
          findsNothing,
        );
        expect(
          find.byKey(const Key('applicant-profile-password')).hitTestable(),
          findsNothing,
        );
        await expand(tester, 'applicant-profile-settings');
        expect(find.byKey(const Key('profile-language')), findsOneWidget);
        await expand(tester, 'applicant-profile-security');
        expect(
          find.byKey(const Key('applicant-profile-password')),
          findsOneWidget,
        );
        expect(session.adapter.requests, isEmpty);
        expect(
          find.byKey(const Key('profile-notification-settings')),
          findsNothing,
        );
        expect(find.byKey(const Key('profile-study')), findsNothing);
        expect(find.byKey(const Key('profile-photo-edit')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Applicant reuses working Student username editor without Student requests',
    (tester) async {
      final session = await mount(tester);
      await tester.tap(find.byKey(const Key('applicant-profile-edit-login')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'applicant.login',
      );
      await tester.enterText(find.byType(TextField), 'updated.login');
      await tester.tap(find.widgetWithText(FilledButton, 'Сохранить'));
      await tester.pumpAndSettle();
      expect(session.account.updates.single.username, 'updated.login');
      expect(find.text('updated.login'), findsOneWidget);
      expect(session.adapter.requests, isEmpty);
    },
  );

  testWidgets('Applicant language and shared password form remain available', (
    tester,
  ) async {
    final session = await mount(tester);
    await expand(tester, 'applicant-profile-settings');
    final language = find.byKey(const Key('profile-language'));
    await tester.ensureVisible(language);
    await tester.pumpAndSettle();
    await tester.tap(language.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(QuickSettingsSheet), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.byKey(const Key('language-en')).hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(QuickSettingsSheet), findsNothing);
    expect(session.container.read(localeProvider)?.languageCode, 'en');
    expect(find.text('App language'), findsOneWidget);
    await expand(tester, 'applicant-profile-security');
    await tester.ensureVisible(
      find.byKey(const Key('applicant-profile-password')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('applicant-profile-password')));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordSheet), findsOneWidget);
    expect(session.adapter.requests, isEmpty);
  });

  testWidgets(
    'Applicant logout uses Student confirmation and existing auth action',
    (tester) async {
      final session = await mount(tester);
      await expand(tester, 'applicant-profile-settings');
      final logout = find.byKey(const Key('applicant-profile-logout'));
      await tester.ensureVisible(logout);
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await tester.pumpAndSettle();
      expect(session.account.logoutCalls, 0);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Выйти'));
      await tester.pumpAndSettle();
      expect(session.account.logoutCalls, 1);
      expect(
        session.container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(session.adapter.requests, isEmpty);
    },
  );

  testWidgets(
    'personal section tolerates focused selection, rapid toggles and locale rebuilds',
    (tester) async {
      final session = await mount(tester);
      final header = find
          .descendant(
            of: find.byKey(const Key('applicant-profile-personal')),
            matching: find.byType(InkWell),
          )
          .first;
      await tester.longPress(find.byKey(const Key('applicant-profile-login')));
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      for (var i = 0; i < 6; i++) {
        await tester.ensureVisible(header);
        await tester.tap(header);
        await tester.pump(const Duration(milliseconds: 40));
        await session.container
            .read(localeProvider.notifier)
            .changeLocale(Locale(i.isEven ? 'en' : 'ru'));
        await tester.pump(const Duration(milliseconds: 40));
        await tester.tap(header);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(
        find.byKey(const Key('applicant-profile-login')).hitTestable(),
        findsOneWidget,
      );
      expect(session.adapter.requests, isEmpty);
    },
  );

  testWidgets(
    'Applicant personal details and contacts read only the confirmed account',
    (tester) async {
      final session = await mount(tester);
      await tester.ensureVisible(
        find.byKey(const Key('profile-personal-data')),
      );
      await tester.tap(find.byKey(const Key('profile-personal-data')));
      await tester.pumpAndSettle();
      expect(find.text('Applicant Name'), findsOneWidget);
      await tester.tap(find.byKey(const Key('universal-header-back')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('profile-contacts')));
      await tester.tap(find.byKey(const Key('profile-contacts')));
      await tester.pumpAndSettle();
      expect(find.text('applicant@example.test'), findsOneWidget);
      expect(find.text('+77010000000'), findsOneWidget);
      expect(session.adapter.requests, isEmpty);
    },
  );

  testWidgets('Applicant uses existing PIN creation and biometric enrollment', (
    tester,
  ) async {
    final session = await mount(tester);
    await expand(tester, 'applicant-profile-security');
    expect(find.byType(AppLockSettingsSection), findsOneWidget);
    final pin = find
        .ancestor(
          of: find.byIcon(Icons.pin_outlined),
          matching: find.byType(ListTile),
        )
        .first;
    await tester.ensureVisible(pin);
    await tester.pumpAndSettle();
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expect(find.byType(PinSetupScreen), findsOneWidget);
    await enterPin(tester, '2468');
    await enterPin(tester, '2468');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(session.lock.settings.pinEnabled, isTrue);
    expect(session.lock.settings.biometricEnabled, isTrue);
    expect(session.biometrics.calls, 1);
    expect(find.byType(SwitchListTile), findsOneWidget);
    expect(find.text('Тёмная тема'), findsNothing);
    expect(session.adapter.requests, isEmpty);
  });

  testWidgets(
    'Applicant contacts show explicit missing values and keep Student back navigation',
    (tester) async {
      final session = await mount(tester, contactsMissing: true);
      await tester.ensureVisible(find.byKey(const Key('profile-contacts')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-contacts')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileContactsScreen), findsOneWidget);
      expect(find.text('Не указано'), findsNWidgets(2));
      expect(
        find.byKey(const Key('universal-header-back')).hitTestable(),
        findsOneWidget,
      );
      final scaffold = tester.widget<Scaffold>(
        find
            .descendant(
              of: find.byType(ProfileContactsScreen),
              matching: find.byType(Scaffold),
            )
            .first,
      );
      expect(scaffold.backgroundColor, AppColors.background);
      expect(find.byKey(const Key('contact-field-email')), findsNothing);
      await tester.tap(find.byKey(const Key('universal-header-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('applicant-profile-login')), findsOneWidget);
      expect(session.adapter.requests, isEmpty);
    },
  );

  testWidgets(
    'Applicant contact editor reuses Student phone-only dialog and saves no username',
    (tester) async {
      final session = await mount(tester);
      await tester.ensureVisible(find.byKey(const Key('profile-contacts')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-contacts')));
      await tester.pumpAndSettle();
      expect(find.text('applicant@example.test'), findsOneWidget);
      await tester.tap(find.byKey(const Key('contact-account-phone')));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(ProfileDetailsSheet), findsNothing);
      expect(find.byKey(const Key('profile-username-field')), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '+77010000000',
      );
      await tester.enterText(find.byType(TextField), '+77012223344');
      await tester.tap(find.widgetWithText(FilledButton, 'Сохранить'));
      await tester.pumpAndSettle();
      expect(session.account.updates.single.phoneNumber, '77012223344');
      expect(session.account.updates.single.username, isNull);
      expect(find.text('+77012223344'), findsOneWidget);
      expect(find.text('applicant@example.test'), findsOneWidget);
      expect(session.adapter.requests, isEmpty);
      await session.container
          .read(authStateProvider.notifier)
          .endLocalSession(
            session.container.read(sessionCoordinatorProvider).generation,
          );
      await tester.pumpAndSettle();
      expect(session.adapter.requests, isEmpty);
    },
  );
}
