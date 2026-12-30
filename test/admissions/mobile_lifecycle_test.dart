import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_application_1/app/app_login_routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/activation_screen.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/authenticated_applicant_shell.dart';
import 'package:flutter_application_1/features/admissions/account/application/applicant_self_provider.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';
import 'package:flutter_application_1/features/admissions/application/data/mobile_admissions_repository.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';

import '../support/support_fakes.dart';

import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';
import 'package:flutter_application_1/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import '../support/notifications_fakes.dart';
import 'application_submission_test.dart' as fixture;
import 'draft_fixture.dart';

const capability = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ';

class LifecycleApi extends MobileAdmissionsRepository {
  LifecycleApi() : super(ApiHandler(Dio()));
  final pushes = <Map<String, dynamic>>[];
  final activations = <Map<String, String>>[];
  Object? activationFailure;
  bool failPush = false;
  String accountType = 'APPLICANT';
  @override
  Future<void> push(Map<String, dynamic> body) async {
    pushes.add(Map.of(body));
    if (failPush) {
      throw const ApiTransportException(kind: ApiTransportFailureKind.timeout);
    }
  }

  @override
  Future<ApplicantActivation> activate({
    required String number,
    required String token,
    required String password,
  }) async {
    activations.add({
      'number': number,
      'token': token,
      'newPassword': password,
    });
    if (activationFailure case final error?) throw error;
    return ApplicantActivation('server-login', accountType);
  }
}

class ApplicantAuth implements AuthRepository {
  final logins = <String>[];
  @override
  Future<AuthUser> login(String username, String password) async {
    logins.add(username);
    return AuthUser(userType: 'APPLICANT', username: username);
  }

