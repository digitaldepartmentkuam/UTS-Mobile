import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/platform/mobile_host_channel.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_location_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_location.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_checkin_result.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/l10n/app_localizations_en.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_lock/lock_fixture.dart';

const _token = 'ABCDEFGH_1234567';
const _productionOrigin = 'https://uts.kuam.kz';
const _stagingOrigin = 'https://staging-mobile.uts.kuam.kz';
const _configuredApi = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: _productionOrigin,
);
const _configuredQr = String.fromEnvironment(
  'QR_ORIGIN',
  defaultValue: _configuredApi,
);
const _usingStaging = _configuredApi == _stagingOrigin;
const _environment = _usingStaging ? _stagingOrigin : _productionOrigin;
const _otherEnvironment = _usingStaging ? _productionOrigin : _stagingOrigin;
final _environmentLink = Uri.parse('$_environment/checkin?s=class&t=$_token');
final _foreignLink = Uri.parse(
  '$_otherEnvironment/checkin?s=foreign&t=$_token',
);
final _secondLink = _environmentLink.replace(
  queryParameters: {'s': 'second', 't': _token},
);
final _english = AppLocalizationsEn();

void main() {
  testWidgets(
    'cold link for $_environment reaches the existing attendance repository',
    (tester) async {
      final app = _TestApp();
      await app.mount(tester, initial: _environmentLink);
      expect(app.checkin.calls, [('class', _token)]);
    },
  );

  testWidgets('signed-out link opens login and survives one student login', (
    tester,
  ) async {
    final app = _TestApp()..auth.session = false;
    await app.mount(tester, initial: _environmentLink);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(app.checkin.calls, isEmpty);
    await tester.enterText(
      find.byKey(const Key('auth-username-field')),
      'student',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'password',
    );
    final button = find.byKey(const Key('auth-login-button'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await app.lockController.skipSetup();
    await tester.pumpAndSettle();
    expect(app.checkin.calls, [('class', _token)]);
  });

  testWidgets('link received in the public flow brings login to the front', (
    tester,
  ) async {
    final app = _TestApp()..auth.session = false;
    await app.mount(tester);
    unawaited(
      appNavigatorKey.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Public page')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await app.deliver(tester, _environmentLink);
    expect(find.text('Public page'), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(app.checkin.calls, isEmpty);
  });

  testWidgets('confirming exit from login discards a pending check-in', (
    tester,
  ) async {
    final app = _TestApp()..auth.session = false;
    await app.mount(tester, initial: _environmentLink);
    final platformCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      mobileHostChannel,
      (call) async {
        platformCalls.add(call);
        return null;
      },
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final dialog = find.byKey(const Key('app-exit-dialog'));
    expect(dialog, findsOneWidget);
    expect(
      platformCalls.where((call) => call.method == 'finishAndRemoveTask'),
      isEmpty,
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.text(_english.studentUiClose)),
    );
    await tester.pumpAndSettle();
    expect(
      platformCalls.where((call) => call.method == 'finishAndRemoveTask'),
      hasLength(1),
    );
    await app.login(tester);
    expect(app.checkin.calls, isEmpty);
  });

  testWidgets('canceling exit from login preserves a pending check-in', (
    tester,
  ) async {
    final app = _TestApp()..auth.session = false;
    await app.mount(tester, initial: _environmentLink);
    expect(await appNavigatorKey.currentState!.maybePop(), isTrue);
    await tester.pumpAndSettle();
    final dialog = find.byKey(const Key('app-exit-dialog'));
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.text(_english.studentUiCancel),
      ),
    );
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    await app.login(tester);
    expect(app.checkin.calls, [('class', _token)]);
  });

  testWidgets('native subscription respects the compile-time API environment', (
    tester,
  ) async {
    final app = _TestApp();
    await app.mount(tester, initial: _environmentLink);
    expect(AppConfig.qrOrigin, _configuredQr);
    final matching =
        _configuredApi == _configuredQr &&
        const [_productionOrigin, _stagingOrigin].contains(_configuredApi);
    expect(app.links.hasListener, matching);
    expect(app.checkin.calls, matching ? [('class', _token)] : isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(app.links.hasListener, isFalse);
  });

  testWidgets('running app accepts only links for $_environment', (
    tester,
  ) async {
    final app = _TestApp();
    await app.mount(tester);
    await app.deliver(tester, _foreignLink);
    expect(app.checkin.calls, isEmpty);
    await app.deliver(tester, _environmentLink);
    expect(app.checkin.calls, [('class', _token)]);
  });

  testWidgets('non-student login rejects the pending link', (tester) async {
    final app = _TestApp()
      ..auth.session = false
      ..auth.user = const AuthUser(userType: 'TEACHER');
    await app.mount(tester, initial: _environmentLink);
    await app.authController.login('teacher', 'password');
    await tester.pumpAndSettle();
    expect(
      app.container.read(authStateProvider).message,
      AuthMessage.notStudent,
    );
    expect(app.checkin.calls, isEmpty);
    app.auth.user = const AuthUser(userType: 'STUDENT');
    await app.login(tester);
    expect(app.checkin.calls, isEmpty);
  });

  testWidgets('locked startup waits until App Lock accepts the PIN', (
    tester,
  ) async {
    final app = _TestApp()
      ..lock.settings = const AppLockSettings(
        setupHandled: true,
        pinEnabled: true,
      );
    await app.mount(tester, initial: _environmentLink);
    expect(app.lockController.checkPin('0000'), completion(isFalse));
    await tester.pumpAndSettle();
    expect(app.checkin.calls, isEmpty);
    expect(await app.lockController.checkPin('1234'), isTrue);
    await tester.pumpAndSettle();
    expect(app.checkin.calls, [('class', _token)]);
  });

  testWidgets(
    'background links wait for resume and are processed once in order',
    (tester) async {
      final app = _TestApp();
      await app.mount(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await app.deliver(tester, _environmentLink);
      await app.deliver(tester, _secondLink);
      final duplicate = _environmentLink.replace(
        queryParameters: {'t': _token, 's': 'class'},
      );
      await app.deliver(tester, duplicate);
      expect(app.checkin.calls, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(app.checkin.calls, [('class', _token)]);
      await tester.tap(find.byKey(const Key('attendance-result-done')));
      await tester.pumpAndSettle();
      expect(app.checkin.calls, [('class', _token), ('second', _token)]);
      await app.deliver(tester, duplicate);
      expect(app.checkin.calls, hasLength(2));
    },
  );

  testWidgets('logout discards queued links and suppresses a late result', (
    tester,
  ) async {
    final app = _TestApp();
    final lateReply = app.checkin.pending = Completer<CheckinResult>();
    await app.mount(tester, initial: _environmentLink);
    await app.deliver(tester, _secondLink);
    expect(app.checkin.calls, [('class', _token)]);
    await app.authController.logout();
    await tester.pumpAndSettle();
    await app.login(tester);
    lateReply.complete(_acceptedWithLocation);
    await tester.pumpAndSettle();
    expect(app.checkin.calls, [('class', _token)]);
    expect(find.text(_english.attendanceLocationTitle), findsNothing);
    expect(app.location.calls, isEmpty);
  });

  testWidgets('session change discards a link held behind App Lock', (
    tester,
  ) async {
    final app = _TestApp()
      ..lock.settings = const AppLockSettings(
        setupHandled: true,
        pinEnabled: true,
      );
    await app.mount(tester, initial: _environmentLink);
    app.session.advance(app.session.generation);
    await app.deliver(tester, _secondLink);
    expect(await app.lockController.checkPin('1234'), isTrue);
    await tester.pumpAndSettle();
    expect(app.checkin.calls, isEmpty);
  });

  for (final (failure, message) in [
    (
      const AttendanceFailure(
        statusCode: 400,
        code: AttendanceFailureCode.stale,
      ),
      _english.attendanceStaleQr,
    ),
    (const AttendanceFailure(statusCode: 503), _english.attendanceServerError),
  ]) {
    testWidgets(
      'attendance failure is shown via the existing message: $message',
      (tester) async {
        final app = _TestApp()..checkin.failure = failure;
        await app.mount(tester, initial: _environmentLink);
        expect(app.checkin.calls, [('class', _token)]);
        expect(find.text(message), findsOneWidget);
        expect(app.location.calls, isEmpty);
      },
    );
  }

  testWidgets(
    'accepted QR keeps consent and sends the existing denied-location outcome',
    (tester) async {
      final app = _TestApp()..checkin.result = _acceptedWithLocation;
      await app.mount(tester, initial: _environmentLink);
      expect(find.text(_english.attendanceLocationTitle), findsOneWidget);
      expect(app.location.lookups, 0);
      await tester.tap(find.text(_english.attendanceLocationAllow));
      await tester.pumpAndSettle();
      expect(app.location.lookups, 1);
      expect(app.location.calls, [('class', AttendanceLocationStatus.denied)]);
      expect(app.checkin.calls, [('class', _token)]);
    },
  );

  testWidgets(
    'a definitive QR rejection can be retried on the same result screen',
    (tester) async {
      final app = _TestApp()
        ..checkin.failure = const AttendanceFailure(
          statusCode: 401,
          authorizationRefreshed: true,
          isRetryableCheckin: true,
        );
      await app.mount(tester, initial: _environmentLink);
      expect(find.byType(AttendanceCheckinResultScreen), findsOneWidget);
      expect(find.byKey(const Key('student-navigation-bar')), findsNothing);
      expect(
        find.text(_english.attendanceAuthorizationRefreshed),
        findsOneWidget,
      );
      expect(app.checkin.calls, hasLength(1));
      app.checkin.failure = null;
      await tester.tap(find.text(_english.retry));
      await tester.pumpAndSettle();
      expect(app.checkin.calls, hasLength(2));
      expect(find.byType(AttendanceCheckinResultScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('attendance-result-done')));
      await tester.pumpAndSettle();
      expect(find.byType(AttendanceCheckinResultScreen), findsNothing);
    },
  );

  testWidgets(
    'closing the first QR result keeps location running before the second link',
    (tester) async {
      final app = _TestApp()..checkin.result = _acceptedWithLocation;
      final firstLocation = app.location.pending =
          Completer<AttendanceLocation>();
      await app.mount(tester, initial: _environmentLink);
      await tester.tap(find.text(_english.attendanceLocationAllow));
      await tester.pumpAndSettle();
      await app.deliver(tester, _secondLink);
      await tester.tap(find.byKey(const Key('attendance-result-done')));
      await tester.pumpAndSettle();
      expect(app.checkin.calls, [('class', _token)]);
      expect(app.location.calls, isEmpty);

      app.location.pending = null;
      firstLocation.complete(
        const AttendanceLocation(AttendanceLocationStatus.denied),
      );
      await tester.pumpAndSettle();
      expect(app.checkin.calls, [('class', _token), ('second', _token)]);
      await tester.tap(find.text(_english.attendanceLocationAllow));
      await tester.pumpAndSettle();
      expect(app.location.calls, [
        ('class', AttendanceLocationStatus.denied),
        ('second', AttendanceLocationStatus.denied),
      ]);
      expect(find.text(_english.attendanceLocationNotSaved), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(find.text(_english.attendancePresent), findsNothing);
      expect(find.byKey(const Key('attendance-result-done')), findsOneWidget);
    },
  );

  test('App Link validation accepts only the issued HTTPS attendance format', () {
    final origin = Uri.parse(_environment);
    AttendanceQrPayload? parse(String url) {
      final uri = Uri.tryParse(url);
      return uri == null
          ? null
          : AttendanceQrPayload.parseAppLink(uri, trustedOrigin: origin);
    }

    final qr = parse('$_environment/checkin?s=encoded%2B%2F%3D&t=$_token');
    expect(qr?.sessionIdEnc, 'encoded+/=');
    expect(qr?.token, _token);
    for (final rejected in [
      'not a URL',
      '/checkin?s=class&t=$_token',
      '${_environment.replaceFirst('https:', 'http:')}/checkin?s=class&t=$_token',
      'https://unknown.test/checkin?s=class&t=$_token',
      'https://staging.test/checkin?s=class&t=$_token',
      _foreignLink.toString(),
      '$_environment:447/checkin?s=class&t=$_token',
      '${_environment.replaceFirst('://', '://someone@')}/checkin?s=class&t=$_token',
      '$_environment/event-checkin?s=class&t=$_token',
      '$_environment/checkin/extra?s=class&t=$_token',
      '$_environment/checkin?s=class&t=$_token#fragment',
      '$_environment/checkin?t=$_token',
      '$_environment/checkin?s=%20&t=$_token',
      '$_environment/checkin?s=class',
      '$_environment/checkin?s=class&t=',
      '$_environment/checkin?s=class&t=short',
      '$_environment/checkin?s=class&t=ABCDEFGH%2B1234567',
      '$_environment/checkin?s=class&t=$_token%0A',
      '$_environment/checkin?s=%FF&t=$_token',
      '$_environment/checkin?s=class&t=$_token&t=$_token',
    ]) {
      expect(parse(rejected), isNull, reason: rejected);
    }
  });

  for (final origin in [_productionOrigin, _stagingOrigin]) {
    test('matching origins allow $origin with or without a final slash', () {
      for (final (apiUrl, qrUrl) in [
        (origin, origin),
        ('$origin/', origin),
        (origin, '$origin/'),
        ('$origin:443/', '$origin/'),
        (origin.toUpperCase(), origin),
      ]) {
        expect(
          AppConfig.attendanceAppLinkOrigin(apiUrl: apiUrl, qrUrl: qrUrl),
          Uri.parse(origin),
        );
      }
    });

    test('invalid origin on either side disables App Links for $origin', () {
      for (final invalid in [
        origin.replaceFirst('https:', 'http:'),
        '$origin:444',
        '$origin:',
        '$origin/checkin',
        '$origin/subpath/..',
        '$origin//',
        '$origin/?value=1',
        '$origin?',
        '$origin/#fragment',
        '$origin#',
        origin.replaceFirst('://', '://user@'),
        origin.replaceFirst('://', '://@'),
        origin.replaceFirst('.kuam.kz', '.\u212Auam.kz'),
        '$origin ',
      ]) {
        expect(
          AppConfig.attendanceAppLinkOrigin(apiUrl: invalid, qrUrl: origin),
          isNull,
          reason: invalid,
        );
        expect(
          AppConfig.attendanceAppLinkOrigin(apiUrl: origin, qrUrl: invalid),
          isNull,
          reason: invalid,
        );
      }
    });
  }

  test('mixed and unknown environments disable App Links', () {
    for (final (apiUrl, qrUrl) in const [
      (_productionOrigin, _stagingOrigin),
      (_stagingOrigin, _productionOrigin),
      (_productionOrigin, 'https://staging.test'),
      ('https://staging.test', _productionOrigin),
      ('https://staging.test', 'https://staging.test'),
    ]) {
      expect(
        AppConfig.attendanceAppLinkOrigin(apiUrl: apiUrl, qrUrl: qrUrl),
        isNull,
      );
    }
  });

  test('in-app scanner follows QR_ORIGIN and keeps checking the lesson', () {
    final trustedOrigin = AppConfig.attendanceQrScanOrigin()!;
    expect(trustedOrigin, Uri.parse(_environment));
    expect(
      AttendanceQrPayload.parse(
        raw: _environmentLink.toString(),
        trustedOrigin: trustedOrigin,
        expectedSessionId: 'class',
      )?.token,
      _token,
    );
    expect(
      AttendanceQrPayload.parse(
        raw: _foreignLink.toString(),
        trustedOrigin: trustedOrigin,
        expectedSessionId: 'foreign',
      ),
      isNull,
    );
  });

  test('scanner disables trust when release API and QR disagree', () {
    for (final (api, qr) in const [
      (_productionOrigin, _stagingOrigin),
      (_stagingOrigin, _productionOrigin),
      (_productionOrigin, 'https://uts.kuam.kz/checkin'),
      (_productionOrigin, 'http://127.0.0.1:5000'),
    ]) {
      expect(AppConfig.attendanceQrScanOrigin(apiUrl: api, qrUrl: qr), isNull);
    }
    expect(
      AppConfig.attendanceQrScanOrigin(
        apiUrl: 'http://localhost:5173',
        qrUrl: 'http://localhost:5173/',
      ),
      Uri.parse('http://localhost:5173'),
    );
    expect(
      AppConfig.attendanceQrScanOrigin(
        apiUrl: 'http://localhost:5173',
        qrUrl: 'http://localhost:5000',
      ),
      isNull,
    );
  });

  test(
    'in-app scanner still binds to the selected lesson and a local QR origin',
    () {
      const raw = 'http://localhost:5173/checkin?s=class&t=scanner-fixture';
      final localOrigin = Uri.parse('http://localhost:5173');
      expect(
        AttendanceQrPayload.parse(
          raw: raw,
          trustedOrigin: localOrigin,
          expectedSessionId: 'class',
        )?.token,
        'scanner-fixture',
      );
      expect(
        AttendanceQrPayload.parse(
          raw: raw,
          trustedOrigin: localOrigin,
          expectedSessionId: 'other',
        ),
        isNull,
      );
    },
  );
}

const _accepted = CheckinResult(
  status: 0,
  verdict: CheckinVerdict.present,
  previousStatus: null,
);
const _acceptedWithLocation = CheckinResult(
  status: 0,
  verdict: CheckinVerdict.present,
  previousStatus: null,
  askLocation: true,
);

class _TestApp {
  _TestApp() {
    container = ProviderContainer(
      overrides: [
        sessionCoordinatorProvider.overrideWithValue(session),
        authRepositoryProvider.overrideWithValue(auth),
        appLockRepositoryProvider.overrideWithValue(lock),
        biometricServiceProvider.overrideWithValue(FakeBiometrics()),
        attendanceCheckinRepositoryProvider.overrideWithValue(checkin),
        attendanceLocationRepositoryProvider.overrideWithValue(location),
        attendanceLocationServiceProvider.overrideWithValue(location),
        scheduleRepositoryProvider.overrideWithValue(LockScheduleRepository()),
      ],
    );
  }

  final session = SessionCoordinator();
  late final auth = _AuthRepository(session);
  final lock = FakeLockRepository(
    settings: const AppLockSettings(setupHandled: true),
  );
  final checkin = _CheckinRepository();
  final location = _DeniedLocation();
  final links = StreamController<Uri>();
  late final ProviderContainer container;
  AuthController get authController =>
      container.read(authStateProvider.notifier);
  AppLockController get lockController =>
      container.read(appLockControllerProvider.notifier);

  Future<void> mount(WidgetTester tester, {Uri? initial}) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.platformDispatcher.localeTestValue = const Locale('en');
    if (initial != null) links.add(initial);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      tester.binding.platformDispatcher.clearLocaleTestValue();
      unawaited(links.close());
      container.dispose();
      await session.dispose();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: UtsApp(attendanceLinks: links.stream),
      ),
    );
    await _pumpCheckin(tester);
  }

  Future<void> login(WidgetTester tester) async {
    await authController.login('student', 'password');
    await tester.pumpAndSettle();
    if (container.read(appLockControllerProvider).stage == AppLockStage.setup) {
      await lockController.skipSetup();
    }
    await tester.pumpAndSettle();
  }

  Future<void> deliver(WidgetTester tester, Uri uri) async {
    links.add(uri);
    await _pumpCheckin(tester);
  }

  Future<void> _pumpCheckin(WidgetTester tester) async {
    if (checkin.pending?.isCompleted == false) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }
}

class _AuthRepository extends LockAuthRepository {
  _AuthRepository(this.coordinator);
  final SessionCoordinator coordinator;

  @override
  Future<void> clearLocalSession() {
    coordinator.advance(coordinator.generation);
    return super.clearLocalSession();
  }
}

class _CheckinRepository implements AttendanceCheckinRepository {
  final calls = <(String, String)>[];
  CheckinResult result = _accepted;
  AttendanceFailure? failure;
  Completer<CheckinResult>? pending;

  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) async {
    calls.add((sessionIdEnc, token));
    final rejection = failure;
    if (rejection != null) throw rejection;
    return pending?.future ?? result;
  }

  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async =>
      const MyAttendanceStatus(
        marked: true,
        status: 0,
        source: null,
        isMadeUp: false,
        markedAt: null,
        codeState: AttendanceCodeState.open,
        codeWindowMin: 0,
        codeOpensAt: null,
        codeClosesAt: null,
        codeSecondsToChange: null,
      );

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => throw UnsupportedError('PIN is outside the App Link flow');
}

class _DeniedLocation
    implements AttendanceLocationService, AttendanceLocationRepository {
  int lookups = 0;
  Completer<AttendanceLocation>? pending;
  final calls = <(String, AttendanceLocationStatus)>[];

  @override
  bool get isForeground => true;

  @override
  Future<AttendanceLocation> locate() async {
    lookups++;
    return pending?.future ??
        const AttendanceLocation(AttendanceLocationStatus.denied);
  }

  @override
  void cancel() {}

  @override
  Future<AttendanceLocationReceipt> sendLocation({
    required String sessionIdEnc,
    required AttendanceLocation location,
  }) async {
    calls.add((sessionIdEnc, location.status));
    return const AttendanceLocationReceipt(saved: false);
  }
}
