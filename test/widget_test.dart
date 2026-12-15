import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';

import 'support/notifications_fakes.dart';

import 'package:flutter/services.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';

import 'admissions/draft_fixture.dart';

import 'package:flutter_application_1/features/admissions/faq/application/faq_providers.dart';
import 'package:flutter_application_1/features/admissions/faq/presentation/faq_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/core/platform/mobile_host_channel.dart';
import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/admissions/account/application/applicant_account_controller.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';
import 'package:flutter_application_1/features/admissions/content/application/public_content_providers.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';

import 'app_lock/lock_fixture.dart';

class _NoApplicantAccount extends ApplicantAccountController {
  @override
  Future<ApplicantAccount?> build() async => null;
}

class _UnauthenticatedAuth extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();

  @override
  Future<void> checkSession() async {}
}

class _PendingAuth extends AuthController {
  @override
  AuthState build() => const AuthState.checking();
  @override
  Future<void> checkSession() async {}
}

class _HomeCarousel implements PublicContentRepository {
  @override
  Future<List<PublicContentItem>> carousel({required String language}) async =>
      const [
        PublicContentItem(
          id: 'home',
          title: 'Знакомьтесь, это наш университет',
          body: 'Пост о университете',
          sortOrder: 0,
        ),
      ];
}

class _RussianLocaleNotifier extends LocaleNotifier {
  @override
  Locale? build() => const Locale('ru');
}

Widget _testApp({PushGateway? gateway, bool checking = false}) => ProviderScope(
  overrides: [
    if (gateway != null) pushGatewayProvider.overrideWithValue(gateway),
    localeProvider.overrideWith(_RussianLocaleNotifier.new),
    faqProvider.overrideWith((ref) async => []),
    admissionsDraftRepositoryProvider.overrideWithValue(
      MemoryAdmissionsDraftRepository(),
    ),
    admissionsDraftProgramsProvider(1)
        .overrideWith((ref) async => draftCatalogPage()),
    authStateProvider.overrideWith(
      checking ? _PendingAuth.new : _UnauthenticatedAuth.new,
    ),
    applicantAccountProvider.overrideWith(_NoApplicantAccount.new),
    publicContentRepositoryProvider.overrideWithValue(_HomeCarousel()),
    appLockRepositoryProvider.overrideWithValue(FakeLockRepository()),
  ],
  child: const UtsApp(),
);

void main() {
  testWidgets(
    'first-frame native permission does not wait for session restore',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final gateway = FakePushGateway(
        permissionState: PushPermission.notDetermined,
        promptResult: PushPermission.denied,
      );
      await tester.pumpWidget(_testApp(gateway: gateway, checking: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(gateway.requestPermissionCalls, 1);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );
  testWidgets('UTS Mobile opens login directly', (WidgetTester tester) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byKey(const Key('auth-username-field')), findsOneWidget);
    expect(find.byKey(const Key('auth-password-field')), findsOneWidget);
    expect(find.text('Я абитуриент'), findsOneWidget);
    expect(find.text('Абитуриент'), findsNothing);
    expect(find.text('Студент'), findsNothing);
  });

  testWidgets('system Back at the root login asks before exiting', (
    tester,
  ) async {
    final platformCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      mobileHostChannel,
      (call) async {
        platformCalls.add(call);
        return null;
      },
    );
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    final dialog = find.byKey(const Key('app-exit-dialog'));
    await tester.enterText(
      find.byKey(const Key('auth-username-field')),
      'student',
    );
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
    expect(find.text('Закрыть приложение?'), findsOneWidget);
    expect(
      find.text('Вы уверены, что хотите закрыть приложение?'),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Отмена')),
    );
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(find.text('student'), findsOneWidget);
    expect(
      platformCalls.where((call) => call.method == 'finishAndRemoveTask'),
      isEmpty,
    );

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Закрыть')),
    );
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(
      platformCalls.where((call) => call.method == 'finishAndRemoveTask'),
      hasLength(1),
    );
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('iOS root login does not show the Android exit dialog', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    expect(await appNavigatorKey.currentState!.maybePop(), isFalse);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app-exit-dialog')), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'admissions nested Back preserves shell; home Back exits to login',
    (tester) async {
      await tester.pumpWidget(_testApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auth-applicant-button')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Частые вопросы'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Частые вопросы').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(FaqScreen), findsOneWidget);
      expect(
        find.byKey(const Key('admissions-navigation-bar')).hitTestable(),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(FaqScreen), findsNothing);
      expect(
        find.byKey(const Key('admissions-navigation-bar')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('universal-header-back')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('auth-applicant-button')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets('Applicant navigation works', (WidgetTester tester) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth-applicant-button')));

    // Дожидаемся завершения анимации перехода.
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admissions-navigation-bar')), findsOneWidget);
    expect(find.byTooltip('Настройки'), findsNothing);
    await tester.tap(find.text('Заявки'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admission-personal-card')), findsOneWidget);
    expect(find.byKey(const Key('admission-contract-card')), findsOneWidget);
    expect(find.byKey(const Key('admission-send-card')), findsOneWidget);
    expect(
      find.byKey(const Key('admissions-navigation-bar')).hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.text('Главная'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admissions-navigation-bar')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Образовательные программы'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Образовательные программы'), findsOneWidget);
    expect(find.byKey(const Key('applicant-last-name')), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);

    // The home header exits the outer admissions route; nested Navigator.pop
    // would only address its first route.
    await tester.tap(find.byKey(const Key('universal-header-back')));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
