import 'package:flutter_application_1/features/auth/data/auth_dto.dart';
import 'package:flutter_application_1/features/auth/application/mobile_sessions_controller.dart';

import 'helpers/http.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/data/api_auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/auth/presentation/student_home_screen.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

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
  int meCalls = 0;
  Completer<AuthUser>? meCompleter;
  Completer<AuthUser>? loginCompleter;
  int loginCalls = 0;
  int logoutCalls = 0;
  int clearCalls = 0;
  Object? clearFailure;
  int sessionActionCalls = 0;
  Completer<void>? sessionActionCompleter;

  @override
  Future<void> clearLocalSession() async {
    clearCalls++;
    if (clearFailure case final failure?) throw failure;
    session = false;
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    meCalls++;
    if (meFailure case final failure?) throw failure;
    if (meCompleter case final completer?) return completer.future;
    return meResult;
  }

  @override
  Future<AuthUser?> restoreSession() async =>
      session ? await getCurrentUser() : null;

  @override
  Future<List<MobileSession>> getMobileSessions() async => const [];
  @override
  Future<void> revokeMobileSession(String sessionIdEnc) async =>
      _sessionAction();
  @override
  Future<void> logoutAll(String currentPassword) async => _sessionAction();
  @override
  Future<void> logoutOthers(String currentPassword) async => _sessionAction();

  Future<void> _sessionAction() async {
    sessionActionCalls++;
    await sessionActionCompleter?.future;
  }

  @override
  Future<AuthUser> login(String username, String password) async {
    loginCalls++;

    if (loginFailure case final failure?) throw failure;
    if (loginCompleter case final completer?) return completer.future;

    session = true;

    if (!loginResult.isStudent) return loginResult;

    try {
      return await getCurrentUser();
    } on AuthFailure catch (failure) {
      throw AuthLoginProfileSyncFailure(failure);
    }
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

class _TestDeviceInfo implements MobileDeviceInfoService {
  @override
  Future<MobileDeviceInfo> read() async => const MobileDeviceInfo(
    clientType: 'Android',
    deviceModel: 'test-device',
    osVersion: 'test-os',
    appVersion: '1.0.0',
  );
}

ApiAuthRepository _repository(ApiClient client) =>
    ApiAuthRepository(client, MemoryDeviceIdentityService(), _TestDeviceInfo());

// Separate transport for refresh: never contact a real backend in tests.
ApiClient _client({
  TokenStore? tokenStore,
  SessionCoordinator? coordinator,
  List<JsonReply>? refreshResponses,
}) {
  final refreshDio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  refreshDio.httpClientAdapter = JsonQueueAdapter(refreshResponses ?? []);
  final client = ApiClient(
    tokenStore: tokenStore ?? MemoryTokenStore(),
    coordinator: coordinator,
    refreshDio: refreshDio,
  );
  addTearDown(client.dispose);
  return client;
}

const _tokens = JsonReply(200, {
  'success': true,
  'data': {
    'accessToken': 'test-access',
    'refreshToken': 'test-refresh',
    'accessExpiresAt': '2099-01-01T00:00:00Z',
    'refreshExpiresAt': '2099-02-01T00:00:00Z',
    'tokenType': 'Bearer',
  },
});
const _me = JsonReply(200, {
  'success': true,
  'data': {
    'userType': 'STUDENT',
    'username': 'student-test',
    'name': 'Test Student',
  },
});

class _DeferredAdapter implements HttpClientAdapter {
  final response = Completer<ResponseBody>();
  final started = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    if (!started.isCompleted) started.complete();
    return response.future;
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
  test(
    'Applicant logs in and restores through the existing session coordinator',
    () async {
      const applicant = AuthUser(userType: 'APPLICANT', username: 'applicant');
      final repository = _FakeAuthRepository()
        ..loginResult = applicant
        ..meResult = applicant;
      final container = _container(repository);
      addTearDown(container.dispose);
      final auth = container.read(authStateProvider.notifier);
      expect((await auth.login('applicant', 'secret'))?.isApplicant, isTrue);
      expect(repository.logoutCalls, 0);
      await auth.checkSession();
      expect(container.read(authStateProvider).user?.isApplicant, isTrue);
    },
  );

  test(
    'enrollment without push requires another login before Student access',
    () async {
      const applicant = AuthUser(userType: 'APPLICANT', username: 'same-login');
      final repository = _FakeAuthRepository()
        ..loginResult = applicant
        ..meResult = applicant;
      final container = _container(repository);
      addTearDown(container.dispose);
      final auth = container.read(authStateProvider.notifier);
      await auth.login('same-login', 'same-password');
      repository.meResult = const AuthUser(
        userType: 'STUDENT',
        username: 'same-login',
      );
      expect(await auth.refreshCurrentUser(), isNull);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(
        container.read(authStateProvider).message,
        AuthMessage.sessionExpired,
      );
      expect(repository.logoutCalls, 0);
      repository.loginResult = repository.meResult;
      expect(
        (await auth.login('same-login', 'same-password'))?.isStudent,
        isTrue,
      );
    },
  );

  test(
    'activation_required is retained as an actionable login refusal',
    () async {
      final repository = _FakeAuthRepository()
        ..loginFailure = const AuthFailure(AuthFailureType.activationRequired);
      final container = _container(repository);
      addTearDown(container.dispose);
      await container
          .read(authStateProvider.notifier)
          .login('pending', 'default');
      expect(
        container.read(authStateProvider).message,
        AuthMessage.activationRequired,
      );
      expect(repository.meCalls, 0);
    },
  );
  test(
    'failed login does not clear a saved pair or hang on storage cleanup',
    () async {
      final repository = _FakeAuthRepository()
        ..session = true
        ..clearFailure = StateError('cleanup unavailable')
        ..loginFailure = const AuthFailure(AuthFailureType.connection);
      final container = _container(repository);
      addTearDown(container.dispose);
      final auth = container.read(authStateProvider.notifier);
      expect(await auth.login('other-student', 'synthetic-password'), isNull);
      expect(container.read(authStateProvider).status, AuthStatus.error);
      expect(repository.session, isTrue);
      expect(repository.clearCalls, 0);
    },
  );

  test('rejected login leaves the saved student session restorable', () async {
    final store = MemoryTokenStore();
    final pair = TokenRecord.fromResponse(_tokens.body as Map<String, dynamic>);
    await store.writeRecord(pair);
    final client = _client(tokenStore: store);
    final adapter = JsonQueueAdapter([
      const JsonReply(401, {
        'details': {'code': 'invalid_credentials'},
      }),
      _me,
    ]);
    client.dio.httpClientAdapter = adapter;
    final repository = _repository(client);
    await expectLater(
      repository.login('other-student', 'invalid'),
      throwsA(
        isA<AuthFailure>().having(
          (failure) => failure.type,
          'type',
          AuthFailureType.invalidCredentials,
        ),
      ),
    );
    expect((await store.readRecord())!.loginPending, isFalse);
    expect(await store.readRefreshToken(), pair.refreshToken);
    expect((await repository.restoreSession())!.username, 'student-test');
    expect(adapter.requests.map((r) => r.path), [
      '/api/auth/mobile/login',
      '/api/auth/me',
    ]);
  });

  test('ambiguous login preserves tokens and prevents restoring the previous account', () async {
    final store = MemoryTokenStore();
    final pair = TokenRecord.fromResponse(_tokens.body as Map<String, dynamic>);
    await store.writeRecord(pair);
    final client = _client(tokenStore: store);
    client.dio.httpClientAdapter = OfflineJsonQueueAdapter([]);
    await expectLater(
      _repository(client).login('other-student', 'synthetic-password'),
      throwsA(isA<AuthFailure>()),
    );
    expect(await store.readRefreshToken(), pair.refreshToken);
    expect((await store.readRecord())!.loginPending, isTrue);
    final reloaded = _client(tokenStore: store);
    final requests = JsonQueueAdapter([]);
    reloaded.dio.httpClientAdapter = requests;
    await expectLater(
      _repository(reloaded).restoreSession(),
      throwsA(
        isA<AuthFailure>().having(
          (failure) => failure.type,
          'type',
          AuthFailureType.loginUncertain,
        ),
      ),
    );
    expect(requests.requests, isEmpty);
  });

  test('DeviceKey survives logout, provider recreation and failed network operations', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    SecureTokenStore.debugResetProcessBarrier();
    addTearDown(SecureTokenStore.debugResetProcessBarrier);
    final store = SecureTokenStore();
    final firstScope = ProviderContainer();
    final firstClient = _client(
      tokenStore: store,
      coordinator: SessionCoordinator(),
    );
    final first = ApiAuthRepository(
      firstClient,
      firstScope.read(deviceIdentityProvider),
      _TestDeviceInfo(),
    );
    final firstRequests = JsonQueueAdapter([
      _tokens,
      _me,
      const JsonReply(200, {'success': true}),
    ]);
    firstClient.dio.httpClientAdapter = firstRequests;
    await first.login('student-test', 'synthetic-password');
    final key = (firstRequests.requests.first.data as Map)['deviceKey'];
    await first.logout();
    expect(await store.readRecord(), isNull);
    firstScope.dispose();

    final secondScope = ProviderContainer();
    addTearDown(secondScope.dispose);
    final identity = secondScope.read(deviceIdentityProvider);
    final secondClient = _client(
      tokenStore: store,
      coordinator: SessionCoordinator(),
    );
    final second = ApiAuthRepository(secondClient, identity, _TestDeviceInfo());
    final offline = OfflineJsonQueueAdapter([_tokens, _me]);
    secondClient.dio.httpClientAdapter = offline;
    await expectLater(
      second.login('student-test', 'synthetic-password'),
      throwsA(isA<AuthFailure>()),
    );
    offline.offline = false;
    await second.login('student-test', 'synthetic-password');
    offline.offline = true;
    await expectLater(second.restoreSession(), throwsA(isA<AuthFailure>()));
    final logins = offline.requests.where(
      (r) => r.path == '/api/auth/mobile/login',
    );
    expect(logins.map((r) => (r.data as Map)['deviceKey']), [key, key]);
    expect(await identity.getOrCreateDeviceKey(), key);
  });
  test('profile JSON accepts numbers and bool-like flags', () {
    final user = authUserFromJson({
      'userType': 'STUDENT',
      'year': 2,
      'courseName': 'ИВТ',
      'hasScholarship': 1,
      'scholarshipTypeName': false,
      'email': 12,
    });

    expect(user.year, '2');
    expect(user.courseName, 'ИВТ');
    expect(user.hasScholarship, isTrue);
    expect(user.scholarshipTypeName, isNull);
    expect(user.email, '12');
  });

  group('session generations', () {
    test('session check after logout uses the new client generation', () async {
      final store = MemoryTokenStore();
      final adapter = JsonQueueAdapter([
        _tokens,
        _me,
        const JsonReply(200, {'success': true}),
      ]);
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(store),
          deviceIdentityProvider.overrideWithValue(
            MemoryDeviceIdentityService(),
          ),
          mobileDeviceInfoProvider.overrideWithValue(_TestDeviceInfo()),
          dioProvider.overrideWith((ref) {
            final dio = ref.watch(apiClientProvider).dio;
            dio.httpClientAdapter = adapter;
            return dio;
          }),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);

      expect(await controller.login('student-test', 'secret'), isNotNull);
      await controller.logout();
      await controller.checkSession();

      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(await store.readRecord(), isNull);
      expect(adapter.requests.map((request) => request.path), [
        '/api/auth/mobile/login',
        '/api/auth/me',
        '/api/auth/mobile/logout',
      ]);
    });

    test('login 401 does not publish a global expiration event', () async {
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final client = _client(
        tokenStore: MemoryTokenStore(),
        coordinator: coordinator,
      );
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(401, {'status': 401}),
      ]);
      var expirationCount = 0;
      final subscription = coordinator.expiredSessions.listen(
        (_) => expirationCount++,
      );
      addTearDown(subscription.cancel);

      await expectLater(
        _repository(client).login('student-test', 'wrong-password'),
        throwsA(isA<AuthFailure>()),
      );

      expect(expirationCount, 0);
    });

    test('parallel protected 401 responses publish one expiration', () async {
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final client = _client(
        tokenStore: MemoryTokenStore(),
        refreshResponses: [
          const JsonReply(401, {
            'details': {'code': 'refresh_invalid'},
          }),
        ],
        coordinator: coordinator,
      );
      await client.acceptTokens(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
      );
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(401, {'status': 401}),
        const JsonReply(401, {'status': 401}),
      ]);
      final events = <SessionExpiredEvent>[];
      final subscription = coordinator.expiredSessions.listen(events.add);
      addTearDown(subscription.cancel);
      Future<void> ignoreFailure(Future<Object?> request) async {
        try {
          await request;
        } catch (_) {}
      }

      await Future.wait([
        ignoreFailure(
          client.dio.get<void>('/first', options: protectedSessionOptions),
        ),
        ignoreFailure(
          client.dio.get<void>('/second', options: protectedSessionOptions),
        ),
      ]);

      expect(events, hasLength(1));
      expect(events.single.generation, coordinator.generation);
    });

    test(
      'protected POST, PATCH and DELETE publish expiration events',
      () async {
        for (final method in ['POST', 'PATCH', 'DELETE']) {
          final coordinator = SessionCoordinator();
          final client = _client(
            tokenStore: MemoryTokenStore(),
            refreshResponses: [
              const JsonReply(401, {
                'details': {'code': 'session_ended'},
              }),
            ],
            coordinator: coordinator,
          );
          await client.acceptTokens(
            accessToken: 'old-access',
            refreshToken: 'old-refresh',
          );
          client.dio.httpClientAdapter = JsonQueueAdapter([
            const JsonReply(401, {'status': 401}),
          ]);
          final events = <SessionExpiredEvent>[];
          final subscription = coordinator.expiredSessions.listen(events.add);

          try {
            await client.dio.request<void>(
              '/protected',
              options: Options(
                method: method,
                extra: const {
                  sessionPolicyExtraKey: SessionRequestPolicy.protected,
                },
              ),
            );
          } catch (_) {}

          expect(events, hasLength(1), reason: method);
          await subscription.cancel();
          await coordinator.dispose();
        }
      },
    );

    test('protected HTTP 403 does not expire the session', () async {
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final client = _client(
        tokenStore: MemoryTokenStore(),
        coordinator: coordinator,
      );
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(403, {'status': 403}),
      ]);
      final events = <SessionExpiredEvent>[];
      final subscription = coordinator.expiredSessions.listen(events.add);
      addTearDown(subscription.cancel);

      try {
        await client.dio.get<void>(
          '/protected',
          options: protectedSessionOptions,
        );
      } catch (_) {}

      expect(events, isEmpty);
      expect(coordinator.generation, 0);
    });

    test('a stale successful response is rejected after logout', () async {
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final store = MemoryTokenStore();
      final client = _client(tokenStore: store, coordinator: coordinator);
      final adapter = _DeferredAdapter();
      client.dio.httpClientAdapter = adapter;

      final oldRequest = client.dio.get<void>(
        '/old-request',
        options: protectedSessionOptions,
      );
      await adapter.started.future;
      await client.clearSession();
      adapter.response.complete(
        ResponseBody.fromString(
          '{}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );

      await expectLater(
        oldRequest,
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      expect(await store.readRefreshToken(), isNull);
    });

    test('a stale 401 cannot expire the next generation', () async {
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final oldClient = _client(
        tokenStore: MemoryTokenStore(),
        coordinator: coordinator,
      );
      final adapter = _DeferredAdapter();
      oldClient.dio.httpClientAdapter = adapter;
      final events = <SessionExpiredEvent>[];
      final subscription = coordinator.expiredSessions.listen(events.add);
      addTearDown(subscription.cancel);

      final oldRequest = oldClient.dio.get<void>(
        '/old-request',
        options: protectedSessionOptions,
      );
      await adapter.started.future;
      await oldClient.clearSession();
      final newClient = _client(
        tokenStore: MemoryTokenStore(),
        coordinator: coordinator,
      );
      expect(newClient.generation, 1);
      adapter.response.complete(
        ResponseBody.fromString(
          '{}',
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );

      await expectLater(oldRequest, throwsA(isA<DioException>()));
      expect(events, isEmpty);
      expect(coordinator.generation, 1);
    });

    test(
      'serializes storage and fences operations from an old generation',
      () async {
        final coordinator = SessionCoordinator();
        addTearDown(coordinator.dispose);
        final gate = Completer<void>();
        final operations = <String>[];

        final oldWrite = coordinator.runStorage<void>(0, () async {
          operations.add('old-write-start');
          await gate.future;
          operations.add('old-write-end');
        });
        await Future<void>.delayed(Duration.zero);
        final nextGeneration = coordinator.advance(0)!;
        final clear = coordinator.runStorage<void>(nextGeneration, () async {
          operations.add('clear');
        });
        final staleWrite = coordinator.runStorage<void>(0, () async {
          operations.add('stale-write');
        });
        gate.complete();

        await Future.wait([oldWrite, clear, staleWrite]);
        expect(operations, ['old-write-start', 'old-write-end', 'clear']);
      },
    );
  });

  group('ApiAuthRepository', () {
    test(
      'real login and refresh transports never print credentials or tokens',
      () async {
        final client = _client(refreshResponses: [_tokens]);
        client.dio.httpClientAdapter = JsonQueueAdapter([_tokens, _me]);
        final printed = <String>[];
        await runZoned(
          () async {
            await _repository(client)
                .login('student-test', 'private-login-secret');
            await client.refreshAccessToken();
          },
          zoneSpecification: ZoneSpecification(
            print: (_, _, _, line) => printed.add(line),
          ),
        );
        for (final secret in [
          'private-login-secret',
          'test-refresh',
          'test-access',
        ]) {
          expect(printed.join(), isNot(contains(secret)));
        }
      },
    );

    test('429 uses maximum header/body delay without retrying login', () async {
      final client = _client();
      final adapter = JsonQueueAdapter([
        const JsonReply(
          429,
          {
            'details': {'code': 'too_many_attempts', 'retryAfter': 3},
          },
          headers: {
            'retry-after': ['9'],
          },
        ),
      ]);
      client.dio.httpClientAdapter = adapter;
      await expectLater(
        _repository(client).login('user', 'secret'),
        throwsA(isA<AuthFailure>().having((f) => f.retryAfter, 'delay', 9)),
      );
      expect(adapter.requests, hasLength(1));
    });

    test(
      'all endpoint-specific codes map without server-message matching',
      () async {
        final expected = {
          'credentials_required': AuthFailureType.invalidRequest,
          'invalid_credentials': AuthFailureType.invalidCredentials,
          'client_invalid': AuthFailureType.clientInvalid,
          'password_change_required': AuthFailureType.passwordChangeRequired,
          'too_many_attempts': AuthFailureType.rateLimited,
          'mobile_signin_unavailable': AuthFailureType.mobileSignInUnavailable,
          'refresh_invalid': AuthFailureType.invalidRequest,
          'session_ended': AuthFailureType.invalidRequest,
          'refresh_superseded': AuthFailureType.refreshSuperseded,
          'password_wrong': AuthFailureType.passwordWrong,
          'bad_id': AuthFailureType.badSessionId,
          'not_found': AuthFailureType.sessionNotFound,
          'account_not_found': AuthFailureType.accountNotFound,
          'sign_in': AuthFailureType.unconfirmedSession,
          'not_for_app': AuthFailureType.forbidden,
          'error': AuthFailureType.server,
        };
        for (final entry in expected.entries) {
          final client = _client();
          client.dio.httpClientAdapter = JsonQueueAdapter([
            JsonReply(400, {
              'details': {'code': entry.key},
              'message': 'arbitrary text',
            }),
          ]);
          await expectLater(
            _repository(client).getCurrentUser(),
            throwsA(
              isA<AuthFailure>().having((f) => f.type, entry.key, entry.value),
            ),
          );
        }
      },
    );

    test('sessions use the exact server DTO and action bodies', () async {
      final client = _client();
      final adapter = JsonQueueAdapter([
        const JsonReply(200, {
          'success': true,
          'data': [
            {
              'sessionID_Enc': 'opaque/id',
              'deviceModel': 'Pixel',
              'clientType': 'Android',
              'isCurrent': false,
              'lastActiveAt': '2026-12-02T10:15:30Z',
            },
          ],
        }),
        const JsonReply(200, {'success': true, 'data': null}),
        const JsonReply(200, {'success': true, 'data': 2}),
        const JsonReply(200, {'success': true, 'data': 3}),
      ]);
      client.dio.httpClientAdapter = adapter;
      final repository = _repository(client);
      final sessions = await repository.getMobileSessions();
      expect(sessions.single.id, 'opaque/id');
      expect(sessions.single.lastSeenAt, DateTime.utc(2026, 12, 2, 10, 15, 30));
      await repository.revokeMobileSession('opaque/id');
      await repository.logoutOthers('secret');
      await repository.logoutAll('secret');
      expect(adapter.requests[1].path, '/api/auth/mobile/sessions/revoke');
      expect(adapter.requests[1].method, 'POST');
      expect(adapter.requests[1].data, {'sessionIdEnc': 'opaque/id'});
      expect(adapter.requests[2].data, {'password': 'secret'});
      expect(adapter.requests[3].data, {'password': 'secret'});
    });

    test('rejects a malformed successful profile envelope', () async {
      final client = _client();
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(200, {
          'data': {'userType': 'STUDENT'},
        }),
      ]);
      await expectLater(
        _repository(client).getCurrentUser(),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.type,
            'type',
            AuthFailureType.invalidResponse,
          ),
        ),
      );
    });

    test('mobile login stores tokens and loads profile once', () async {
      final store = MemoryTokenStore();
      final client = _client(tokenStore: store);
      final adapter = JsonQueueAdapter([_tokens, _me]);
      client.dio.httpClientAdapter = adapter;
      final user = await _repository(client)
          .login('student-test', 'test-password');
      expect(user.isStudent, isTrue);
      expect(user.fullName, 'Test Student');
      expect(await store.readRefreshToken(), 'test-refresh');
      expect(client.hasAccessToken, isTrue);
      expect(adapter.requests.map((r) => r.path), [
        '/api/auth/mobile/login',
        '/api/auth/me',
      ]);
      expect(
        adapter.requests.first.data,
        containsPair('username', 'student-test'),
      );
      expect(
        adapter.requests.first.data,
        containsPair('password', 'test-password'),
      );
      expect(
        adapter.requests.first.data,
        containsPair('clientType', 'Android'),
      );
      expect(
        (adapter.requests.first.data as Map)['deviceKey'],
        matches(r'^[A-Za-z0-9_-]{43}$'),
      );
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer test-access',
      );
    });

    test('subsequent profile requests send bearer token', () async {
      final client = _client();
      final adapter = JsonQueueAdapter([_tokens, _me, _me]);
      client.dio.httpClientAdapter = adapter;
      final repository = _repository(client);
      await repository.login('student-test', 'test-password');
      expect((await repository.getCurrentUser()).username, 'student-test');
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer test-access',
      );
    });

    test('maps a rejected login to invalid credentials', () async {
      final client = _client(tokenStore: MemoryTokenStore());
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(401, {'status': 401}),
      ]);
      final repository = _repository(client);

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

    test('maps a rejected /me request to an expired session', () async {
      final client = _client(
        tokenStore: MemoryTokenStore(),
        refreshResponses: [
          const JsonReply(401, {
            'details': {'code': 'refresh_invalid'},
          }),
        ],
      );
      await client.acceptTokens(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
      );
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(401, {'status': 401}),
      ]);

      expect(
        _repository(client).getCurrentUser,
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.type,
            'type',
            AuthFailureType.sessionExpired,
          ),
        ),
      );
    });

    test('maps a rejected profile PATCH to an expired session', () async {
      final client = _client(
        tokenStore: MemoryTokenStore(),
        refreshResponses: [
          const JsonReply(401, {
            'details': {'code': 'session_ended'},
          }),
        ],
      );
      await client.acceptTokens(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
      );
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(401, {'status': 401}),
      ]);

      expect(
        () =>
            _repository(client)
                .updateProfile(const AuthProfileUpdate(username: 'new-login')),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.type,
            'type',
            AuthFailureType.sessionExpired,
          ),
        ),
      );
    });

    test('treats logout 401 as a completed local logout', () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('expired-session');
      final client = _client(
        tokenStore: store,
        refreshResponses: [
          const JsonReply(401, {
            'details': {'code': 'refresh_invalid'},
          }),
        ],
      );
      client.dio.httpClientAdapter = JsonQueueAdapter([
        const JsonReply(401, {'status': 401}),
      ]);
      final repository = _repository(client);
      expect(await client.hasRefreshToken(), isTrue);

      await repository.logout();

      expect(await client.hasRefreshToken(), isFalse);
      expect(await store.readRefreshToken(), isNull);
    });

    test(
      'keeps HTTP 403 forbidden for login and authenticated calls',
      () async {
        final client = _client(tokenStore: MemoryTokenStore());
        client.dio.httpClientAdapter = JsonQueueAdapter([
          const JsonReply(403, {'status': 403}),
          const JsonReply(403, {'status': 403}),
        ]);
        final repository = _repository(client);

        await expectLater(
          repository.login('student-test', 'not-a-real-password'),
          throwsA(
            isA<AuthFailure>().having(
              (failure) => failure.type,
              'type',
              AuthFailureType.forbidden,
            ),
          ),
        );
        await expectLater(
          repository.getCurrentUser(),
          throwsA(
            isA<AuthFailure>().having(
              (failure) => failure.type,
              'type',
              AuthFailureType.forbidden,
            ),
          ),
        );
      },
    );

    test(
      'PATCHes only supplied profile fields and never confirmPassword',
      () async {
        final client = _client(tokenStore: MemoryTokenStore());
        final adapter = JsonQueueAdapter([_me]);
        client.dio.httpClientAdapter = adapter;

        await _repository(client).updateProfile(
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
    test('latest profile read wins within the same generation, including stale errors', () async {
      for (final staleError in [false, true]) {
        final repository = _FakeAuthRepository()..session = true;
        final container = _container(repository);
        final controller = container.read(authStateProvider.notifier);
        await controller.checkSession();
        final older = Completer<AuthUser>();
        final newer = Completer<AuthUser>();
        repository.meCompleter = older;
        final first = controller.refreshCurrentUser();
        repository.meCompleter = newer;
        final second = controller.refreshCurrentUser();
        newer.complete(const AuthUser(userType: 'STUDENT', username: 'newest'));
        await second;
        if (staleError) {
          older.completeError(
            const AuthFailure(AuthFailureType.sessionExpired),
          );
        } else {
          older.complete(
            const AuthUser(userType: 'STUDENT', username: 'older'),
          );
        }
        await first;
        expect(container.read(authStateProvider).user?.username, 'newest');
        expect(repository.clearCalls, 0);
        container.dispose();
      }
    });

    test(
      'profile PATCH synchronization supersedes an older refreshCurrentUser',
      () async {
        final repository = _FakeAuthRepository()..session = true;
        final container = _container(repository);
        addTearDown(container.dispose);
        final controller = container.read(authStateProvider.notifier);
        await controller.checkSession();
        final older = Completer<AuthUser>();
        repository.meCompleter = older;
        final oldRefresh = controller.refreshCurrentUser();
        final updated = Completer<AuthUser>();
        repository.meCompleter = updated;
        final update = controller.updateProfile(
          const AuthProfileUpdate(username: 'changed'),
        );
        await Future<void>.delayed(Duration.zero);
        updated.complete(
          const AuthUser(userType: 'STUDENT', username: 'changed'),
        );
        expect((await update).isSuccess, isTrue);
        older.complete(
          const AuthUser(userType: 'STUDENT', username: 'before-change'),
        );
        await oldRefresh;
        expect(container.read(authStateProvider).user?.username, 'changed');
      },
    );

    test('newer refresh supersedes stale profile synchronization success and failure', () async {
      for (final staleError in [false, true]) {
        final repository = _FakeAuthRepository()..session = true;
        final container = _container(repository);
        final controller = container.read(authStateProvider.notifier);
        await controller.checkSession();
        final older = Completer<AuthUser>();
        repository.meCompleter = older;
        final update = controller.updateProfile(
          const AuthProfileUpdate(username: 'changed'),
        );
        await Future<void>.delayed(Duration.zero);
        final newer = Completer<AuthUser>();
        repository.meCompleter = newer;
        final refresh = controller.refreshCurrentUser();
        newer.complete(const AuthUser(userType: 'STUDENT', username: 'newest'));
        await refresh;
        if (staleError) {
          older.completeError(
            const AuthFailure(AuthFailureType.sessionExpired),
          );
        } else {
          older.complete(
            const AuthUser(userType: 'STUDENT', username: 'older'),
          );
        }
        await update;
        expect(container.read(authStateProvider).user?.username, 'newest');
        expect(repository.clearCalls, 0);
        container.dispose();
      }
    });

    test('failed local cleanup is visible and session restore waits for durable cleanup', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);
      await controller.checkSession();
      repository.clearFailure = StateError('storage unavailable');
      final generation = container.read(sessionCoordinatorProvider).generation;
      await expectLater(
        controller.endLocalSession(generation),
        throwsStateError,
      );
      expect(container.read(authStateProvider).status, AuthStatus.error);
      final meCalls = repository.meCalls;
      await controller.checkSession();
      expect(container.read(authStateProvider).status, AuthStatus.error);
      expect(repository.meCalls, meCalls);
      repository.clearFailure = null;
      await controller.checkSession();
      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(repository.session, isFalse);
    });

    test(
      'logout-all and current revoke end locally, others preserves tokens',
      () async {
        for (final action in ['all', 'current', 'others']) {
          final repository = _FakeAuthRepository()..session = true;
          final container = _container(repository);
          final controller = container.read(authStateProvider.notifier);
          await controller.checkSession();
          final actions = container.read(mobileSessionActionsProvider);
          if (action == 'all') await actions.logoutAll('secret');
          if (action == 'current') await actions.revoke('id', isCurrent: true);
          if (action == 'others') await actions.logoutOthers('secret');
          expect(repository.sessionActionCalls, 1);
          expect(repository.logoutCalls, 0);
          expect(repository.clearCalls, action == 'others' ? 0 : 1);
          expect(
            container.read(authStateProvider).status,
            action == 'others'
                ? AuthStatus.authenticated
                : AuthStatus.unauthenticated,
          );
          container.dispose();
        }
      },
    );

    test('old logout-all completion cannot end a newer login', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);
      await controller.checkSession();
      final gate = Completer<void>();
      repository.sessionActionCompleter = gate;
      final oldAction = container
          .read(mobileSessionActionsProvider)
          .logoutAll('secret');
      await Future<void>.delayed(Duration.zero);
      await controller.login('new-user', 'secret');
      gate.complete();
      await oldAction;
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
      expect(repository.clearCalls, 0);
    });

    test(
      'rate-limited login and password changes wait without another request',
      () async {
        final repository = _FakeAuthRepository()
          ..loginFailure = const AuthFailure(
            AuthFailureType.rateLimited,
            retryAfter: 30,
          );
        final container = _container(repository);
        addTearDown(container.dispose);
        final controller = container.read(authStateProvider.notifier);
        await controller.login('user', 'secret');
        await controller.login('user', 'secret');
        expect(repository.loginCalls, 1);
        expect(container.read(authStateProvider).retryAt, isNotNull);
        repository.loginFailure = null;
        repository.session = true;
        await controller.checkSession();
        repository.updateFailure = const AuthFailure(
          AuthFailureType.rateLimited,
          retryAfter: 20,
        );
        const update = AuthProfileUpdate(
          currentPassword: 'old',
          newPassword: 'new-secret',
        );
        await controller.updateProfile(update);
        final result = await controller.updateProfile(update);
        expect(repository.updateCalls, 1);
        expect(result.retryAt, isNotNull);
      },
    );

    test('stale startup failure cannot replace a newer login', () async {
      final repository = _FakeAuthRepository()..session = true;
      final gate = Completer<AuthUser>();
      repository.meCompleter = gate;
      final container = _container(repository);
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);
      final restore = controller.checkSession();
      await Future<void>.delayed(Duration.zero);
      repository.meCompleter = null;
      await controller.login('new-user', 'secret');
      gate.completeError(const AuthFailure(AuthFailureType.connection));
      await restore;
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
      expect(repository.clearCalls, 0);
    });

    test('stale refreshCurrentUser cannot revive a logged-out user', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);
      await controller.checkSession();
      final gate = Completer<AuthUser>();
      repository.meCompleter = gate;
      final refresh = controller.refreshCurrentUser();
      await controller.logout();
      gate.complete(_student);
      await refresh;
      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
    });

    test('protected expiration clears the session only once', () async {
      final repository = _FakeAuthRepository()..session = true;
      final container = _container(repository);
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();
      final coordinator = container.read(sessionCoordinatorProvider);

      coordinator.reportUnauthorized(coordinator.generation);
      coordinator.reportUnauthorized(coordinator.generation);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repository.clearCalls, 1);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
    });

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
      expect(repository.loginCalls, 1);
      expect(repository.meCalls, 1);
    });

    test('publishes the complete /me user instead of the login DTO', () async {
      final repository = _FakeAuthRepository()
        ..loginResult = const AuthUser(userType: 'STUDENT')
        ..meResult = const AuthUser(
          userType: 'STUDENT',
          username: 'complete-login',
          fullName: 'Complete Student',
          permissions: ['student.read'],
        );
      final container = _container(repository);
      addTearDown(container.dispose);

      final user = await container
          .read(authStateProvider.notifier)
          .login('typed-login', 'secret');

      expect(user?.username, 'complete-login');
      expect(user?.permissions, ['student.read']);
      expect(container.read(authStateProvider).user, same(user));
      expect(repository.loginCalls, 1);
      expect(repository.meCalls, 1);
    });

    test('login 401 never requests /me', () async {
      final repository = _FakeAuthRepository()
        ..loginFailure = const AuthFailure(
          AuthFailureType.invalidCredentials,
          statusCode: 401,
        );
      final container = _container(repository);
      addTearDown(container.dispose);

      await container
          .read(authStateProvider.notifier)
          .login('student-test', 'wrong');

      expect(repository.meCalls, 0);
      expect(
        container.read(authStateProvider).message,
        AuthMessage.invalidCredentials,
      );
    });

    test('temporary /me failures keep the logged-in session', () async {
      for (final type in [
        AuthFailureType.timeout,
        AuthFailureType.server,
        AuthFailureType.invalidResponse,
      ]) {
        final repository = _FakeAuthRepository()..meFailure = AuthFailure(type);
        final container = _container(repository);

        await container
            .read(authStateProvider.notifier)
            .login('student-test', 'secret');

        expect(
          container.read(authStateProvider).status,
          AuthStatus.profileSyncFailed,
          reason: '$type',
        );
        expect(repository.session, isTrue, reason: '$type');
        expect(repository.clearCalls, 0, reason: '$type');
        expect(repository.loginCalls, 1, reason: '$type');
        container.dispose();
      }
    });

    test('retry after /me failure performs only profile GET', () async {
      final repository = _FakeAuthRepository()
        ..meFailure = const AuthFailure(AuthFailureType.timeout);
      final container = _container(repository);
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);
      await controller.login('student-test', 'secret');
      repository
        ..meFailure = null
        ..meResult = const AuthUser(
          userType: 'STUDENT',
          username: 'synced-login',
        );

      final user = await controller.retryLoginProfileSync();

      expect(user?.username, 'synced-login');
      expect(repository.loginCalls, 1);
      expect(repository.meCalls, 2);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );
    });

    test('a /me 401 ends the new login session', () async {
      final repository = _FakeAuthRepository()
        ..meFailure = const AuthFailure(
          AuthFailureType.sessionExpired,
          statusCode: 401,
        );
      final container = _container(repository);
      addTearDown(container.dispose);

      await container
          .read(authStateProvider.notifier)
          .login('student-test', 'secret');

      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(repository.clearCalls, 1);
    });

    test('rejects a non-student returned by /me', () async {
      final repository = _FakeAuthRepository()..meResult = _staff;
      final container = _container(repository);
      addTearDown(container.dispose);

      await container
          .read(authStateProvider.notifier)
          .login('student-test', 'secret');

      expect(container.read(authStateProvider).message, AuthMessage.notStudent);
      expect(repository.logoutCalls, 1);
    });

    test('stale login profile cannot replace a newer session', () async {
      final oldProfile = Completer<AuthUser>();
      final repository = _FakeAuthRepository()..meCompleter = oldProfile;
      final container = _container(repository);
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);
      final firstLogin = controller.login('student-a', 'secret-a');
      await Future<void>.delayed(Duration.zero);

      await controller.logout();
      final coordinator = container.read(sessionCoordinatorProvider);
      coordinator.advance(coordinator.generation);
      repository
        ..meCompleter = null
        ..meResult = const AuthUser(userType: 'STUDENT', username: 'student-b');
      final secondUser = await controller.login('student-b', 'secret-b');
      oldProfile.complete(
        const AuthUser(userType: 'STUDENT', username: 'student-a'),
      );
      await firstLogin;

      expect(secondUser?.username, 'student-b');
      expect(container.read(authStateProvider).user?.username, 'student-b');
      expect(repository.loginCalls, 2);
    });

    test('cancelling failed profile sync safely ends the session', () async {
      final repository = _FakeAuthRepository()
        ..meFailure = const AuthFailure(AuthFailureType.server);
      final container = _container(repository);
      addTearDown(container.dispose);
      final controller = container.read(authStateProvider.notifier);
      await controller.login('student-test', 'secret');

      await controller.logout();

      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(repository.logoutCalls, 1);
      expect(repository.session, isFalse);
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
      'keeps the invalid credentials message for a rejected login',
      () async {
        final repository = _FakeAuthRepository()
          ..loginFailure = const AuthFailure(
            AuthFailureType.invalidCredentials,
            statusCode: 401,
          );
        final container = _container(repository);
        addTearDown(container.dispose);

        await container
            .read(authStateProvider.notifier)
            .login('student-test', 'wrong-password');

        expect(
          container.read(authStateProvider).message,
          AuthMessage.invalidCredentials,
        );
      },
    );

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

    for (final (description, failureType, message) in [
      ('network error', AuthFailureType.connection, AuthMessage.connection),
      ('timeout', AuthFailureType.timeout, AuthMessage.timeout),
    ]) {
      test('keeps saved session after a $description during restore', () async {
        final repository = _FakeAuthRepository()
          ..session = true
          ..meFailure = AuthFailure(failureType);
        final container = _container(repository);
        addTearDown(container.dispose);

        await container.read(authStateProvider.notifier).checkSession();

        expect(
          container.read(authStateProvider).status,
          AuthStatus.sessionUnavailable,
        );
        expect(container.read(authStateProvider).message, message);
        expect(repository.clearCalls, 0);
        expect(repository.session, isTrue);
      });
    }

    test('clears an expired session reported by /me', () async {
      final repository = _FakeAuthRepository()
        ..session = true
        ..meFailure = const AuthFailure(AuthFailureType.sessionExpired);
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
      'updates profile through /me and accepts revoked permissions',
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
        expect(container.read(authStateProvider).user?.permissions, isEmpty);
      },
    );

    test(
      'reports a saved change when profile refresh is unavailable',
      () async {
        for (final failureType in [
          AuthFailureType.timeout,
          AuthFailureType.server,
        ]) {
          final repository = _FakeAuthRepository()
            ..session = true
            ..meResult = const AuthUser(
              userType: 'STUDENT',
              username: 'old-login',
            );
          final container = _container(repository);
          await container.read(authStateProvider.notifier).checkSession();
          repository
            ..meCalls = 0
            ..meFailure = AuthFailure(failureType);

          final result = await container
              .read(authStateProvider.notifier)
              .updateProfile(const AuthProfileUpdate(username: 'new-login'));

          expect(result.syncPending, isTrue, reason: '$failureType');
          expect(result.isSaved, isTrue, reason: '$failureType');
          expect(result.isSuccess, isFalse, reason: '$failureType');
          expect(repository.updateCalls, 1, reason: '$failureType');
          expect(repository.meCalls, 1, reason: '$failureType');
          expect(container.read(authStateProvider).user?.username, 'old-login');
          container.dispose();
        }
      },
    );

    test(
      'ends the session when refresh returns 401 after a saved PATCH',
      () async {
        final repository = _FakeAuthRepository()..session = true;
        final container = _container(repository);
        addTearDown(container.dispose);
        await container.read(authStateProvider.notifier).checkSession();
        repository.meFailure = const AuthFailure(
          AuthFailureType.sessionExpired,
          statusCode: 401,
        );

        final result = await container
            .read(authStateProvider.notifier)
            .updateProfile(const AuthProfileUpdate(username: 'new-login'));

        expect(result.issue, AuthProfileUpdateIssue.sessionEnded);
        expect(result.syncPending, isFalse);
        expect(repository.updateCalls, 1);
        expect(repository.clearCalls, 1);
        expect(
          container.read(authStateProvider).status,
          AuthStatus.unauthenticated,
        );
      },
    );

    test('retry after a saved PATCH performs only GET /me', () async {
      final repository = _FakeAuthRepository()
        ..session = true
        ..meResult = const AuthUser(userType: 'STUDENT', username: 'old-login');
      final container = _container(repository);
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();
      repository
        ..meCalls = 0
        ..meFailure = const AuthFailure(AuthFailureType.timeout);

      final firstResult = await container
          .read(authStateProvider.notifier)
          .updateProfile(const AuthProfileUpdate(username: 'changed-login'));
      expect(firstResult.syncPending, isTrue);

      repository
        ..meFailure = null
        ..meResult = const AuthUser(
          userType: 'STUDENT',
          username: 'refreshed-login',
        );
      final retryResult = await container
          .read(authStateProvider.notifier)
          .retryProfileSync();

      expect(retryResult.isSuccess, isTrue);
      expect(repository.updateCalls, 1);
      expect(repository.meCalls, 2);
      expect(
        container.read(authStateProvider).user?.username,
        'refreshed-login',
      );
    });

    test('ignores a stale profile refresh from an old generation', () async {
      final repository = _FakeAuthRepository()
        ..session = true
        ..meResult = const AuthUser(userType: 'STUDENT', username: 'old-login');
      final container = _container(repository);
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();
      repository.meCompleter = Completer<AuthUser>();

      final update = container
          .read(authStateProvider.notifier)
          .updateProfile(const AuthProfileUpdate(username: 'stale-login'));
      await Future<void>.delayed(Duration.zero);
      final coordinator = container.read(sessionCoordinatorProvider);
      expect(coordinator.advance(coordinator.generation), isNotNull);
      repository.meCompleter!.complete(
        const AuthUser(userType: 'STUDENT', username: 'stale-login'),
      );

      final result = await update;
      expect(result.syncPending, isTrue);
      expect(container.read(authStateProvider).user?.username, 'old-login');
    });

    test(
      'profile errors without stable codes use the safe generic issue',
      () async {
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
        expect(passwordResult.issue, AuthProfileUpdateIssue.unknown);

        repository.updateFailure = const AuthFailure(
          AuthFailureType.invalidRequest,
          message: "Login 'taken' is already taken",
          statusCode: 400,
        );
        final usernameResult = await container
            .read(authStateProvider.notifier)
            .updateProfile(const AuthProfileUpdate(username: 'taken'));
        expect(usernameResult.issue, AuthProfileUpdateIssue.unknown);
      },
    );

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
        AuthFailureType.sessionExpired,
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
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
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

  group('token session restoration contract', () {
    test('expired access is refreshed before server logout', () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final client = _client(tokenStore: store, refreshResponses: [_tokens]);
      client.setAccessToken('expired-access');
      final adapter = JsonQueueAdapter([
        const JsonReply(401, {}),
        const JsonReply(200, {'success': true, 'data': null}),
      ]);
      client.dio.httpClientAdapter = adapter;
      await _repository(client).logout();
      expect(adapter.requests, hasLength(2));
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer test-access',
      );
      expect(await store.readRefreshToken(), isNull);
    });

    test(
      'successful password change clears locally without profile or logout',
      () async {
        final repository = _FakeAuthRepository()..session = true;
        final container = _container(repository);
        addTearDown(container.dispose);
        final controller = container.read(authStateProvider.notifier);
        await controller.checkSession();
        repository.meCalls = 0;
        final result = await controller.updateProfile(
          const AuthProfileUpdate(
            currentPassword: 'old',
            newPassword: 'new-secret',
          ),
        );
        expect(result.isSuccess, isTrue);
        expect(repository.meCalls, 0);
        expect(repository.logoutCalls, 0);
        expect(repository.clearCalls, 1);
        expect(
          container.read(authStateProvider).status,
          AuthStatus.unauthenticated,
        );
      },
    );

    test('shares in-flight refresh between callers', () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final client = _client(tokenStore: store, refreshResponses: [_tokens]);
      final first = client.refreshAccessToken();
      final second = client.refreshAccessToken();
      expect(
        (await Future.wait([first, second])).every((r) => r.isSuccess),
        isTrue,
      );
      expect(await store.readRefreshToken(), 'test-refresh');
      expect(client.hasAccessToken, isTrue);
    });

    test('restores saved refresh token and loads profile', () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final client = _client(tokenStore: store, refreshResponses: [_tokens]);
      client.dio.httpClientAdapter = JsonQueueAdapter([_me]);
      expect(
        (await _repository(client).restoreSession())?.username,
        'student-test',
      );
      expect(await store.readRefreshToken(), 'test-refresh');
    });

    test('does not restore when no refresh token exists', () async {
      final client = _client();
      expect(await _repository(client).restoreSession(), isNull);
      expect(client.hasAccessToken, isFalse);
    });

    test('rejected refresh publishes session expiration', () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('rejected-refresh');
      final client = _client(
        tokenStore: store,
        refreshResponses: [
          const JsonReply(401, {
            'details': {'code': 'refresh_invalid'},
          }),
        ],
      );
      final events = <SessionExpiredEvent>[];
      final sub = client.coordinator.expiredSessions.listen(events.add);
      addTearDown(sub.cancel);
      expect((await client.refreshAccessToken()).status, RefreshStatus.expired);
      await Future<void>.delayed(Duration.zero);
      expect(events, hasLength(1));
    });
  });
}
