import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/session_cookie_store.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/data/api_auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/login_screen.dart';
import 'package:flutter_application_1/features/auth/presentation/student_home_screen.dart';

const _student = AuthUser(
  userType: 'STUDENT',
  username: 'student-test',
  fullName: 'Test Student',
);
const _staff = AuthUser(userType: 'STAFF', username: 'staff-test');

class _FakeAuthRepository implements AuthRepository {
  bool session = false;
  AuthUser loginResult = _student;
  AuthUser meResult = _student;
  AuthFailure? loginFailure;
  AuthFailure? meFailure;
  AuthFailure? updateFailure;
  AuthProfileUpdate? lastUpdate;
  int updateCalls = 0;
  Completer<AuthUser>? loginCompleter;
  int loginCalls = 0;
  int logoutCalls = 0;
  int clearCalls = 0;

  @override
  Future<void> clearLocalSession() async {
    session = false;
    clearCalls++;
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    if (meFailure case final failure?) throw failure;
    return meResult;
  }

  @override
  Future<bool> hasSession() async => session;

  @override
  Future<AuthUser> login(String username, String password) async {
    loginCalls++;
    if (loginFailure case final failure?) throw failure;
    if (loginCompleter case final completer?) return completer.future;
    session = true;
    return loginResult;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    session = false;
  }

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {
    updateCalls++;
    lastUpdate = update;
    if (updateFailure case final failure?) throw failure;
  }
}

class _ResponseSpec {
  const _ResponseSpec(this.status, this.body, {this.headers = const {}});
  final int status;
  final Object? body;
  final Map<String, List<String>> headers;
}

class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this.responses);
  final List<_ResponseSpec> responses;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = responses.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        ...response.headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ProviderContainer _container(_FakeAuthRepository repository) {
  return ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
}

