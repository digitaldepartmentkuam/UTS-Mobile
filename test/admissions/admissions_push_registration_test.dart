import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/app/admissions_submission.dart';
import 'package:flutter_application_1/core/constants/app_storage_keys.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';
import 'package:flutter_application_1/features/admissions/application/data/mobile_admissions_repository.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';

import '../support/notifications_fakes.dart';
import 'application_submission_test.dart' as submission;
import 'mobile_lifecycle_test.dart' as lifecycle;
import 'draft_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ProviderContainer open({
    required FakePushGateway gateway,
    required MobileAdmissionsRepository api,
    MemoryAdmissionsDraftRepository? drafts,
    FakeNotificationsRepository? notifications,
    ApiHandler? submissionHandler,
  }) {
    final c = ProviderContainer(
      overrides: [
        admissionsDraftRepositoryProvider.overrideWithValue(
          drafts ??
              MemoryAdmissionsDraftRepository(
                initial: lifecycle.submittedDraft(),
              ),
        ),
        mobileAdmissionsRepositoryProvider.overrideWithValue(api),
        if (submissionHandler != null)
          apiHandlerProvider.overrideWithValue(submissionHandler),
        pushGatewayProvider.overrideWithValue(gateway),
        notificationsRepositoryProvider.overrideWithValue(
          notifications ?? FakeNotificationsRepository(),
        ),
        deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
        mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
        authRepositoryProvider.overrideWithValue(lifecycle.ApplicantAuth()),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test(
    'Guest registration continues when initial-message lookup fails',
    () async {
      final api = lifecycle.LifecycleApi();
      final c = open(
        gateway: FakePushGateway()..initialMessageThrows = true,
        api: api,
      );
      await c.read(pushControllerProvider.notifier).startGuest();
      expect(api.pushes, hasLength(1));
      expect(c.read(authStateProvider).status, AuthStatus.checkingSession);
    },
  );

  test(
    'Firebase unavailable is visible and a later Guest start retries',
    () async {
      final gateway = FakePushGateway(available: false);
      final api = lifecycle.LifecycleApi();
      final c = open(gateway: gateway, api: api);
      final push = c.read(pushControllerProvider.notifier);
      await push.startGuest();
      expect(c.read(pushControllerProvider), PushStatus.unavailable);
      expect(api.pushes, isEmpty);
      gateway.available = true;
      await push.startGuest();
      expect(api.pushes, hasLength(1));
    },
  );

  test(
    'missing FCM token does not claim registered and retries on resume',
    () async {
      final gateway = FakePushGateway(currentToken: null);
      final notifications = FakeNotificationsRepository();
      final c = open(
        gateway: gateway,
        api: lifecycle.LifecycleApi(),
        notifications: notifications,
      );
      final push = c.read(pushControllerProvider.notifier);
      await push.start();
      expect(c.read(pushControllerProvider), PushStatus.off);
      expect(notifications.registered, isEmpty);
      gateway.currentToken = 'fcm-token-after-retry';
      await push.refreshPermission();
      expect(c.read(pushControllerProvider), PushStatus.on);
      expect(notifications.registered, hasLength(1));
    },
  );

  test('failed account registration stays off and start retries despite started flag', () async {
    final drafts = MemoryAdmissionsDraftRepository(
      initial: lifecycle.submittedDraft(),
    );
    final notifications = FakeNotificationsRepository()..failRegister = true;
    final c = open(
      gateway: FakePushGateway(),
      api: lifecycle.LifecycleApi(),
      drafts: drafts,
      notifications: notifications,
    );
    await c.read(admissionsDraftProvider.future);
    await c.read(authStateProvider.notifier).login('server-login', 'password');
    final push = c.read(pushControllerProvider.notifier);
    await push.start(isApplicant: true);
    expect(c.read(pushControllerProvider), PushStatus.off);
    expect(drafts.draft.pushHandedOff, isFalse);
    notifications.failRegister = false;
    await push.start(isApplicant: true);
    expect(c.read(pushControllerProvider), PushStatus.on);
    expect(drafts.draft.pushHandedOff, isTrue);
    await push.suspendForSessionEnd();
  });

  test(
    'an applicant retry after unavailable Firebase keeps its handoff mode',
    () async {
      final gateway = FakePushGateway(available: false);
      final drafts = MemoryAdmissionsDraftRepository(
        initial: lifecycle.submittedDraft(),
      );
      final c = open(
        gateway: gateway,
        api: lifecycle.LifecycleApi(),
        drafts: drafts,
      );
      await c
          .read(authStateProvider.notifier)
          .login('server-login', 'password');
      final push = c.read(pushControllerProvider.notifier);
      await push.start(isApplicant: true);
      expect(c.read(pushControllerProvider), PushStatus.unavailable);
      expect(drafts.draft.pushHandedOff, isFalse);

      gateway.available = true;
      await push.refreshPermission();

      expect(c.read(pushControllerProvider), PushStatus.on);
      expect(drafts.draft.pushHandedOff, isTrue);
    },
  );

  for (final reason in [
    'handedOff',
    'emptyHistory',
    'noToken',
    'disabled',
    'denied',
  ]) {
    test('Guest guard prevents registration: $reason', () async {
      var draft = lifecycle.submittedDraft();
      final gateway = FakePushGateway();
      if (reason == 'handedOff') draft = draft.copy(pushHandedOff: true);
      if (reason == 'emptyHistory') draft = AdmissionsDraft();
      if (reason == 'noToken') {
        final entry = draft.history.single;
        draft = draft.copy(
          history: [ServerApplication(entry.secret, entry.data)],
        );
      }
      if (reason == 'disabled') {
        SharedPreferences.setMockInitialValues({
          AppStorageKeys.pushEnabled: false,
        });
      }
      if (reason == 'denied') {
        gateway.permissionState = PushPermission.denied;
        SharedPreferences.setMockInitialValues({
          AppStorageKeys.pushPermissionRequested: true,
        });
      }
      final api = lifecycle.LifecycleApi();
      final c = open(
        gateway: gateway,
        api: api,
        drafts: MemoryAdmissionsDraftRepository(initial: draft),
      );
      await c.read(pushControllerProvider.notifier).startGuest();
      expect(api.pushes, isEmpty);
    });
  }

  test('public HTTP 503 retries the exact body and version', () async {
    final adapter = submission.ScriptedAdapter([
      (request, _) async => submission.envelope(503, null),
      (request, _) async => submission.envelope(200, true),
    ]);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final c = open(
      gateway: FakePushGateway(),
      api: MobileAdmissionsRepository(ApiHandler(dio)),
    );
    final push = c.read(pushControllerProvider.notifier);
    await push.startGuest();
    expect(c.read(pushControllerProvider), PushStatus.off);
    await push.startGuest();
    expect(c.read(pushControllerProvider), PushStatus.on);
    expect(adapter.requests, hasLength(2));
    expect(
      adapter.requests.first.path,
      '/api/admissions/public/applications/mobile/push',
    );
    expect(adapter.requests.first.data, adapter.requests.last.data);
    expect(adapter.requests.first.headers['Authorization'], isNull);
  });

  for (final changesSession in [false, true]) {
    test(
      'a confirmed submission starts guest push only in its session (changed=$changesSession)',
      () async {
        final drafts = MemoryAdmissionsDraftRepository(
          initial: submission.readyDraft(),
        );
        final gateway = FakePushGateway();
        final submitted = Completer<void>();
        final release = Completer<void>();
        final registered = Completer<void>();
        final adapter = submission.ScriptedAdapter([
          (request, _) async {
            submitted.complete();
            await release.future;
            return submission.envelope(
              200,
              submission.confirmation(request.data),
            );
          },
          (request, _) async {
            expect(
              request.path,
              '/api/admissions/public/applications/mobile/push',
            );
            expect(
              drafts.draft.history.single.number,
              (request.data as Map)['number'],
            );
            registered.complete();
            return submission.envelope(200, true);
          },
        ]);
        final dio = Dio()..httpClientAdapter = adapter;
        addTearDown(dio.close);
        final handler = ApiHandler(dio);
        final c = open(
          gateway: gateway,
          api: MobileAdmissionsRepository(handler),
          drafts: drafts,
          submissionHandler: handler,
        );
        await c.read(admissionsDraftProvider.future);
        final send = c.read(submitAdmissionsApplicationProvider)();
        await Future.any([send, submitted.future]);
        expect(submitted.isCompleted, isTrue);
        if (changesSession) {
          final sessions = c.read(sessionCoordinatorProvider);
          sessions.advance(sessions.generation);
        }
        release.complete();
        await send;
        expect(drafts.draft.history, hasLength(1));

        if (changesSession) {
          expect(gateway.initializeCalls, 0);
          expect(adapter.requests, hasLength(1));
        } else {
          await registered.future;
          await c.read(pushControllerProvider.notifier).registerApplication();
          expect(adapter.requests, hasLength(2));
          expect(drafts.draft.pushSubscription?['acknowledged'], isTrue);
        }
      },
    );
  }

  test('new submission resets handoff from the previous application', () async {
    final drafts = MemoryAdmissionsDraftRepository(
      initial: submission.readyDraft().copy(
        pushHandedOff: true,
        pushSubscription: {'version': 9, 'acknowledged': true},
      ),
    );
    final adapter = submission.ScriptedAdapter([
      (request, _) async =>
          submission.envelope(200, submission.confirmation(request.data)),
    ]);
    final session = await submission.openController(drafts, adapter);
    await session.controller.submit();
    expect(drafts.draft.pushHandedOff, isFalse);
    expect(drafts.draft.pushSubscription, isNull);
    expect(drafts.draft.history.single.applicationToken, isNotEmpty);
  });
}
