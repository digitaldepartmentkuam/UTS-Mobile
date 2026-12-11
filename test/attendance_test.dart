import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';

import 'dart:async';

import 'package:flutter_application_1/core/platform/web_support.dart';

import 'helpers/attendance_device.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_panel.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_checkin_result.dart';

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_qr_scanner.dart';

class _Spec {
  const _Spec(this.status, this.body);
  final int status;
  final Object body;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.responses);
  final List<_Spec> responses;
  final List<RequestOptions> requests = [];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final spec = responses.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(spec.body),
      spec.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _AttendanceRepo
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  int checkins = 0;
  int statusLoads = 0;
  bool failStatus = false;
  bool? marked;
  int? serverStatus;
  Future<MyAttendanceStatus>? pendingStatus;
  CheckinResult receipt = const CheckinResult(
    status: 0,
    verdict: CheckinVerdict.present,
    previousStatus: null,
  );
  String? receivedCode;
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    statusLoads++;
    if (failStatus) throw const ScheduleFailure(503);
    final pending = pendingStatus;
    if (pending != null) return pending;
    return MyAttendanceStatusDto.fromJson({
      'marked': marked ?? (checkins > 0),
      'status': serverStatus ?? 0,
      'codeState': 'open',
      'codeWindowMin': 10,
    });
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) async {
    checkins++;
    receivedCode = code;
    return receipt;
  }

  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) async {
    checkins++;
    return receipt;
  }

  @override
  Future<StudentProfile> getStudent() => throw UnimplementedError();
  @override
  Future<List<AcademicTerm>> getTerms() => throw UnimplementedError();
  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) => throw UnimplementedError();
  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) => throw UnimplementedError();
  @override
  Future<Map<String, String>> getRooms() => throw UnimplementedError();
  @override
  Future<Map<String, String>> getTeachers() => throw UnimplementedError();
  @override
  Future<Map<String, String>> getGroups() => throw UnimplementedError();
}

class _PendingAttendanceRepo extends _AttendanceRepo {
  final pending = Completer<CheckinResult>();
  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => pending.future;
}

class _LostResponseRepo extends _AttendanceRepo {
  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) async {
    checkins++;
    throw TimeoutException('response lost');
  }
}

