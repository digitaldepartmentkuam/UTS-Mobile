import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/admissions/account/application/applicant_account_controller.dart';
import 'package:flutter_application_1/features/admissions/account/data/api_applicant_account_repository.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/applicant_signup_screen.dart';
import 'package:flutter_application_1/features/admissions/content/application/public_content_providers.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';
import 'package:flutter_application_1/features/admissions/presentation/admissions_home_screen.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizes an 11-digit phone that starts with 8', () {
    expect(normalizeApplicantPhone('+7 (701) 123-45-67'), '77011234567');
    expect(normalizeApplicantPhone('8 701 123 45 67'), '77011234567');
  });

  test(
    'registration posts the account fields and does not keep the password',
    () async {
      SharedPreferences.setMockInitialValues({});
      final adapter = _QueueAdapter([
        _Response(200, {
          'success': true,
          'status': 200,
          'data': {
            'username': '77011234567',
            'applicantID_Enc': 'enc-applicant',
            'authDetailsID_Enc': 'enc-auth',
          },
        }),
      ]);
      final repository = _repository(adapter);

      final account = await repository.register(
        const ApplicantRegistration(
          firstName: 'Иван',
          lastName: 'Иванов',
          middleName: 'Иванович',
          phone: '8 701 123 45 67',
          email: 'ivan@example.com',
          password: 'secret-password',
        ),
      );
      await repository.save(account);

      final request = adapter.requests.single;
      expect(request.uri.path, '/api/auth/applicant/register');
      expect(request.extra[sessionPolicyExtraKey], SessionRequestPolicy.public);
      final body = request.data as Map<String, dynamic>;
      expect(body['firstName'], 'Иван');
      expect(body['phone'], '8 701 123 45 67');
      expect(body['password'], 'secret-password');
      expect(account.phone, '77011234567');
      expect(account.applicantIdEnc, 'enc-applicant');
      final stored = jsonDecode(
        (await SharedPreferences.getInstance()).getString(
          ApiApplicantAccountRepository.storageKey,
        )!,
      );
      expect(jsonEncode(stored), isNot(contains('secret-password')));
      expect(await repository.read(), isNotNull);
    },
  );

  test('a duplicate phone is explained without the server sentence', () async {
    final repository = _repository(
      _QueueAdapter([
        _Response(400, {
          'success': false,
          'status': 400,
          'message': 'An account with this phone already exists.',
        }),
      ]),
    );

    await expectLater(
      repository.register(
        const ApplicantRegistration(
          firstName: 'Иван',
          lastName: 'Иванов',
          phone: '77011234567',
          email: 'ivan@example.com',
          password: 'secret-password',
        ),
      ),
      throwsA(
        isA<ApplicantRegisterException>().having(
          (error) => error.reason,
          'reason',
          ApplicantRegistrationFailure.duplicatePhone,
        ),
      ),
    );
  });

  testWidgets('login screen opens admissions without registration', (
    tester,
  ) async {
    final auth = _FakeAuthRepository();
    final accounts = _MemoryApplicantRepository();
    await tester.pumpWidget(_app(auth: auth, accounts: accounts));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth-applicant-button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('auth-applicant-button')));
    await tester.pumpAndSettle();

    expect(find.byType(AdmissionsHomeScreen), findsOneWidget);
    expect(find.byType(ApplicantSignupScreen), findsNothing);
    expect(accounts.registerCalls, 0);
  });

  testWidgets('empty applicant form does not create an account', (
    tester,
  ) async {
    final accounts = _MemoryApplicantRepository();
    await tester.pumpWidget(
      _scope(
        accounts: accounts,
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ApplicantSignupScreen(),
        ),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('applicant-submit')));
    await tester.tap(find.byKey(const Key('applicant-submit')));
    await tester.pump();

    expect(accounts.registerCalls, 0);
    expect(
      find.text(
        AppLocalizations.of(tester.element(find.byType(ApplicantSignupScreen)))!
            .admissionDraftRequired,
      ),
      findsWidgets,
    );
  });

  testWidgets('registration is paused and never calls the repository', (
    tester,
  ) async {
    final accounts = _MemoryApplicantRepository();
    await tester.pumpWidget(
      _scope(
        accounts: accounts,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ApplicantSignupScreen(),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('applicant-last-name')),
      'Иванов',
    );
    await tester.enterText(
      find.byKey(const Key('applicant-first-name')),
      'Иван',
    );
    await tester.enterText(
      find.byKey(const Key('applicant-phone')),
      '87011234567',
    );
    await tester.enterText(
      find.byKey(const Key('applicant-email')),
      'ivan@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('applicant-password')),
      'secret',
    );
    await tester.ensureVisible(find.byKey(const Key('applicant-submit')));
    await tester.tap(find.byKey(const Key('applicant-submit')));
    await tester.pumpAndSettle();

    expect(accounts.registerCalls, 0);
    expect(accounts.last, isNull);
    final context = tester.element(find.byType(ApplicantSignupScreen));
    expect(
      find.text(AppLocalizations.of(context)!.applicantServerError),
      findsOneWidget,
    );
    expect(find.byType(ApplicantSignupScreen), findsOneWidget);
  });
}