  @override
  Future<AuthUser> getCurrentUser() async =>
      const AuthUser(userType: 'APPLICANT', username: 'server-login');
  @override
  Future<AuthUser?> restoreSession() async => null;
  @override
  Future<void> clearLocalSession() async {}
  @override
  Future<void> logout() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AdmissionsDraft submittedDraft() {
  final entry = fixture.storedApplication(
    'APP-1',
    'read-secret',
    status: 'accepted',
  );
  return AdmissionsDraft(
    history: [
      entry.withActivation(
        token: capability,
        expiresAt: DateTime.utc(2027, 8),
        activated: false,
      ),
    ],
  );
}

ProviderContainer pushContainer(
  MemoryAdmissionsDraftRepository drafts,
  LifecycleApi api,
  FakePushGateway gateway, {
  FakeNotificationsRepository? notifications,
}) {
  final c = ProviderContainer(
    overrides: [
      admissionsDraftRepositoryProvider.overrideWithValue(drafts),
      mobileAdmissionsRepositoryProvider.overrideWithValue(api),
      pushGatewayProvider.overrideWithValue(gateway),
      deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
      mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
      notificationsRepositoryProvider.overrideWithValue(
        notifications ?? FakeNotificationsRepository(),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('storage failure after prepare prevents submit', () async {
    final drafts = MemoryAdmissionsDraftRepository(
      initial: fixture.readyDraft(),
    )..saveError = true;
    final adapter = fixture.ScriptedAdapter([]);
    final session = await fixture.openController(drafts, adapter);
    await expectLater(session.controller.submit(), throwsStateError);
    expect(adapter.preparations, hasLength(1));
    expect(adapter.requests, isEmpty);
  });

  test('Applicant self API uses the actual protected DTO without local application secrets', () async {
    final adapter = fixture.ScriptedAdapter([
      (request, _) async {
        expect(request.path, '/api/admissions/applicant/me');
        expect(request.method, 'GET');
        expect(request.data, isNull);
        expect(
          request.extra[sessionPolicyExtraKey],
          SessionRequestPolicy.protected,
        );
        return fixture.envelope(200, {
          'applications': [
            {
              'number': 'SERVER-1',
              'programmeName': 'Server programme',
              'academicYear': '2026–2027',
              'status': 'awaiting_contact',
              'submittedAt': '2026-12-01T00:00:00Z',
              'updatedAt': '2026-12-14T00:00:00Z',
            },
          ],
        });
      },
    ]);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final c = ProviderContainer(
      overrides: [apiHandlerProvider.overrideWithValue(ApiHandler(dio))],
    );
    addTearDown(c.dispose);
    final subscription = c.listen(applicantSelfProvider, (_, _) {});
    addTearDown(subscription.close);
    final applications = await c.read(applicantSelfProvider.future);
    expect(applications.single.number, 'SERVER-1');
    expect(applications.single.academicYear, '2026–2027');
    expect(applications.single.status, 'awaiting_contact');
  });

  test('mobile activation uses a public POST and accepts already enrolled accounts', () async {
    final adapter = fixture.ScriptedAdapter([
      (request, _) async {
        expect(
          request.path,
          '/api/admissions/public/applications/mobile/activate',
        );
        expect(request.uri.query, isEmpty);
        expect(request.headers['Authorization'], isNull);
        expect(request.data, {
          'number': 'APP-1',
          'token': capability,
          'newPassword': 'new-password',
        });
        return fixture.envelope(200, {
          'login': 'server-login',
          'accountType': 'STUDENT',
        });
      },
    ]);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final result = await MobileAdmissionsRepository(ApiHandler(dio))
        .activate(number: 'APP-1', token: capability, password: 'new-password');
    expect(result.accountType, 'STUDENT');
    expect(result.login, 'server-login');
  });

  for (final password in ['', '     ', 'short', 'default', 'x' * 129]) {
    test('rejects invalid activation password length ${password.length}', () {
      expect(validActivationPassword(password), isFalse);
    });
  }
  test('valid password boundaries preserve exact characters', () {
    expect(validActivationPassword('a' * 6), isTrue);
    expect(validActivationPassword('a' * 128), isTrue);
    expect(validActivationPassword(' a    '), isTrue);
  });

  test(
    'denied public push never creates a session or prevents activation',
    () async {
      final drafts = MemoryAdmissionsDraftRepository(initial: submittedDraft());
      final api = LifecycleApi();
      final gateway = FakePushGateway(
        permissionState: PushPermission.notDetermined,
        promptResult: PushPermission.denied,
      );
      final c = pushContainer(drafts, api, gateway);
      await c.read(pushControllerProvider.notifier).startGuest();
      expect(api.pushes, isEmpty);
      expect(c.read(pushControllerProvider), PushStatus.denied);
      expect(drafts.draft.history.single.applicationToken, capability);
      expect(c.read(authStateProvider).status, AuthStatus.checkingSession);
    },
  );

  test(
    'public push retry survives restart and rotation increments version',
    () async {
      final drafts = MemoryAdmissionsDraftRepository(initial: submittedDraft());
      final api = LifecycleApi()..failPush = true;
      final gateway = FakePushGateway();
      final first = pushContainer(drafts, api, gateway);
      await first.read(pushControllerProvider.notifier).startGuest();
      final original = Map<String, dynamic>.from(
        drafts.draft.pushSubscription!,
      );
      expect(original['version'], 1);
      expect(
        original['deviceKey'],
        await FakeDeviceIdentity().getOrCreateDeviceKey(),
      );
      api.failPush = false;
      final reopened = pushContainer(drafts, api, FakePushGateway());
      await reopened.read(pushControllerProvider.notifier).startGuest();
      expect(api.pushes[1], original);
      await reopened
          .read(pushControllerProvider.notifier)
          .registerApplication('rotated-token');
      expect(api.pushes.last['version'], 2);
      expect(api.pushes.last['fcmToken'], 'rotated-token');
      expect(api.pushes.last['deviceKey'], original['deviceKey']);
      expect(drafts.draft.pushSubscription?['acknowledged'], isTrue);
      await reopened.read(pushControllerProvider.notifier).disable();
      expect(api.pushes.last['remove'], isTrue);
      expect(api.pushes.last['version'], 3);
      expect(api.pushes.last.containsKey('fcmToken'), isFalse);
    },
  );

  test(
    'account handoff prevents public re-registration after session revocation',
    () async {
      final drafts = MemoryAdmissionsDraftRepository(initial: submittedDraft());
      final api = LifecycleApi();
      final gateway = FakePushGateway();
      final notifications = FakeNotificationsRepository();
      final c = pushContainer(
        drafts,
        api,
        gateway,
        notifications: notifications,
      );
      final push = c.read(pushControllerProvider.notifier);
      await push.startGuest();
      await push.start();
      expect(
        notifications.registered.single.deviceKey,
        api.pushes.single['deviceKey'],
      );
      expect(drafts.draft.pushHandedOff, isTrue);
      expect(drafts.draft.pushSubscription, isNull);
      await push.suspendForSessionEnd();
      expect(gateway.deleteTokenCalls, 0);
      await push.startGuest();
      expect(api.pushes, hasLength(1));
      expect(notifications.removed, isEmpty);
    },
  );

  test(
    'same tag displays once but still permits opening the notification',
    () async {
      final gateway = FakePushGateway();
      final c = pushContainer(
        MemoryAdmissionsDraftRepository(),
        LifecycleApi(),
        gateway,
      );
      await c.read(pushControllerProvider.notifier).startGuest();
      var shown = 0;
      final sub = c.listen(incomingPushProvider, (_, next) {
        if (next != null) shown++;
      });
      addTearDown(sub.close);
      const message = PushMessage(
        title: 'Admission',
        body: 'Update',
        tag: 'opaque-tag',
      );
      gateway.foreground.add(message);
      gateway.foreground.add(message);
      await Future<void>.delayed(Duration.zero);
      expect(shown, 1);
      gateway.opened.add(message);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(notificationNavigationProvider), isNotNull);
    },
  );

  Future<void> mount(
    WidgetTester tester,
    MemoryAdmissionsDraftRepository drafts,
    LifecycleApi api, {
    String? token = capability,
    String locale = 'ru',
    bool dark = false,
    ApplicantAuth? auth,
    Widget? screen,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          admissionsDraftRepositoryProvider.overrideWithValue(drafts),
          mobileAdmissionsRepositoryProvider.overrideWithValue(api),
          authRepositoryProvider.overrideWithValue(auth ?? ApplicantAuth()),
          supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
          applicantSelfProvider.overrideWith((ref) async => []),
          pushGatewayProvider.overrideWithValue(
            FakePushGateway(available: false),
          ),
          notificationsRepositoryProvider.overrideWithValue(
            FakeNotificationsRepository(),
          ),
        ],
        child: MaterialApp(
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: AppLoginRoutes(child: child!),
          ),
          home: screen ?? ActivationScreen(number: 'APP-1', token: token),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enterPassword(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('activation-password')),
      'new-password',
    );
    await tester.enterText(
      find.byKey(const Key('activation-confirmation')),
      'new-password',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('activate-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('activate-account')));
    await tester.pumpAndSettle();
  }

  for (final locale in ['ru', 'kk', 'en']) {
    for (final dark in [false, true]) {
      testWidgets('activation fits 320dp and 200% text: $locale dark=$dark', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await mount(
          tester,
          MemoryAdmissionsDraftRepository(),
          LifecycleApi(),
          locale: locale,
          dark: dark,
        );
        await tester.ensureVisible(find.byKey(const Key('activate-account')));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'lost activation response is not retried after restart and stores no password',
    (tester) async {
      final drafts = MemoryAdmissionsDraftRepository();
      final api = LifecycleApi()
        ..activationFailure = const ApiTransportException(
          kind: ApiTransportFailureKind.timeout,
        );
      await mount(tester, drafts, api);
      await enterPassword(tester);
      expect(api.activations, hasLength(1));
      final stored = jsonEncode(drafts.draft.toJson());
      expect(stored, isNot(contains('new-password')));
      expect(stored, isNot(contains('commission-code')));
      await mount(tester, drafts, api);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('activate-account')))
            .onPressed,
        isNull,
      );
      expect(api.activations, hasLength(1));
    },
  );

  for (final locale in ['ru', 'kk', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        'activation success shows login at 320dp/200%: $locale dark=$dark',
        (tester) async {
          tester.view.physicalSize = const Size(320, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await mount(
            tester,
            MemoryAdmissionsDraftRepository(),
            LifecycleApi(),
            locale: locale,
            dark: dark,
            screen: const ActivationSuccessScreen(
              login: 'backend.generated.applicant.login',
            ),
          );
          expect(
            tester
                .widget<SelectableText>(
                  find.byKey(const Key('activated-login')),
                )
                .data,
            'backend.generated.applicant.login',
          );
          expect(find.textContaining('uts.kuam.kz'), findsOneWidget);
          expect(find.byType(TextFormField), findsNothing);
          await tester.ensureVisible(
            find.byKey(const Key('activation-continue')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('activation-continue')).hitTestable(),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final accountType in ['APPLICANT', 'STUDENT']) {
    testWidgets(
      '$accountType activation copies backend login and continues to login with empty password',
      (tester) async {
        final drafts = MemoryAdmissionsDraftRepository(
          initial: submittedDraft(),
        );
        final api = LifecycleApi()..accountType = accountType;
        final auth = ApplicantAuth();
        String? copied;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String;
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        await mount(tester, drafts, api, auth: auth);
        await enterPassword(tester);
        expect(auth.logins, isEmpty);
        expect(find.text('Аккаунт успешно активирован!'), findsWidgets);
        expect(find.text('new-password'), findsNothing);
        final stored = jsonEncode(drafts.draft.toJson());
        expect(stored, isNot(contains('new-password')));
        expect(stored, isNot(contains('server-login')));
        expect(drafts.draft.history.single.isActivated, isTrue);
        expect(drafts.draft.history.single.applicationToken, isNull);
        expect(drafts.draft.activationAttempts, isEmpty);
        await tester.ensureVisible(
          find.byKey(const Key('copy-activated-login')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('copy-activated-login')));
        await tester.pumpAndSettle();
        expect(copied, 'server-login');
        await tester.ensureVisible(
          find.byKey(const Key('activation-continue')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('activation-continue')));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        final username = tester.widget<TextFormField>(
          find.byKey(const Key('auth-username-field')),
        );
        expect(username.controller!.text, 'server-login');
        final fields = tester.widgetList<TextField>(find.byType(TextField));
        expect(
          fields.where((f) => f.obscureText).single.controller!.text,
          isEmpty,
        );
        expect(auth.logins, isEmpty);
      },
    );
  }

  final request = RequestOptions(path: '/activate', followRedirects: false);
  for (final (name, failure) in [
    (
      'offline',
      ApiTransportException(
        kind: ApiTransportFailureKind.connection,
        source: DioException(
          requestOptions: request,
          type: DioExceptionType.connectionError,
          error: const SocketException('offline'),
        ),
      ),
    ),
    (
      'rate limit',
      const ApiTransportException(
        kind: ApiTransportFailureKind.http,
        statusCode: 429,
      ),
    ),
    (
      'maintenance',
      const ApiTransportException(
        kind: ApiTransportFailureKind.http,
        statusCode: 503,
        responseData: {
          'details': {'code': 'maintenance'},
        },
      ),
    ),
  ]) {
    testWidgets('activation can be repeated after $name', (tester) async {
      final drafts = MemoryAdmissionsDraftRepository();
      final api = LifecycleApi()..activationFailure = failure;
      await mount(tester, drafts, api);
      await enterPassword(tester);
      expect(drafts.draft.activationAttempts, isEmpty);
      expect(find.byType(ActivationSuccessScreen), findsNothing);

      api.activationFailure = null;
      final button = find.byKey(const Key('activate-account'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(api.activations, hasLength(2));
      expect(find.byType(ActivationSuccessScreen), findsOneWidget);
    });
  }

  for (final (name, failure) in [
    (
      'a connection lost after sending',
      ApiTransportException(
        kind: ApiTransportFailureKind.connection,
        source: DioException(
          requestOptions: request,
          type: DioExceptionType.connectionError,
          error: const HttpException('Connection closed'),
        ),
      ),
    ),
    (
      'a gateway 503',
      const ApiTransportException(
        kind: ApiTransportFailureKind.http,
        statusCode: 503,
      ),
    ),
  ]) {
    testWidgets('activation stays blocked after $name', (tester) async {
      final drafts = MemoryAdmissionsDraftRepository();
      final api = LifecycleApi()..activationFailure = failure;
      await mount(tester, drafts, api);
      await enterPassword(tester);
      expect(drafts.draft.activationAttempts, hasLength(1));
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('activate-account')),
      );
      expect(button.onPressed, isNull);
    });
  }

  for (final status in [400, 404]) {
    testWidgets(
      'activation $status leaves commission contact and no uncertain retry marker',
      (tester) async {
        final drafts = MemoryAdmissionsDraftRepository();
        final api = LifecycleApi()
          ..activationFailure = ApiTransportException(
            kind: ApiTransportFailureKind.http,
            statusCode: status,
          );
        await mount(tester, drafts, api);
        await enterPassword(tester);
        expect(drafts.draft.activationAttempts, isEmpty);
        expect(api.activations, hasLength(1));
        expect(find.text('Контакты'), findsWidgets);
      },
    );
  }

  testWidgets(
    'commission activation shows backend login before allowing sign in',
    (tester) async {
      final drafts = MemoryAdmissionsDraftRepository();
      final api = LifecycleApi();
      final auth = ApplicantAuth();
      await mount(tester, drafts, api, token: null, auth: auth);
      final inputs = find.byType(TextFormField);
      await tester.enterText(inputs.at(1), 'commission-code');
      await enterPassword(tester);
      expect(api.activations.single['token'], 'commission-code');
      expect(auth.logins, isEmpty);
      expect(find.byType(ActivationSuccessScreen), findsOneWidget);
      expect(find.byKey(const Key('activated-login')), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(
        jsonEncode(drafts.draft.toJson()),
        isNot(contains('new-password')),
      );
    },
  );

  testWidgets('Applicant inbox hides subscription settings', (tester) async {
    final drafts = MemoryAdmissionsDraftRepository();
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(ApplicantAuth()),
        notificationsRepositoryProvider.overrideWithValue(
          FakeNotificationsRepository(),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c
        .read(authStateProvider.notifier)
        .login('server-login', 'new-password');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const NotificationsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notifications-settings')), findsNothing);
    expect(drafts.draft.history, isEmpty);
  });

  testWidgets(
    'Applicant shell uses only self API, preserves dock and full server details at 320dp',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const programme =
          'Очень длинное название образовательной программы для проверки полного текста в деталях';
      final adapter = fixture.ScriptedAdapter([
        (request, _) async => fixture.envelope(200, {
          'applications': [
            {
              'number': 'SELF-1',
              'programmeName': programme,
              'academicYear': '2026–2027',
              'status': 'enrolled',
              'submittedAt': '2026-12-01T00:00:00Z',
              'updatedAt': '2026-12-14T00:00:00Z',
            },
          ],
        }),
      ]);
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(dio.close);
      final notifications = FakeNotificationsRepository();
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(ApplicantAuth()),
          supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
          apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
          notificationsRepositoryProvider.overrideWithValue(notifications),
          pushGatewayProvider.overrideWithValue(
            FakePushGateway(available: false),
          ),
        ],
      );
      addTearDown(c.dispose);
      await c
          .read(authStateProvider.notifier)
          .login('server-login', 'new-password');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: const AuthenticatedApplicantShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(programme), findsOneWidget);
      await tester.tap(find.text(programme));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text(programme)).maxLines, isNull);
      expect(find.byKey(const ValueKey('applicant-tab-2')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('applicant-tab-2')));
      await tester.tap(find.byKey(const ValueKey('applicant-tab-2')));
      await tester.pumpAndSettle();
      expect(find.byType(SwitchListTile), findsNothing);
      expect(
        tester
            .widget<SelectableText>(
              find.byKey(const Key('applicant-profile-login')),
            )
            .data,
        'server-login',
      );
      expect(adapter.requests.map((r) => r.path).toSet(), {
        '/api/admissions/applicant/me',
      });
      expect(notifications.calls, isNot(contains('getPrefs')));
      expect(notifications.calls, isNot(contains('confirm')));
      expect(tester.takeException(), isNull);
    },
  );
}