void main() {
  testWidgets('camera QR replaces the scanner with the shared result route', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channels = [
      MethodChannel('dev.steenbakker.mobile_scanner/scanner/method'),
      MethodChannel('dev.steenbakker.mobile_scanner/scanner/event'),
      MethodChannel('dev.steenbakker.mobile_scanner/scanner/deviceOrientation'),
    ];
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    final repository = _AttendanceRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const AttendanceQrScanner(sessionId: 'lesson'),
                  ),
                ),
                child: const Text('Open scanner'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open scanner'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final scanner = tester.widget<MobileScanner>(find.byType(MobileScanner));
    final raw = Uri.parse(AppConfig.qrOrigin)
        .replace(
          path: '/checkin',
          queryParameters: {'s': 'lesson', 't': 'ABCDEFGH_1234567'},
        )
        .toString();
    final capture = BarcodeCapture(barcodes: [Barcode(rawValue: raw)]);
    scanner.onDetect!(capture);
    scanner.onDetect!(capture);
    await tester.pumpAndSettle();
    expect(repository.checkins, 1);
    expect(find.byType(AttendanceCheckinResultScreen), findsOneWidget);
    expect(find.byType(AttendanceQrScanner), findsNothing);
    await tester.tap(find.byKey(const Key('attendance-result-done')));
    await tester.pumpAndSettle();
    expect(find.text('Open scanner'), findsOneWidget);
    expect(find.byType(AttendanceQrScanner), findsNothing);
  });

  test(
    'a new session drops cached marks and ignores an older status response',
    () async {
      final repository = _AttendanceRepo();
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(attendanceActionProvider.notifier)
          .submitQr('session', 'token');
      await container.read(attendanceStatusProvider('session').future);
      expect(container.read(confirmedAttendanceProvider), isNotEmpty);

      final late = Completer<MyAttendanceStatus>();
      repository.pendingStatus = late.future;
      final read = container
          .read(confirmedAttendanceProvider.notifier)
          .load('other');
      final coordinator = container.read(sessionCoordinatorProvider);
      coordinator.advance(coordinator.generation);
      await container.pump();
      expect(container.read(confirmedAttendanceProvider), isEmpty);
      expect(container.read(attendanceActionProvider), isEmpty);
      late.complete(
        MyAttendanceStatusDto.fromJson({'marked': true, 'status': 0}),
      );
      await read;
      expect(container.read(confirmedAttendanceProvider), isEmpty);
    },
  );

  test('a partial status response cannot be interpreted as a removed mark', () {
    expect(() => MyAttendanceStatusDto.fromJson({}), throwsFormatException);
    expect(
      () => MyAttendanceStatusDto.fromJson({'marked': true}),
      throwsFormatException,
    );
    expect(MyAttendanceStatusDto.fromJson({'marked': false}).marked, isFalse);
  });
  test(
    'lost PIN response checks the actual mark without repeating the POST',
    () async {
      final repository = _LostResponseRepo()..serverStatus = 2;
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(attendanceActionProvider.notifier)
          .submitPin('session', '0123');

      expect(repository.checkins, 1);
      expect(repository.statusLoads, 1);
      expect(
        container
            .read(attendanceActionProvider)['session']
            ?.value
            ?.verified
            ?.status,
        2,
      );
      expect(
        container.read(attendanceActionProvider)['session']?.value?.receipt,
        isNull,
      );
    },
  );

  test(
    'an unconfirmed POST only allows GET, and a later check can confirm it',
    () async {
      final repository = _LostResponseRepo()..marked = false;
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(attendanceActionProvider.notifier);
      await controller.submitPin('session', '0123');

      expect(
        container
            .read(attendanceActionProvider)['session']
            ?.value
            ?.verification,
        AttendanceVerification.unconfirmed,
      );
      expect(container.read(confirmedAttendanceProvider), isEmpty);
      await controller.submitPin('session', '0123');
      expect(repository.checkins, 1);

      repository.failStatus = true;
      await controller.checkStatus('session');
      expect(
        container
            .read(attendanceActionProvider)['session']
            ?.value
            ?.verification,
        AttendanceVerification.checkFailed,
      );

      repository
        ..failStatus = false
        ..marked = true
        ..serverStatus = 1;
      await controller.checkStatus('session');
      expect(
        container
            .read(attendanceActionProvider)['session']
            ?.value
            ?.verified
            ?.status,
        1,
      );
      expect(
        container.read(attendanceActionProvider)['session']?.value?.receipt,
        isNull,
      );
      expect(repository.checkins, 1);
      expect(repository.statusLoads, 3);
    },
  );

  test(
    'uncertainty with an empty session ID does not query an unrelated class',
    () async {
      final repository = _LostResponseRepo();
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(attendanceActionProvider.notifier);
      await controller.submitPin('', '0123');
      expect(
        container.read(attendanceActionProvider)['']?.value?.verification,
        AttendanceVerification.unconfirmed,
      );
      expect(repository.statusLoads, 0);
    },
  );

  test(
    'status refresh applies teacher changes and deletion in server order',
    () async {
      final repository = _AttendanceRepo();
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final cache = container.read(confirmedAttendanceProvider.notifier);
      await container
          .read(attendanceActionProvider.notifier)
          .submitQr('session', 'qr');
      await container.read(attendanceStatusProvider('session').future);
      expect(
        container.read(confirmedAttendanceProvider)['session']?.status,
        AttendanceCheckinStatus.present,
      );

      for (final (serverStatus, expected) in [
        (1, AttendanceCheckinStatus.absent),
        (2, AttendanceCheckinStatus.late),
        (0, AttendanceCheckinStatus.present),
      ]) {
        repository.serverStatus = serverStatus;
        await cache.refreshRecent();
        expect(container.read(confirmedAttendanceProvider)['session'], (
          status: expected,
          stale: false,
        ));
      }

      repository.failStatus = true;
      await cache.refreshRecent();
      expect(container.read(confirmedAttendanceProvider)['session'], (
        status: AttendanceCheckinStatus.present,
        stale: true,
      ));

      repository
        ..failStatus = false
        ..marked = false;
      await cache.refreshRecent();
      expect(container.read(confirmedAttendanceProvider), isEmpty);
      repository.marked = true;
      await cache.refreshRecent();
      expect(
        container.read(confirmedAttendanceProvider)['session']?.status,
        AttendanceCheckinStatus.present,
      );
    },
  );

  test('an older GET cannot overwrite an accepted check-in', () async {
    final previous = Completer<MyAttendanceStatus>();
    final repository = _AttendanceRepo()..pendingStatus = previous.future;
    final container = ProviderContainer(
      overrides: [
        attendanceCheckinRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final older = container
        .read(confirmedAttendanceProvider.notifier)
        .load('session');
    repository.pendingStatus = null;
    await container
        .read(attendanceActionProvider.notifier)
        .submitPin('session', '0123');
    await container.read(attendanceStatusProvider('session').future);
    previous.complete(
      MyAttendanceStatusDto.fromJson({'marked': true, 'status': 1}),
    );
    await older;
    expect(
      container.read(confirmedAttendanceProvider)['session']?.status,
      AttendanceCheckinStatus.present,
    );
  });

  testWidgets('PIN stays filled while the status is uncertain', (tester) async {
    final repository = _LostResponseRepo()..marked = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AttendancePanel(sessionId: 'session'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('attendance-pin-field'));
    await tester.enterText(field, '0123');
    await tester.pump();
    await tester.tap(find.byKey(const Key('attendance-pin-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(AttendanceCheckinResultScreen), findsOneWidget);
    expect(field, findsNothing);
    expect(find.byKey(const Key('attendance-pin-submit')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AttendanceCheckinResultScreen), findsNothing);
    expect(find.text('Current attendance status'), findsNothing);
    await tester.tap(find.text('Check status'));
    await tester.pumpAndSettle();

    repository
      ..marked = true
      ..serverStatus = 2;
    await tester.tap(find.byKey(const Key('attendance-check-status')));
    await tester.pumpAndSettle();
    expect(find.text('Current attendance status'), findsOneWidget);
    expect(find.text('Late'), findsOneWidget);
    expect(find.text('You’re checked in!'), findsNothing);
    expect(repository.checkins, 1);
    await tester.tap(find.byKey(const Key('attendance-result-done')));
    await tester.pumpAndSettle();
    expect(find.byType(AttendancePanel), findsOneWidget);
    expect(find.byType(AttendanceCheckinResultScreen), findsNothing);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final (viewport, dark) in [
      (const Size(320, 568), false),
      (const Size(568, 320), true),
      (const Size(1024, 1100), false),
    ]) {
      testWidgets(
        'shared result fits at 200% in ${locale.languageCode} on $viewport',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = viewport;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final repository = _AttendanceRepo()
            ..serverStatus = 2
            ..receipt = const CheckinResult(
              status: 2,
              verdict: CheckinVerdict.corrected,
              previousStatus: 1,
            );
          final container = ProviderContainer(
            overrides: [
              attendanceCheckinRepositoryProvider.overrideWithValue(repository),
            ],
          );
          addTearDown(container.dispose);
          await container
              .read(attendanceActionProvider.notifier)
              .submitQr('session', 'token');
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                locale: locale,
                theme: dark ? ThemeData.dark() : ThemeData.light(),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(2)),
                  child: child!,
                ),
                home: AttendanceCheckinResultScreen(
                  sessionId: 'session',
                  lesson: (
                    subject: List.filled(
                      viewport.width == 1024 ? 1 : 7,
                      'Длинное название дисциплины',
                    ).join(' '),
                    dateTime: '11.12.2026 · 09:00–09:50',
                    location: '301',
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final result = find.byType(AttendanceCheckinResultView);
          final l10n = AppLocalizations.of(tester.element(result))!;
          final header = tester.widget<UniversalAppBar>(
            find.byType(UniversalAppBar),
          );
          expect(header.showNotifications, isFalse);
          expect(
            find.byKey(const Key('universal-header-back')),
            findsOneWidget,
          );
          expect(
            tester.widget<Icon>(find.byIcon(Icons.schedule_outlined)).color,
            dark ? AppColors.warningContainer : AppColors.warningText,
          );
          expect(find.text(l10n.attendanceCorrected), findsOneWidget);
          final card = find.byType(StudentGlassCard);
          expect(
            find.descendant(
              of: card,
              matching: find.text(l10n.attendanceStatusLate),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: card,
              matching: find.text('11.12.2026 · 09:00–09:50'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: card,
              matching: find.text(
                l10n.attendancePreviousStatus(l10n.attendanceStatusAbsent),
              ),
            ),
            findsOneWidget,
          );
          final done = find.byKey(const Key('attendance-result-done'));
          if (viewport.width == 1024) {
            final scrollView = find.byType(SingleChildScrollView);
            expect(
              tester.getCenter(result).dy,
              closeTo(tester.getCenter(scrollView).dy, 1),
            );
          }
          await tester.ensureVisible(done);
          await tester.pumpAndSettle();
          expect(done.hitTestable(), findsOneWidget);
          expect(tester.getSize(done).width, tester.getSize(card).width);
          expect(tester.getSize(done).width, lessThanOrEqualTo(440));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('lesson start changes the UI while preserving server marks', (
    tester,
  ) async {
    final startsAt = DateTime(2026, 12, 11, 9);
    var now = startsAt.subtract(const Duration(minutes: 1));
    var marked = true;
    var serverStatus = 3;
    final l10n = lookupAppLocalizations(const Locale('en'));
    final container = ProviderContainer(
      overrides: [
        scheduleNowProvider.overrideWithValue(() => now),
        attendanceStatusProvider.overrideWith(
          (_, _) async => MyAttendanceStatusDto.fromJson({
            'marked': marked,
            'status': serverStatus,
            'codeState': 'notyet',
            'codeOpensAt': '2026-12-11 09:00',
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AttendancePanel(sessionId: 'session', startsAt: startsAt),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.attendanceLessonNotStarted), findsOneWidget);
    expect(find.text(l10n.attendanceStatusExcused), findsOneWidget);
    expect(find.textContaining('9:00'), findsOneWidget);

    serverStatus = 0;
    container.invalidate(attendanceStatusProvider('session'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.attendanceLessonNotStarted), findsNothing);
    expect(find.text(l10n.attendanceStatusPresent), findsOneWidget);
    expect(find.byKey(const Key('attendance-pin-field')), findsNothing);

    serverStatus = 3;
    container.invalidate(attendanceStatusProvider('session'));
    now = startsAt;
    await tester.pump(const Duration(minutes: 1));
    expect(find.text(l10n.attendanceLessonNotStarted), findsNothing);
    expect(find.text(l10n.attendanceStatusExcused), findsOneWidget);

    marked = false;
    container.invalidate(attendanceStatusProvider('session'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.attendanceNotMarked), findsOneWidget);
    expect(find.text(l10n.attendanceStatusExcused), findsNothing);
    expect(find.text(l10n.attendanceStatusAbsent), findsNothing);
  });

  testWidgets('PIN completion does not touch a disposed text controller', (
    tester,
  ) async {
    final repository = _PendingAttendanceRepo();
    final container = ProviderContainer(
      overrides: [
        attendanceCheckinRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AttendancePanel(sessionId: 'session')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('attendance-pin-field')),
      '0123',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('attendance-pin-submit')));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    repository.pending.complete(
      const CheckinResult(
        status: 1,
        verdict: CheckinVerdict.present,
        previousStatus: null,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('accepted PIN and QR survive a failed status refresh', () async {
    for (final useQr in [false, true]) {
      final repository = _AttendanceRepo()..failStatus = true;
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      final action = container.read(attendanceActionProvider.notifier);
      final result = await (useQr
          ? action.submitQr('session', 'token')
          : action.submitPin('session', '0123'));
      expect(result?.verdict, CheckinVerdict.present);
      await expectLater(
        container.read(attendanceStatusProvider('session').future),
        throwsA(isA<ScheduleFailure>()),
      );
      expect(
        container.read(attendanceActionProvider)['session']?.hasError,
        isFalse,
      );
      expect(
        container.read(attendanceStatusProvider('session')).hasError,
        isTrue,
      );
      expect(repository.checkins, 1);
      container.dispose();
    }
  });

  test('camera resource is disposed even if stopping fails', () async {
    var disposes = 0;
    final lease = CameraLease(
      stop: () async => throw StateError('stop failed'),
      disposeResource: () async => disposes++,
    );
    await expectLater(lease.close(), throwsStateError);
    await lease.close();
    expect(disposes, 1);
  });

  for (final failure in ['stop', 'submit', 'resume', 'none']) {
    test(
      'QR operation handles $failure and resumes only when needed',
      () async {
        final calls = <String>[];
        final future = runQrSubmission(
          stop: () async {
            calls.add('stop');
            if (failure == 'stop') throw StateError('stop');
          },
          submit: () async {
            calls.add('submit');
            if (failure == 'submit') throw StateError('submit');
            return failure == 'none';
          },
          resume: () async {
            calls.add('resume');
            if (failure == 'resume') throw StateError('resume');
          },
          isActive: () => true,
        );
        if (failure == 'none') {
          expect(await future, isTrue);
          expect(calls, ['stop', 'submit']);
        } else {
          await expectLater(future, throwsStateError);
          expect(calls.last, 'resume');
        }
      },
    );
  }

  test('QR does not submit or restart after disposal during stop', () async {
    var active = true;
    final calls = <String>[];
    final result = await runQrSubmission(
      stop: () async {
        active = false;
        calls.add('stop');
      },
      submit: () async {
        calls.add('submit');
        return false;
      },
      resume: () async {
        calls.add('resume');
      },
      isActive: () => active,
    );
    expect(result, isFalse);
    expect(calls, ['stop']);
  });

  test('QR does not restart after disposal during submission', () async {
    var active = true;
    var resumes = 0;
    await runQrSubmission(
      stop: () async {},
      submit: () async {
        active = false;
        throw StateError('disposed');
      },
      resume: () async => resumes++,
      isActive: () => active,
    ).catchError((Object _) => false);
    expect(resumes, 0);
  });

  test('parses MyStatusDTO and every code state', () {
    final status = MyAttendanceStatusDto.fromJson({
      'marked': true,
      'status': 1,
      'source': 2,
      'isMadeUp': false,
      'markedAt': '2026-10-30T09:01:00Z',
      'codeState': 'open',
      'codeWindowMin': 10,
      'codeOpensAt': '2026-10-30T09:00:00Z',
      'codeClosesAt': '2026-10-30T09:10:00Z',
      'codeSecondsToChange': 20,
    });
    expect(status.marked, isTrue);
    expect(status.codeSecondsToChange, 20);
    expect(AttendanceCodeState.fromServer('open'), AttendanceCodeState.open);
    expect(
      AttendanceCodeState.fromServer('notyet'),
      AttendanceCodeState.notYet,
    );
    expect(
      AttendanceCodeState.fromServer('closed'),
      AttendanceCodeState.closed,
    );
    expect(AttendanceCodeState.fromServer('off'), AttendanceCodeState.off);
    expect(
      AttendanceCodeState.fromServer('anything'),
      AttendanceCodeState.unavailable,
    );
  });

  test('preserves leading zero PIN and parses verdict', () async {
    final adapter = _Adapter([
      const _Spec(200, {
        'success': true,
        'data': {
          'status': 0,
          'verdict': 'present',
          'previousStatus': null,
          'askLocation': false,
        },
      }),
    ]);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final result = await attendanceTestRepository(dio)
        .checkinWithPin(sessionIdEnc: 'session', code: '0123');
    expect((adapter.requests.single.data as Map)['code'], '0123');
    expect(result.verdict, CheckinVerdict.present);
  });

  test('validates trusted QR, domain and lesson', () {
    final origin = Uri.parse('https://uts.example.kz');
    expect(
      AttendanceQrPayload.parse(
        raw: 'https://uts.example.kz/checkin?s=lesson&t=token',
        trustedOrigin: origin,
        expectedSessionId: 'lesson',
      )?.token,
      'token',
    );
    expect(
      AttendanceQrPayload.parse(
        raw: 'https://evil.example/checkin?s=lesson&t=token',
        trustedOrigin: origin,
        expectedSessionId: 'lesson',
      ),
      isNull,
    );
    expect(
      AttendanceQrPayload.parse(
        raw: 'https://uts.example.kz/checkin?s=other&t=token',
        trustedOrigin: origin,
        expectedSessionId: 'lesson',
      ),
      isNull,
    );
  });

  test('QR is remembered only when the scanner asks to', () {
    final gate = QrSubmissionGate();
    expect(gate.alreadyHandled('qr'), isFalse);
    gate.remember('qr');
    expect(gate.alreadyHandled('qr'), isTrue);
  });

  test('parses all supported verdicts', () {
    expect(CheckinVerdict.fromServer('present'), CheckinVerdict.present);
    expect(CheckinVerdict.fromServer('late'), CheckinVerdict.late);
    expect(CheckinVerdict.fromServer('already'), CheckinVerdict.already);
    expect(
      CheckinVerdict.fromServer('already-teacher'),
      CheckinVerdict.alreadyTeacher,
    );
    expect(CheckinVerdict.fromServer('corrected'), CheckinVerdict.corrected);
  });

  test('maps HTTP details and never retries POST automatically', () async {
    final adapter = _Adapter([
      const _Spec(400, {
        'message': 'Invalid',
        'details': {'code': 'bad-pin'},
      }),
    ]);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    try {
      await attendanceTestRepository(dio)
          .checkinWithPin(sessionIdEnc: 'session', code: '0000');
      fail('Expected failure');
    } on AttendanceFailure catch (error) {
      expect(error.statusCode, 400);
      expect(error.serverCode, 'bad-pin');
    }
    expect(adapter.requests, hasLength(1));
  });

  test(
    'controller refreshes server status after successful check-in',
    () async {
      final repository = _AttendanceRepo();
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await container.read(attendanceStatusProvider('session').future);
      await container
          .read(attendanceActionProvider.notifier)
          .submitPin('session', '0123');
      expect(repository.receivedCode, '0123');
      expect(repository.statusLoads, 2);
      expect(
        (await container.read(attendanceStatusProvider('session').future))
            .marked,
        isTrue,
      );
    },
  );

  test('camera lease stops and disposes exactly once', () async {
    var stops = 0;
    var disposes = 0;
    final lease = CameraLease(
      stop: () async => stops++,
      disposeResource: () async => disposes++,
    );
    await lease.close();
    await lease.close();
    expect(stops, 1);
    expect(disposes, 1);
  });

  testWidgets('web build shows a notice instead of the PIN check-in', (
    tester,
  ) async {
    debugSetWebApp(true);
    addTearDown(() => debugSetWebApp(null));
    final container = ProviderContainer(
      overrides: [
        attendanceCheckinRepositoryProvider.overrideWithValue(
          _PendingAttendanceRepo(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AttendancePanel(sessionId: 'session')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('attendance-web-unavailable')), findsOneWidget);
    expect(find.byKey(const Key('attendance-pin-field')), findsNothing);
    expect(find.byKey(const Key('attendance-pin-submit')), findsNothing);
  });
}
