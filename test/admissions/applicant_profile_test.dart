import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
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
      phoneNumber: user.phoneNumber,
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
    })
  >
  mount(WidgetTester tester, {String language = 'ru', double scale = 1}) async {
    final account = _Account();
    final adapter = fixture.ScriptedAdapter([]);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(account),
        apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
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
    return (container: c, account: account, adapter: adapter);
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
        .descendant(of: find.byKey(Key(key)), matching: find.byType(ListTile))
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
          tester.widget<CircleAvatar>(find.byType(CircleAvatar)).radius,
          46,
        );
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
          find.byKey(const Key('applicant-profile-language')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('applicant-profile-password')),
          findsNothing,
        );
        await expand(tester, 'applicant-profile-settings');
        expect(
          find.byKey(const Key('applicant-profile-language')),
          findsOneWidget,
        );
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
    await tester.ensureVisible(find.text('EN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(session.container.read(localeProvider)?.languageCode, 'en');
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
}
