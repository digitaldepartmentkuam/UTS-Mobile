import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/constants/app_storage_keys.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/notifications/domain/notifications_repository.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_link.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';

import 'app_lock/lock_fixture.dart';
import 'support/notifications_fakes.dart';

ProviderContainer _container(
  FakePushGateway gateway,
  FakeNotificationsRepository repo,
) {
  final container = ProviderContainer(
    overrides: [
      pushGatewayProvider.overrideWithValue(gateway),
      notificationsRepositoryProvider.overrideWithValue(repo),
      deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
      mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

class _Auth implements AuthRepository {
  _Auth(this.sessions);

  final SessionCoordinator sessions;

  @override
  Future<AuthUser> login(String username, String password) async =>
      AuthUser(userType: 'STUDENT', username: username);

  @override
  Future<void> logout() => clearLocalSession();

  @override
  Future<void> clearLocalSession() async {
    sessions.advance(sessions.generation);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DelayedTokenGateway extends FakePushGateway {
  final requested = Completer<void>();
  final tokenFromA = Completer<String?>();
  final deletionStarted = Completer<void>();
  Completer<void>? finishDeletion;

  @override
  Future<void> deleteToken() async {
    final pending = finishDeletion;
    if (pending != null) {
      deletionStarted.complete();
      await pending.future;
    }
    await super.deleteToken();
  }

  @override
  Future<String?> token() {
    if (requested.isCompleted) return super.token();
    requested.complete();
    return tokenFromA.future;
  }
}

class _DelayedPermissionGateway extends FakePushGateway {
  _DelayedPermissionGateway() : super(permissionState: PushPermission.denied);

  final requested = Completer<void>();
  final permissionFromA = Completer<PushPermission>();
  bool holdNext = false;

  @override
  Future<PushPermission> permission() {
    if (!holdNext) return super.permission();
    holdNext = false;
    requested.complete();
    return permissionFromA.future;
  }
}

class _DelayedRegistration extends FakeNotificationsRepository {
  final requested = Completer<void>();
  final serverReply = Completer<void>();

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String deviceKey,
    required int version,
    required String locale,
    String? appVersion,
  }) async {
    await super.registerDevice(
      token: token,
      platform: platform,
      deviceKey: deviceKey,
      version: version,
      locale: locale,
      appVersion: appVersion,
    );
    requested.complete();
    await serverReply.future;
  }
}

class _DelayedDeviceIdentity extends FakeDeviceIdentity {
  final requested = Completer<void>();
  final deviceKeyFromA = Completer<String>();
  bool holdNext = false;

  @override
  Future<String> getOrCreateDeviceKey() {
    if (!holdNext) return super.getOrCreateDeviceKey();
    holdNext = false;
    requested.complete();
    return deviceKeyFromA.future;
  }
}

class _PushSessions {
  _PushSessions(
    this.gateway, {
    FakeNotificationsRepository? accountA,
    FakeDeviceIdentity? deviceIdentity,
  }) : accountA = accountA ?? FakeNotificationsRepository() {
    final coordinator = SessionCoordinator();
    container = ProviderContainer(
      overrides: [
        sessionCoordinatorProvider.overrideWithValue(coordinator),
        authRepositoryProvider.overrideWithValue(_Auth(coordinator)),
        appLockRepositoryProvider.overrideWithValue(FakeLockRepository()),
        pushGatewayProvider.overrideWithValue(gateway),
        deviceIdentityProvider.overrideWithValue(
          deviceIdentity ?? FakeDeviceIdentity(),
        ),
        mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
        notificationsRepositoryProvider.overrideWith((ref) {
          final username = ref.watch(authStateProvider).user?.username;
          return switch (username) {
            'A' => this.accountA,
            'B' => accountB,
            _ => signedOut,
          };
        }),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await coordinator.dispose();
      await gateway.refresh.close();
      await gateway.foreground.close();
      await gateway.opened.close();
    });
  }

  final FakePushGateway gateway;
  final FakeNotificationsRepository accountA;
  final accountB = FakeNotificationsRepository();
  final signedOut = FakeNotificationsRepository();
  late final ProviderContainer container;
  AuthController get auth => container.read(authStateProvider.notifier);
  PushController get push => container.read(pushControllerProvider.notifier);
  PushStatus get status => container.read(pushControllerProvider);

  Future<void> signIn(String name) async {
    expect((await auth.login(name, 'test-password'))?.username, name);
  }

  Future<void> startB() async {
    await signIn('B');
    gateway.currentToken = 'token-B';
    await push.start();
    expect(status, PushStatus.on);
    expect(accountB.registered.single.token, 'token-B');
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('push session boundaries', () {
    test(
      'a late FCM token from A never reaches B, and B starts independently',
      () async {
        final gateway = _DelayedTokenGateway();
        final sessions = _PushSessions(gateway);
        await sessions.signIn('A');

        final firstStart = sessions.push.start();
        await gateway.requested.future;
        await sessions.auth.logout();
        await sessions.startB();

        gateway.tokenFromA.complete('token-A');
        await firstStart;
        expect(sessions.accountA.registered, isEmpty);
        expect(sessions.accountB.registered.map((r) => r.token), ['token-B']);
        expect(sessions.status, PushStatus.on);
      },
    );

    test('a late FCM token after logout sends no authorized request', () async {
      final gateway = _DelayedTokenGateway();
      final sessions = _PushSessions(gateway);
      await sessions.signIn('A');

      final firstStart = sessions.push.start();
      await gateway.requested.future;
      await sessions.auth.logout();

      gateway.tokenFromA.complete('token-A');
      await firstStart;
      expect(sessions.accountA.registered, isEmpty);
      expect(sessions.signedOut.registered, isEmpty);
      expect(sessions.status, PushStatus.off);
    });

    test(
      'logout fences registration before Auth advances the generation',
      () async {
        final gateway = _DelayedTokenGateway()
          ..finishDeletion = Completer<void>();
        final sessions = _PushSessions(gateway);
        await sessions.signIn('A');
        final firstStart = sessions.push.start();
        await gateway.requested.future;

        final logout = sessions.auth.logout();
        await gateway.deletionStarted.future;
        expect(sessions.container.read(authStateProvider).user?.username, 'A');
        gateway.tokenFromA.complete('token-A');
        await firstStart;
        expect(sessions.accountA.registered, isEmpty);

        gateway.finishDeletion!.complete();
        await logout;
        expect(sessions.status, PushStatus.off);
      },
    );

    test(
      'a delayed permission check from A cannot turn off registration in B',
      () async {
        SharedPreferences.setMockInitialValues({
          AppStorageKeys.pushPermissionRequested: true,
        });
        final gateway = _DelayedPermissionGateway();
        final sessions = _PushSessions(gateway);
        await sessions.signIn('A');
        await sessions.push.start();
        expect(sessions.status, PushStatus.denied);

        gateway.holdNext = true;
        final refresh = sessions.push.refreshPermission();
        await gateway.requested.future;
        await sessions.auth.logout();
        gateway.permissionState = PushPermission.granted;
        await sessions.startB();

        gateway.permissionFromA.complete(PushPermission.denied);
        await refresh;
        expect(sessions.status, PushStatus.on);
        expect(sessions.accountB.registered.single.token, 'token-B');
      },
    );

    for (final succeeds in [true, false]) {
      test(
        'a late server result from A cannot affect B (success=$succeeds)',
        () async {
          final repo = _DelayedRegistration();
          final sessions = _PushSessions(
            FakePushGateway(currentToken: 'token-A'),
            accountA: repo,
          );
          await sessions.signIn('A');
          final firstStart = sessions.push.start();
          await repo.requested.future;
          await sessions.auth.logout();
          await sessions.startB();
          await sessions.container.read(notificationPrefsProvider.future);
          final callsBeforeReply = sessions.accountB.calls.toList();

          if (succeeds) {
            repo.serverReply.complete();
          } else {
            repo.serverReply.completeError(
              const NotificationsFailure(
                kind: NotificationsFailureKind.network,
              ),
            );
          }
          await firstStart;
          expect(sessions.status, PushStatus.on);
          await sessions.container.read(notificationPrefsProvider.future);
          expect(sessions.accountB.calls, callsBeforeReply);
          await sessions.auth.logout();
          expect(sessions.accountB.removed, ['token-B']);
        },
      );
    }

    test('a normal authenticated registration sets the status and uses its account', () async {
      final sessions = _PushSessions(FakePushGateway(currentToken: 'token-A'));
      await sessions.signIn('A');

      await sessions.push.start();

      expect(sessions.status, PushStatus.on);
      expect(sessions.accountA.registered.single.token, 'token-A');
      expect(sessions.signedOut.registered, isEmpty);
    });

    test(
      'token refresh delayed in A cannot choose the repository of B',
      () async {
        final gateway = FakePushGateway(currentToken: 'token-A');
        final identity = _DelayedDeviceIdentity();
        final sessions = _PushSessions(gateway, deviceIdentity: identity);
        await sessions.signIn('A');
        await sessions.push.start();

        identity.holdNext = true;
        gateway.refresh.add('late-refresh-A');
        await identity.requested.future;
        await sessions.auth.logout();
        await sessions.startB();

        identity.deviceKeyFromA.complete(
          await FakeDeviceIdentity().getOrCreateDeviceKey(),
        );
        await Future<void>.delayed(Duration.zero);
        gateway.refresh.add('refresh-B');
        await Future<void>.delayed(Duration.zero);
        expect(sessions.accountA.registered.map((r) => r.token), ['token-A']);
        expect(sessions.accountB.registered.map((r) => r.token), [
          'token-B',
          'refresh-B',
        ]);
        expect(sessions.status, PushStatus.on);
      },
    );
  });

  test('Firebase not configured: push stays off and nothing is sent', () async {
    final gateway = FakePushGateway(available: false);
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);

    await c.read(pushControllerProvider.notifier).start();

    expect(c.read(pushControllerProvider), PushStatus.unavailable);
    expect(repo.registered, isEmpty);
    expect(gateway.requestPermissionCalls, 0);
  });

  test(
    'permission already granted: registers this phone for the account',
    () async {
      final gateway = FakePushGateway();
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);

      await c.read(pushControllerProvider.notifier).start();

      expect(c.read(pushControllerProvider), PushStatus.on);
      expect(repo.registered.single.token, 'fcm-token-1');
      expect(repo.registered.single.platform, 'android');
      expect(repo.registered.single.deviceKey, hasLength(43));
      expect(repo.registered.single.appVersion, '1.0.0+1');
      expect(repo.registered.single.version, greaterThan(0));
      expect(repo.registered.single.locale, isNotEmpty);
      expect(gateway.requestPermissionCalls, 0);
    },
  );

  test(
    'first launch asks for permission once and registers when allowed',
    () async {
      final gateway = FakePushGateway(
        permissionState: PushPermission.notDetermined,
        promptResult: PushPermission.granted,
      );
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);

      await c.read(pushControllerProvider.notifier).start();

      expect(gateway.requestPermissionCalls, 1);
      expect(c.read(pushControllerProvider), PushStatus.on);
      expect(repo.registered, hasLength(1));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppStorageKeys.pushEnabled), isTrue);
    },
  );

  test(
    'a refused system prompt leaves push denied and registers nothing',
    () async {
      final gateway = FakePushGateway(
        permissionState: PushPermission.notDetermined,
        promptResult: PushPermission.denied,
      );
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);

      await c.read(pushControllerProvider.notifier).start();

      expect(c.read(pushControllerProvider), PushStatus.denied);
      expect(repo.registered, isEmpty);
    },
  );

  test(
    'permission denied in system settings: no prompt, no registration',
    () async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.pushPermissionRequested: true,
      });
      final gateway = FakePushGateway(permissionState: PushPermission.denied);
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);

      await c.read(pushControllerProvider.notifier).start();

      expect(c.read(pushControllerProvider), PushStatus.denied);
      expect(gateway.requestPermissionCalls, 0);
      expect(repo.registered, isEmpty);
    },
  );

  test(
    'the user switched push off earlier: it stays off without asking',
    () async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.pushEnabled: false,
      });
      final gateway = FakePushGateway(
        permissionState: PushPermission.notDetermined,
      );
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);

      await c.read(pushControllerProvider.notifier).start();

      expect(c.read(pushControllerProvider), PushStatus.off);
      expect(gateway.requestPermissionCalls, 0);
      expect(repo.registered, isEmpty);
    },
  );

  test('starting twice registers once', () async {
    final gateway = FakePushGateway();
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);
    final push = c.read(pushControllerProvider.notifier);

    await push.start();
    final initializationCalls = gateway.initializeCalls;
    await push.start();

    expect(repo.registered, hasLength(1));
    expect(gateway.initializeCalls, initializationCalls);
  });

  test(
    'a failing registration never breaks the app and is retried on refresh',
    () async {
      final gateway = FakePushGateway();
      final repo = FakeNotificationsRepository()..failRegister = true;
      final c = _container(gateway, repo);

      await c.read(pushControllerProvider.notifier).start();
      expect(repo.registered, isEmpty);

      repo.failRegister = false;
      gateway.refresh.add('fcm-token-2');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.registered.single.token, 'fcm-token-2');
    },
  );

  test('a rotated token is registered', () async {
    final gateway = FakePushGateway();
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);
    await c.read(pushControllerProvider.notifier).start();

    gateway.refresh.add('rotated');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(repo.registered.map((r) => r.token), ['fcm-token-1', 'rotated']);
  });

  test('a push while the app is open is surfaced as a banner', () async {
    final gateway = FakePushGateway();
    final c = _container(gateway, FakeNotificationsRepository());
    await c.read(pushControllerProvider.notifier).start();

    gateway.foreground.add(
      const PushMessage(title: 'T', body: 'B', link: '/home/timetable/my'),
    );
    await Future<void>.delayed(Duration.zero);

    final shown = c.read(incomingPushProvider);
    expect(shown?.title, 'T');
    expect(shown?.body, 'B');
  });

  test(
    'tapping a push asks the shell to navigate (schedule / inbox)',
    () async {
      final gateway = FakePushGateway();
      final c = _container(gateway, FakeNotificationsRepository());
      await c.read(pushControllerProvider.notifier).start();

      gateway.opened.add(
        const PushMessage(
          title: 'T',
          body: 'B',
          link: '/home/timetable/student?s=1',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.read(notificationNavigationProvider), isA<ScheduleTarget>());

      c.read(notificationNavigationProvider.notifier).clear();
      gateway.opened.add(
        const PushMessage(title: 'T', body: 'B', link: '/home/tasks/my'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.read(notificationNavigationProvider), isA<InboxTarget>());

      c.read(notificationNavigationProvider.notifier).clear();
      gateway.opened.add(
        const PushMessage(
          title: 'T',
          body: 'B',
          link: 'https://evil.example/x',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.read(notificationNavigationProvider), isA<InboxTarget>());
    },
  );

  test(
    'launching the app from a push navigates once the shell is up',
    () async {
      final gateway = FakePushGateway(
        initial: const PushMessage(
          title: 'T',
          body: 'B',
          link: '/home/timetable/my',
        ),
      );
      final c = _container(gateway, FakeNotificationsRepository());

      await c.read(pushControllerProvider.notifier).start();

      expect(c.read(notificationNavigationProvider), isA<ScheduleTarget>());
    },
  );

  test(
    'switching push off removes this phone on the server and on the device',
    () async {
      final gateway = FakePushGateway();
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);
      final push = c.read(pushControllerProvider.notifier);
      await push.start();

      await push.disable();

      expect(c.read(pushControllerProvider), PushStatus.off);
      expect(repo.removed, ['fcm-token-1']);
      expect(gateway.deleteTokenCalls, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppStorageKeys.pushEnabled), isFalse);
    },
  );

  test(
    'switching push back on asks again and registers a fresh token',
    () async {
      final gateway = FakePushGateway();
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);
      final push = c.read(pushControllerProvider.notifier);
      await push.start();
      await push.disable();
      gateway.currentToken = 'fcm-token-new';

      final status = await push.enable();

      expect(status, PushStatus.on);
      expect(repo.registered.last.token, 'fcm-token-new');
    },
  );

  test('enable reports denied when the system refuses', () async {
    final gateway = FakePushGateway(
      permissionState: PushPermission.denied,
      promptResult: PushPermission.denied,
    );
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);

    final status = await c.read(pushControllerProvider.notifier).enable();

    expect(status, PushStatus.denied);
    expect(repo.registered, isEmpty);
  });

  test('logout removes the token while the session is valid, then a new login re-registers', () async {
    final gateway = FakePushGateway();
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);
    final push = c.read(pushControllerProvider.notifier);
    await push.start();

    await push.prepareForLogout();

    expect(repo.removed, ['fcm-token-1']);
    expect(gateway.deleteTokenCalls, 1);
    expect(c.read(pushControllerProvider), PushStatus.off);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(AppStorageKeys.pushEnabled), isFalse);

    // The next person to sign in on this phone starts clean and gets their own registration.
    gateway.currentToken = 'fcm-token-for-next-user';
    await push.start();
    expect(repo.registered.last.token, 'fcm-token-for-next-user');
    expect(c.read(pushControllerProvider), PushStatus.on);
  });

  test('logout proceeds and still kills the device token if the server is unreachable', () async {
    final gateway = FakePushGateway();
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);
    final push = c.read(pushControllerProvider.notifier);
    await push.start();
    repo.failRemove = true;

    await push.prepareForLogout();

    expect(gateway.deleteTokenCalls, 1);
    expect(c.read(pushControllerProvider), PushStatus.off);
  });

  test('a failing early lookup (initial message) does not stop the phone from registering', () async {
    final gateway = FakePushGateway()..initialMessageThrows = true;
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);

    await c.read(pushControllerProvider.notifier).start();

    expect(c.read(pushControllerProvider), PushStatus.on);
    expect(repo.registered.single.token, 'fcm-token-1');
  });

  test(
    'no token available (timeout) leaves the app working and registers nothing',
    () async {
      final gateway = FakePushGateway(currentToken: null);
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);

      await c.read(pushControllerProvider.notifier).start();

      expect(repo.registered, isEmpty);
      expect(c.read(pushControllerProvider), PushStatus.off);
    },
  );

  group('permission changed in the system settings', () {
    test('opening the settings is delegated to the gateway', () async {
      final gateway = FakePushGateway(permissionState: PushPermission.denied);
      final c = _container(gateway, FakeNotificationsRepository());
      await c.read(pushControllerProvider.notifier).start();

      expect(
        await c.read(pushControllerProvider.notifier).openSettings(),
        isTrue,
      );
      expect(gateway.openSettingsCalls, 1);
    });

    test(
      'allowing notifications there turns push on and registers the phone',
      () async {
        SharedPreferences.setMockInitialValues({
          AppStorageKeys.pushPermissionRequested: true,
        });
        final gateway = FakePushGateway(permissionState: PushPermission.denied);
        final repo = FakeNotificationsRepository();
        final c = _container(gateway, repo);
        final push = c.read(pushControllerProvider.notifier);
        await push.start();
        expect(c.read(pushControllerProvider), PushStatus.denied);

        gateway.permissionState = PushPermission.granted;
        await push.refreshPermission();

        expect(c.read(pushControllerProvider), PushStatus.on);
        expect(repo.registered.single.token, 'fcm-token-1');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool(AppStorageKeys.pushEnabled), isTrue);
      },
    );

    test('blocking notifications there marks push as denied', () async {
      final gateway = FakePushGateway();
      final c = _container(gateway, FakeNotificationsRepository());
      final push = c.read(pushControllerProvider.notifier);
      await push.start();
      expect(c.read(pushControllerProvider), PushStatus.on);

      gateway.permissionState = PushPermission.denied;
      await push.refreshPermission();

      expect(c.read(pushControllerProvider), PushStatus.denied);
    });

    test('a user who switched push off in the app is not switched back on by the system setting', () async {
      final gateway = FakePushGateway();
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);
      final push = c.read(pushControllerProvider.notifier);
      await push.start();
      await push.disable();
      final registeredBefore = repo.registered.length;

      await push
          .refreshPermission(); // permission is granted, but the user chose off

      expect(c.read(pushControllerProvider), PushStatus.off);
      expect(repo.registered.length, registeredBefore);
    });

    test(
      'refresh does nothing before start or when Firebase is unavailable',
      () async {
        final gateway = FakePushGateway(available: false);
        final repo = FakeNotificationsRepository();
        final c = _container(gateway, repo);
        final push = c.read(pushControllerProvider.notifier);

        await push.refreshPermission(); // not started
        await push.start();
        await push.refreshPermission(); // unavailable

        expect(repo.calls, isEmpty);
        expect(c.read(pushControllerProvider), PushStatus.unavailable);
      },
    );
  });

  test(
    'a session that ended without the server drops only the local token',
    () async {
      final gateway = FakePushGateway();
      final repo = FakeNotificationsRepository();
      final c = _container(gateway, repo);
      final push = c.read(pushControllerProvider.notifier);
      await push.start();
      expect(c.read(pushControllerProvider), PushStatus.on);

      await push.discardLocalToken();

      // No call to the server (there is no session any more); the phone's own token is gone.
      expect(repo.removed, isEmpty);
      expect(gateway.deleteTokenCalls, 1);
      expect(c.read(pushControllerProvider), PushStatus.off);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(AppStorageKeys.pushEnabled), isFalse);

      // Listeners are gone: a late message of the old account is not surfaced.
      gateway.foreground.add(const PushMessage(title: 'T', body: 'B'));
      await Future<void>.delayed(Duration.zero);
      expect(c.read(incomingPushProvider), isNull);

      // The next person to sign in gets a clean registration.
      gateway.currentToken = 'fcm-token-for-next-user';
      await push.start();
      expect(repo.registered.last.token, 'fcm-token-for-next-user');
      expect(c.read(pushControllerProvider), PushStatus.on);
    },
  );

  test(
    'dropping the local token does nothing when push is unavailable',
    () async {
      final gateway = FakePushGateway(available: false);
      final c = _container(gateway, FakeNotificationsRepository());
      final push = c.read(pushControllerProvider.notifier);
      await push.start();

      await push.discardLocalToken();

      expect(gateway.deleteTokenCalls, 0);
    },
  );

  test('logout does nothing when push is unavailable', () async {
    final gateway = FakePushGateway(available: false);
    final repo = FakeNotificationsRepository();
    final c = _container(gateway, repo);
    final push = c.read(pushControllerProvider.notifier);
    await push.start();

    await push.prepareForLogout();

    expect(repo.calls, isEmpty);
    expect(gateway.deleteTokenCalls, 0);
  });
}
