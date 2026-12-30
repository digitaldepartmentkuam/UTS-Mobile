import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/app/app_startup.dart';
import 'package:flutter_application_1/app/environment_guard.dart';
import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/constants/app_storage_keys.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/account/data/api_applicant_account_repository.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';
import 'package:flutter_application_1/features/admissions/application/data/secure_admissions_draft_repository.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/admissions/documents/data/document_template_store.dart';
import 'package:flutter_application_1/features/app_lock/data/secure_app_lock_repository.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/student/documents/data/document_file_store.dart';
import 'package:flutter_application_1/features/student/remote_courses/data/remote_course_file_store.dart';

import 'admissions/draft_fixture.dart';
import 'admissions/mobile_lifecycle_test.dart' as admissions;
import 'app_lock/lock_fixture.dart';
import 'helpers/http.dart';
import 'support/notifications_fakes.dart';

const _staging = AppConfig.stagingOrigin;
const _production = AppConfig.productionOrigin;
const _environmentKey = AppStorageKeys.apiEnvironment;
const _pendingKey = AppStorageKeys.environmentMigrationPending;
const _tokensKey = 'uts.mobile.tokens.v2';
const _legacyKey = 'uts.mobile.refresh_token.v1';
const _cookiesKey = 'uts.secure.session.cookies.v1';
const _logoutKey = 'uts.mobile.local_logout.v1';
const _deviceKey = 'uts.mobile.device_key.v1';
const _storage = FlutterSecureStorage();

TokenRecord _oldRecord({bool expired = false}) => TokenRecord(
  accessToken: 'old-access',
  refreshToken: 'old-refresh',
  accessExpiresAt: expired ? DateTime.utc(2000) : DateTime.utc(2099),
  refreshExpiresAt: DateTime.utc(2099, 2),
);

class _RejectEnvironmentWrite implements SharedPreferences {
  _RejectEnvironmentWrite(this.prefs);
  final SharedPreferences prefs;