void main() {
  group('ApiAuthRepository', () {
    test('logs in with confirmed JSON shape and keeps server cookie', () async {
      final client = ApiClient(sessionStore: MemorySessionCookieStore());
      final adapter = _QueueAdapter([
        const _ResponseSpec(
          200,
          {
            'data': {
              'user': {
                'userType': 'STUDENT',
                'username': 'student-test',
                'fullName': 'Test Student',
              },
            },
          },
          headers: {
            'set-cookie': [
              'access_token=server-value; HttpOnly; Secure; SameSite=Lax; Path=/',
            ],
          },
        ),
      ]);
      client.dio.httpClientAdapter = adapter;
      final repository = ApiAuthRepository(client);

      final user = await repository.login(
        'student-test',
        'not-a-real-password',
      );

      expect(user.isStudent, isTrue);
      expect(await repository.hasSession(), isTrue);
      expect(adapter.requests.single.data, {
        'username': 'student-test',
        'password': 'not-a-real-password',
      });
    });

    test('loads /me and sends the cookie received from login', () async {
      final client = ApiClient(sessionStore: MemorySessionCookieStore());
      final adapter = _QueueAdapter([
        const _ResponseSpec(
          200,
          {
            'data': {
              'user': {'userType': 'STUDENT'},
            },
          },
          headers: {
            'set-cookie': ['access_token=session; HttpOnly; Secure; Path=/'],
          },
        ),
        const _ResponseSpec(200, {
          'data': {'userType': 'STUDENT', 'username': 'student-test'},
        }),
      ]);
      client.dio.httpClientAdapter = adapter;
      final repository = ApiAuthRepository(client);
      await repository.login('student-test', 'not-a-real-password');

      final user = await repository.getCurrentUser();

      expect(user.username, 'student-test');
      expect(adapter.requests.last.path, '/api/auth/me');
      expect(
        '${adapter.requests.last.headers['cookie']}',
        contains('access_token'),
      );
    });

    test('maps a rejected login to invalid credentials', () async {
      final client = ApiClient(sessionStore: MemorySessionCookieStore());
      client.dio.httpClientAdapter = _QueueAdapter([
        const _ResponseSpec(401, {'status': 401}),
      ]);
      final repository = ApiAuthRepository(client);

      expect(
        () => repository.login('student-test', 'wrong-password'),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.type,
            'type',
            AuthFailureType.invalidCredentials,
          ),
        ),
      );
    });

    test(
      'PATCHes only supplied profile fields and never confirmPassword',
      () async {
        final client = ApiClient(sessionStore: MemorySessionCookieStore());
        final adapter = _QueueAdapter([
          const _ResponseSpec(200, {'data': {}}),
        ]);
        client.dio.httpClientAdapter = adapter;

        await ApiAuthRepository(client).updateProfile(
          const AuthProfileUpdate(
            phoneNumber: '77001234567',
            currentPassword: 'current-secret',
            newPassword: 'new-secret',
          ),
        );

        expect(adapter.requests.single.method, 'PATCH');
        expect(adapter.requests.single.path, '/api/auth/profile');
        expect(adapter.requests.single.data, {
          'phoneNumber': '77001234567',
          'currentPassword': 'current-secret',
          'newPassword': 'new-secret',
        });
        expect(
          (adapter.requests.single.data as Map<String, dynamic>),
          isNot(contains('confirmPassword')),
        );
      },
    );
  });

  group('AuthController', () {
    test('accepts a student login', () async {
      final repository = _FakeAuthRepository();
      final container = _container(repository);
      addTearDown(container.dispose);
      final user = await container
          .read(authStateProvider.notifier)
          .login('student-test', 'not-a-real-password');

      expect(user, _student);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
    });

    test('rejects another user type and logs out its server session', () async {
      final repository = _FakeAuthRepository()..loginResult = _staff;
      final container = _container(repository);
      addTearDown(container.dispose);
      await container
          .read(authStateProvider.notifier)
          .login('staff-test', 'not-a-real-password');

      expect(container.read(authStateProvider).message, AuthMessage.notStudent);
      expect(repository.logoutCalls, 1);
    });

    test('keeps a network failure distinct from invalid credentials', () async {
      final repository = _FakeAuthRepository()
        ..loginFailure = const AuthFailure(AuthFailureType.connection);
      final container = _container(repository);
      addTearDown(container.dispose);
      await container
          .read(authStateProvider.notifier)
          .login('student-test', 'not-a-real-password');

      expect(container.read(authStateProvider).message, AuthMessage.connection);
    });

    test(
      'blocks a repeated login while the first request is pending',
      () async {
        final repository = _FakeAuthRepository()
          ..loginCompleter = Completer<AuthUser>();
        final container = _container(repository);
        addTearDown(container.dispose);
        final controller = container.read(authStateProvider.notifier);

        final first = controller.login('student-test', 'not-a-real-password');
        final second = await controller.login(
          'student-test',
          'not-a-real-password',
        );
        repository.loginCompleter!.complete(_student);
        await first;

        expect(second, isNull);
        expect(repository.loginCalls, 1);
      },
    );

    test('restores a confirmed student session', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);

      await container.read(authStateProvider.notifier).checkSession();

      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
      expect(container.read(authStateProvider).user, _student);
    });

    test('keeps saved session after a network error during restore', () async {
      final repository = _FakeAuthRepository()
        ..session = true
        ..meFailure = const AuthFailure(AuthFailureType.connection);
      final container = _container(repository);
      addTearDown(container.dispose);

      await container.read(authStateProvider.notifier).checkSession();

      expect(container.read(authStateProvider).message, AuthMessage.connection);
      expect(repository.clearCalls, 0);
      expect(repository.session, isTrue);
    });

    test('clears an expired session reported by /me', () async {
      final repository = _FakeAuthRepository()
        ..session = true
        ..meFailure = const AuthFailure(AuthFailureType.invalidCredentials);
      final container = _container(repository);
      addTearDown(container.dispose);

      await container.read(authStateProvider.notifier).checkSession();

      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(repository.clearCalls, 1);
    });

    test('logout always clears authenticated state', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();

      await container.read(authStateProvider.notifier).logout();

      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(repository.logoutCalls, 1);
    });

    test(
      'updates profile through /me and preserves existing permissions',
      () async {
        final repository = _FakeAuthRepository()
          ..session = true
          ..meResult = const AuthUser(
            userType: 'STUDENT',
            username: 'old-login',
            permissions: ['student.read'],
          );
        final container = _container(repository);
        addTearDown(container.dispose);
        await container.read(authStateProvider.notifier).checkSession();
        repository.meResult = const AuthUser(
          userType: 'STUDENT',
          username: 'new-login',
          phoneNumber: '77001234567',
        );

        final result = await container
            .read(authStateProvider.notifier)
            .updateProfile(const AuthProfileUpdate(username: 'new-login'));

        expect(result.isSuccess, isTrue);
        expect(repository.updateCalls, 1);
        expect(container.read(authStateProvider).user?.username, 'new-login');
        expect(container.read(authStateProvider).user?.permissions, [
          'student.read',
        ]);
      },
    );

    test('categorizes wrong password and occupied username safely', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();
      repository.updateFailure = const AuthFailure(
        AuthFailureType.invalidRequest,
        message: 'Old password is incorrect',
        statusCode: 400,
      );
      final passwordResult = await container
          .read(authStateProvider.notifier)
          .updateProfile(
            const AuthProfileUpdate(
              currentPassword: 'hidden',
              newPassword: 'hidden-new',
            ),
          );
      expect(
        passwordResult.issue,
        AuthProfileUpdateIssue.invalidCurrentPassword,
      );

      repository.updateFailure = const AuthFailure(
        AuthFailureType.invalidRequest,
        message: "Login 'taken' is already taken",
        statusCode: 400,
      );
      final usernameResult = await container
          .read(authStateProvider.notifier)
          .updateProfile(const AuthProfileUpdate(username: 'taken'));
      expect(usernameResult.issue, AuthProfileUpdateIssue.usernameTaken);
    });

    test('does not print profile update secrets', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();
      final printed = <String>[];

      await runZoned(
        () => container
            .read(authStateProvider.notifier)
            .updateProfile(
              const AuthProfileUpdate(
                currentPassword: 'private-current-value',
                newPassword: 'private-new-value',
              ),
            ),
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, message) => printed.add(message),
        ),
      );

      expect(printed.join(), isNot(contains('private-current-value')));
      expect(printed.join(), isNot(contains('private-new-value')));
    });

    test('clears an ended session and permits a later sign-in', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();
      repository.updateFailure = const AuthFailure(
        AuthFailureType.invalidCredentials,
        statusCode: 401,
      );

      final result = await container
          .read(authStateProvider.notifier)
          .updateProfile(const AuthProfileUpdate(username: 'new-login'));

      expect(result.issue, AuthProfileUpdateIssue.sessionEnded);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(repository.clearCalls, 1);

      repository.updateFailure = null;
      final user = await container
          .read(authStateProvider.notifier)
          .login('student-test', 'new-password');
      expect(user, isNotNull);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
    });

    testWidgets('protected screen redirects an unauthenticated user', (
      tester,
    ) async {
      final repository = _FakeAuthRepository();
      final container = _container(repository);
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            routes: {'/student-login': (_) => const LoginScreen()},
            home: const StudentHomeScreen(),
          ),
        ),
      );

      await container.read(authStateProvider.notifier).checkSession();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(StudentHomeScreen), findsNothing);
    });
  });

  group('secure session restoration contract', () {
    test('restores a non-expired cookie into a new ApiClient', () async {
      final store = MemorySessionCookieStore();
      await store.write([
        Cookie('access_token', 'opaque-test-value')
          ..path = '/'
          ..secure = true
          ..httpOnly = true
          ..expires = DateTime.now().add(const Duration(hours: 1)),
      ]);

      final client = ApiClient(sessionStore: store);

      expect(await client.hasSessionCookie(), isTrue);
    });

    test('does not restore an expired cookie', () async {
      final store = MemorySessionCookieStore();
      await store.write([
        Cookie('access_token', 'expired-test-value')
          ..expires = DateTime.now().subtract(const Duration(minutes: 1)),
      ]);

      final client = ApiClient(sessionStore: store);

      expect(await client.hasSessionCookie(), isFalse);
    });
  });
}