Widget _app({
  required _FakeAuthRepository auth,
  required ApplicantAccountRepository accounts,
}) {
  return _scope(
    auth: auth,
    accounts: accounts,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const LoginScreen(),
    ),
  );
}

Widget _scope({
  _FakeAuthRepository? auth,
  required ApplicantAccountRepository accounts,
  required Widget child,
}) {
  return ProviderScope(
    overrides: [
      if (auth != null) authRepositoryProvider.overrideWithValue(auth),
      applicantAccountRepositoryProvider.overrideWithValue(accounts),
      publicContentRepositoryProvider.overrideWithValue(_NoCarousel()),
    ],
    child: child,
  );
}

class _NoCarousel implements PublicContentRepository {
  @override
  Future<List<PublicContentItem>> carousel({required String language}) async =>
      const [];
}

class _MemoryApplicantRepository implements ApplicantAccountRepository {
  ApplicantAccount? stored;
  ApplicantRegistration? last;
  var registerCalls = 0;

  @override
  Future<ApplicantAccount?> read() async => stored;

  @override
  Future<ApplicantAccount> register(ApplicantRegistration registration) async {
    registerCalls++;
    last = registration;
    final account = ApplicantAccount(
      username: '77011234567',
      firstName: registration.firstName,
      lastName: registration.lastName,
      middleName: registration.middleName,
      phone: '77011234567',
      email: registration.email,
    );
    stored = account;
    return account;
  }

  @override
  Future<void> save(ApplicantAccount account) async {
    stored = account;
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<void> clearLocalSession() async {}

  @override
  Future<AuthUser> getCurrentUser() =>
      throw UnimplementedError('not used in this test');

  @override
  Future<AuthUser?> restoreSession() async => null;

  @override
  Future<List<MobileSession>> getMobileSessions() async => const [];

  @override
  Future<void> revokeMobileSession(String sessionIdEnc) async {}

  @override
  Future<void> logoutAll(String currentPassword) async {}

  @override
  Future<void> logoutOthers(String currentPassword) async {}

  @override
  Future<AuthUser> login(String username, String password) =>
      throw UnimplementedError('not used in this test');

  @override
  Future<void> logout() async {}

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {}
}

class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this._responses);

  final List<_Response> _responses;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = _responses.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Response {
  const _Response(this.status, this.body);
  final int status;
  final Object body;
}

ApiApplicantAccountRepository _repository(HttpClientAdapter adapter) {
  final dio = Dio();
  dio.httpClientAdapter = adapter;
  return ApiApplicantAccountRepository(ApiHandler(dio));
}