  @override
  Future<void> reload() => prefs.reload();
  @override
  Object? get(String key) => prefs.get(key);
  @override
  Set<String> getKeys() => prefs.getKeys();
  @override
  bool containsKey(String key) => prefs.containsKey(key);
  @override
  Future<bool> setBool(String key, bool value) => prefs.setBool(key, value);
  @override
  Future<bool> setString(String key, String value) async => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DeletionFailure implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String;
    if (invocation.memberName == #read) return _storage.read(key: key);
    if (invocation.memberName == #write) {
      final value = invocation.namedArguments[#value] as String;
      return _storage.write(key: key, value: value);
    }
    if (invocation.memberName == #delete) {
      return Future<void>.error(StateError('secure delete unavailable'));
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporary;
  late MemoryLockStorage lockStorage;
  late SecureAppLockRepository appLock;
  late int pushResets;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    SecureTokenStore.debugResetProcessBarrier();
    temporary = await Directory.systemTemp.createTemp('uts-environment-test-');
    addTearDown(() => temporary.delete(recursive: true));
    lockStorage = MemoryLockStorage();
    appLock = SecureAppLockRepository(storage: lockStorage);
    pushResets = 0;
  });

  EnvironmentGuard guard({
    String url = _production,
    Future<void> Function()? resetPush,
    Future<SharedPreferences> Function()? preferences,
    SecureTokenStore? tokens,
  }) => EnvironmentGuard(
    apiUrl: url,
    preferences: preferences,
    tokens: tokens ?? SecureTokenStore(storage: _storage),
    appLock: appLock,
    temporaryDirectory: () async => temporary,
    resetPush:
        resetPush ??
        () async {
          pushResets++;
        },
  );

  test(
    'clean install writes the environment and keeps general settings',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppStorageKeys.locale, 'kk');
      await guard(url: 'HTTPS://UTS.KUAM.KZ:443/').prepare();
      expect(prefs.getString(_environmentKey), _production);
      expect(prefs.getString(AppStorageKeys.locale), 'kk');
      expect(prefs.containsKey(_pendingKey), isFalse);
      expect(await _storage.read(key: _tokensKey), isNull);
      expect(pushResets, 0);
    },
  );

  test('same environment keeps session, PIN, biometric and settings across launch and update', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_environmentKey, _production);
    await prefs.setBool(AppStorageKeys.pushEnabled, true);
    await prefs.setStringList(AppStorageKeys.dashboardServiceSlots, ['0']);
    final store = SecureTokenStore(
      storage: _storage,
      environmentId: _production,
    );
    await store.beginSession(_oldRecord());
    final account = await appLock.bindSession(passwordLogin: true);
    await appLock.savePin(account, '4182');
    await appLock.setBiometric(account, true);
    final firstLaunch = guard();
    await firstLaunch.prepare();
    await firstLaunch.prepare();
    await guard(url: 'https://uts.kuam.kz/').prepare();
    expect((await store.readRecord())?.accessToken, 'old-access');
    expect((await appLock.load(account)).biometricEnabled, isTrue);
    expect((await appLock.load(account)).pinEnabled, isTrue);
    expect(prefs.getStringList(AppStorageKeys.dashboardServiceSlots), ['0']);
    expect(prefs.getBool(AppStorageKeys.pushEnabled), isTrue);
    expect(pushResets, 0);
  });

  test(
    'matching launch marker cannot authorize a foreign or unmarked record',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_environmentKey, _production);
      final source = SecureTokenStore(
        storage: _storage,
        environmentId: _staging,
      );
      final target = SecureTokenStore(
        storage: _storage,
        environmentId: _production,
      );
      final record = _oldRecord().pending(DateTime.now(), attempted: true);
      await source.beginSession(record);
      await guard().prepare();
      expect((await source.readRecord())?.recoveryAttempted, isTrue);
      expect(await target.readRecord(), isNull);

      await _storage.write(key: _tokensKey, value: jsonEncode(record.toJson()));
      expect(await target.readRecord(), isNull);
      await _storage.delete(key: _tokensKey);
      await _storage.write(key: _legacyKey, value: 'old-refresh');
      expect(await target.readRecord(), isNull);
      expect(await _storage.read(key: _tokensKey), isNull);
    },
  );

  for (final (old, next) in [
    (_staging, _production),
    (_production, _staging),
  ]) {
    test(
      'switches $old to $next and removes session and user caches',
      () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_environmentKey, old);
        await prefs.setString(AppStorageKeys.locale, 'ru');
        await prefs.setBool(AppStorageKeys.pushPermissionRequested, true);
        await prefs.setBool(AppStorageKeys.pushEnabled, false);
        await prefs.setString(
          ApiApplicantAccountRepository.storageKey,
          'old applicant',
        );
        await prefs.setStringList(AppStorageKeys.dashboardServiceSlots, ['1']);
        const checklist = '${AppStorageKeys.admissionChecklistPrefix}bachelor';
        await prefs.setStringList(checklist, ['previous']);
        await _storage.write(
          key: _tokensKey,
          value: jsonEncode(_oldRecord().toJson()),
        );
        await _storage.write(key: _legacyKey, value: 'legacy-refresh');
        await _storage.write(key: _cookiesKey, value: 'legacy-cookie');
        await _storage.write(key: _deviceKey, value: 'installation-key');
        final owner = await appLock.bindSession(passwordLogin: true);
        await appLock.savePin(owner, '4182');
        await appLock.setBiometric(owner, true);
        final sourceDraft = SecureAdmissionsDraftRepository(
          baseUrl: old,
          storage: _storage,
        );
        await sourceDraft.write(
          AdmissionsDraft(
            card: completePersonalCard(),
            program: DraftProgram.fromProgram(draftCatalogProgram('source')),
            contractReviewed: true,
          ),
        );
        final cachePaths = [
          for (final name in [
            DocumentTemplateStore.temporaryFolder,
            RemoteCourseFileStore.temporaryFolder,
            DocumentFileStore.temporaryFolder,
          ])
            Directory('${temporary.path}/$name'),
        ];
        for (final cache in cachePaths) {
          await cache.create();
          await File('${cache.path}/old-private-file').writeAsString('old');
        }
        final unrelatedFile = await File('${temporary.path}/other')
            .writeAsString('keep');

        await guard(url: next).prepare();

        expect(prefs.getString(_environmentKey), next);
        expect(await _storage.read(key: _tokensKey), '{"cleared":true}');
        expect(await _storage.read(key: _legacyKey), isNull);
        expect(await _storage.read(key: _cookiesKey), isNull);
        expect(await _storage.read(key: _deviceKey), 'installation-key');
        expect(await appLock.hasStoredBinding(), isFalse);
        expect(
          prefs.containsKey(ApiApplicantAccountRepository.storageKey),
          isFalse,
        );
        expect(prefs.containsKey(checklist), isFalse);
        expect(
          prefs.containsKey(AppStorageKeys.dashboardServiceSlots),
          isFalse,
        );
        expect(prefs.getString(AppStorageKeys.locale), 'ru');
        expect(prefs.getBool(AppStorageKeys.pushEnabled), isFalse);
        expect(prefs.getBool(AppStorageKeys.pushPermissionRequested), isTrue);
        final returningDraft = await sourceDraft.read();
        expect(returningDraft.program?.id, 'source');
        expect(returningDraft.contractReviewed, isTrue);
        expect(returningDraft.card.values, isEmpty);
        final targetDraft = SecureAdmissionsDraftRepository(
          baseUrl: next,
          storage: _storage,
        );
        final switchedDraft = await targetDraft.read();
        expect(switchedDraft.program, isNull);
        expect(switchedDraft.contractReviewed, isFalse);
        expect(switchedDraft.card.values, isEmpty);
        for (final cache in cachePaths) {
          expect(await cache.exists(), isFalse);
        }
        expect(await unrelatedFile.exists(), isTrue);
        expect(pushResets, 1);
      },
    );
  }

  for (final (label, record) in [
    ('usable access', _oldRecord()),
    ('expired access', _oldRecord(expired: true)),
    ('legacy refresh', null),
    ('pending refresh', _oldRecord(expired: true).pending(DateTime.now())),
    (
      'attempted recovery',
      _oldRecord().pending(DateTime.now(), attempted: true),
    ),
    ('pending login', _oldRecord().withLoginPending(true)),
  ]) {
    test('unmarked $label cannot reach the new API', () async {
      if (record == null) {
        await _storage.write(key: _legacyKey, value: 'old-refresh');
      } else {
        await _storage.write(
          key: _tokensKey,
          value: jsonEncode(record.toJson()),
        );
      }
      final store = SecureTokenStore(storage: _storage);
      await guard(tokens: store).prepare();
      // Simulate a restart without the process-only logout barrier.
      SecureTokenStore.debugResetProcessBarrier();
      final adapter = JsonQueueAdapter([JsonReply(200, jsonEnvelope(null))]);
      final sessions = SessionCoordinator();
      final transport = Dio(BaseOptions(baseUrl: _production))
        ..httpClientAdapter = adapter;
      final client = ApiClient(
        coordinator: sessions,
        tokenStore: store,
        refreshDio: transport,
      );
      client.dio.options.baseUrl = _production;
      client.dio.httpClientAdapter = adapter;
      addTearDown(sessions.dispose);
      addTearDown(client.dispose);

      expect(
        (await client.restoreAccessToken()).status,
        RefreshStatus.noSession,
      );
      expect(adapter.requests, isEmpty);
      await client.dio.get<void>(
        '/api/app/config',
        options: sessionOptions(SessionRequestPolicy.public),
      );
      expect(adapter.requests.single.uri.origin, _production);
      expect(adapter.requests.single.headers['Authorization'], isNull);
      expect(adapter.requests.single.data, isNull);
    });
  }

  test(
    'durable logout barrier is kept while legacy credentials are erased',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_logoutKey, true);
      await _storage.write(key: _legacyKey, value: 'old-refresh');
      await guard().prepare();
      expect(prefs.getBool(_logoutKey), isTrue);
      expect(await _storage.read(key: _legacyKey), isNull);
      expect(await SecureTokenStore(storage: _storage).readRecord(), isNull);
    },
  );

  test(
    'secure deletion failure blocks startup and switching back resumes cleanup',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_environmentKey, _staging);
      await _storage.write(key: _legacyKey, value: 'old-refresh');
      await expectLater(
        guard(tokens: SecureTokenStore(storage: _DeletionFailure())).prepare(),
        throwsStateError,
      );
      expect(prefs.getString(_environmentKey), _staging);
      expect(prefs.getBool(_pendingKey), isTrue);
      expect(pushResets, 0);

      SecureTokenStore.debugResetProcessBarrier();
      await guard(url: _staging).prepare();
      expect(prefs.containsKey(_pendingKey), isFalse);
      expect(await _storage.read(key: _legacyKey), isNull);
      expect(pushResets, 1);
    },
  );

  test(
    'failure to save the environment keeps migration pending after restart',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_environmentKey, _staging);
      final blocked = guard(
        preferences: () async => _RejectEnvironmentWrite(prefs),
      );
      await expectLater(blocked.prepare(), throwsStateError);
      expect(prefs.getBool(_pendingKey), isTrue);
      expect(prefs.getString(_environmentKey), _staging);
      expect(pushResets, 1);

      SecureTokenStore.debugResetProcessBarrier();
      await guard().prepare();
      expect(prefs.getString(_environmentKey), _production);
      expect(prefs.containsKey(_pendingKey), isFalse);
      expect(pushResets, 2);
    },
  );

  test(
    'simultaneous calls share one migration before the marker changes',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_environmentKey, _staging);
      final entered = Completer<void>();
      final release = Completer<void>();
      final concurrent = guard(
        resetPush: () async {
          pushResets++;
          entered.complete();
          await release.future;
        },
      );
      final first = concurrent.prepare();
      final second = concurrent.prepare();
      expect(identical(first, second), isTrue);
      await entered.future;
      expect(prefs.getString(_environmentKey), _staging);
      release.complete();
      await Future.wait([first, second]);
      expect(prefs.getString(_environmentKey), _production);
      expect(pushResets, 1);
    },
  );

  test(
    'guest startup cannot replay a previous environment Push journal',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_environmentKey, _staging);
      final oldDraft = SecureAdmissionsDraftRepository(
        baseUrl: _staging,
        storage: _storage,
      );
      final newDraft = SecureAdmissionsDraftRepository(
        baseUrl: _production,
        storage: _storage,
      );
      await oldDraft.write(
        admissions.submittedDraft().copy(
          pushSubscription: {'token': admissions.capability, 'version': 1},
        ),
      );
      final adapter = JsonQueueAdapter([]);
      final dio = Dio(BaseOptions(baseUrl: _production))
        ..httpClientAdapter = adapter;
      final gateway = FakePushGateway();
      final container = ProviderContainer(
        overrides: [
          admissionsDraftRepositoryProvider.overrideWithValue(newDraft),
          apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
          pushGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(() async {
        container.dispose();
        dio.close();
        await gateway.refresh.close();
        await gateway.foreground.close();
        await gateway.opened.close();
      });

      await guard(resetPush: gateway.deleteToken).prepare();
      gateway.currentToken = 'new-fcm';
      await container.read(pushControllerProvider.notifier).startGuest();
      expect(adapter.requests, isEmpty);
      expect((await newDraft.read()).history, isEmpty);
      expect(
        (await oldDraft.read()).pushSubscription?['token'],
        admissions.capability,
      );
    },
  );

  test(
    'returning to a guest draft preserves its server version and renews Push',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_environmentKey, _staging);
      final draft = SecureAdmissionsDraftRepository(
        baseUrl: _production,
        storage: _storage,
      );
      await draft.write(
        admissions.submittedDraft().copy(
          pushSubscription: {'token': 'expired-payload', 'version': 31},
        ),
      );
      final adapter = JsonQueueAdapter([JsonReply(200, jsonEnvelope(null))]);
      final dio = Dio(BaseOptions(baseUrl: _production))
        ..httpClientAdapter = adapter;
      final gateway = FakePushGateway(currentToken: 'new-fcm');
      final container = ProviderContainer(
        overrides: [
          admissionsDraftRepositoryProvider.overrideWithValue(draft),
          apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
          deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
          pushGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(() async {
        container.dispose();
        dio.close();
        await gateway.refresh.close();
        await gateway.foreground.close();
        await gateway.opened.close();
      });
      await guard().prepare();
      await container.read(pushControllerProvider.notifier).startGuest();
      final registration = adapter.requests.single;
      expect(
        registration.path,
        '/api/admissions/public/applications/mobile/push',
      );
      expect(registration.data['token'], admissions.capability);
      expect(registration.data['fcmToken'], 'new-fcm');
      expect(registration.data['version'], 32);
      expect(
        (await draft.read()).history.single.applicationToken,
        admissions.capability,
      );
    },
  );

  for (final optedOut in [false, true]) {
    test(
      'new login respects Push opt-out=$optedOut and uses only new credentials',
      () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_environmentKey, _staging);
        await prefs.setBool(AppStorageKeys.pushEnabled, !optedOut);
        await prefs.setBool(AppStorageKeys.pushPermissionRequested, true);
        await _storage.write(
          key: _tokensKey,
          value: jsonEncode(_oldRecord().toJson()),
        );
        final gateway = FakePushGateway(currentToken: 'old-fcm');
        final adapter = JsonQueueAdapter([
          JsonReply(
            200,
            jsonEnvelope({
              'accessToken': 'new-access',
              'refreshToken': 'new-refresh',
              'tokenType': 'Bearer',
              'accessExpiresAt': '2099-01-01T00:00:00Z',
              'refreshExpiresAt': '2099-02-01T00:00:00Z',
            }),
          ),
          JsonReply(
            200,
            jsonEnvelope({'username': 'student', 'userType': 'STUDENT'}),
          ),
          if (!optedOut) JsonReply(200, jsonEnvelope(null)),
        ]);
        final store = SecureTokenStore(
          storage: _storage,
          environmentId: _production,
        );
        final container = ProviderContainer(
          overrides: [
            apiClientProvider.overrideWith((ref) {
              final transport = Dio(BaseOptions(baseUrl: _production))
                ..httpClientAdapter = adapter;
              final client = ApiClient(
                tokenStore: store,
                coordinator: ref.watch(sessionCoordinatorProvider),
                refreshDio: transport,
              );
              client.dio.options.baseUrl = _production;
              client.dio.httpClientAdapter = adapter;
              ref.onDispose(client.dispose);
              return client;
            }),
            pushGatewayProvider.overrideWithValue(gateway),
            deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
            mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await gateway.refresh.close();
          await gateway.foreground.close();
          await gateway.opened.close();
        });
        await guard(resetPush: gateway.deleteToken, tokens: store).prepare();
        final auth = container.read(authStateProvider.notifier);
        await auth.checkSession();
        expect(
          container.read(authStateProvider).status,
          AuthStatus.unauthenticated,
        );
        expect(adapter.requests, isEmpty);
        final push = container.read(pushControllerProvider.notifier);
        gateway.currentToken = 'new-fcm';

        expect((await auth.login('student', 'password'))?.username, 'student');
        await push.start();
        expect(adapter.requests.map((request) => request.path), [
          '/api/auth/mobile/login',
          '/api/auth/me',
          if (!optedOut) '/api/notifications/push/device',
        ]);
        expect(adapter.requests.first.headers['Authorization'], isNull);
        for (final request in adapter.requests.skip(1)) {
          expect(request.uri.origin, _production);
          expect(request.headers['Authorization'], 'Bearer new-access');
        }
        if (!optedOut) {
          expect(adapter.requests.last.data['token'], 'new-fcm');
        }
        expect(gateway.deleteTokenCalls, 1);
        expect(gateway.requestPermissionCalls, 0);
        expect(prefs.getBool(AppStorageKeys.pushEnabled), !optedOut);
      },
    );
  }

  testWidgets(
    'startup hides the app on error and opens it only after safe retry',
    (tester) async {
      final first = Completer<void>();
      final retry = Completer<void>();
      var calls = 0;
      const appKey = ValueKey('session-entry-points');
      await tester.pumpWidget(
        ProviderScope(
          child: AppStartup(
            prepare: () => calls++ == 0 ? first.future : retry.future,
            child: const SizedBox(key: appKey),
          ),
        ),
      );
      expect(find.byKey(appKey), findsNothing);
      first.completeError(StateError('migration failed'));
      await tester.pumpAndSettle();
      expect(find.byKey(appKey), findsNothing);
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      expect(find.byKey(appKey), findsNothing);
      retry.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(appKey), findsOneWidget);
    },
  );
}
