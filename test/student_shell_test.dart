import 'dart:async';

import 'package:flutter_application_1/app/app_header_actions.dart';
import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/features/student/academic_calendar/application/academic_calendar_controller.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/academic_calendar_screen.dart';

import 'academic_calendar/calendar_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/account_profile.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/core/platform/mobile_host_channel.dart';
import 'package:flutter_application_1/core/config/app_config_repository.dart';
import 'package:flutter_application_1/app/app_route_names.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_application_1/features/maintenance/application/maintenance_controller.dart';
import 'package:flutter_application_1/features/maintenance/presentation/maintenance_gate.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart'
    show
        attendanceCheckinRepositoryProvider,
        scheduleReferenceRepositoryProvider;
import 'package:flutter_application_1/features/student/profile/application/profile_photo_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo_repository.dart';
import 'package:flutter_application_1/features/student/profile/presentation/student_profile_screen.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_detail_screens.dart';
import 'package:flutter_application_1/features/student/profile/presentation/mobile_sessions_screen.dart';
import 'package:flutter_application_1/features/student/shell/presentation/floating_glass_dock.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/schedule_screen.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_summary_screen.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell.dart';
import 'package:flutter_application_1/features/student/home/presentation/editable_dashboard_services.dart';
import 'package:flutter_application_1/features/student/remote_courses/application/remote_courses_providers.dart';
import 'package:flutter_application_1/features/student/home/presentation/student_dashboard_screen.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/shared/widgets/swipe_tab_stack.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/remote_courses_screen.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/remote_course_screen.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/remote_work_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/fold_groups.dart';
import 'package:flutter_application_1/shared/widgets/language_selector_button.dart';
import 'package:flutter_application_1/shared/widgets/quick_settings_sheet.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'package:flutter_application_1/features/student/attestation/application/grades_providers.dart';
import 'package:flutter_application_1/features/student/attestation/data/grades_dto.dart';
import 'package:flutter_application_1/features/student/attestation/domain/attestation_models.dart';
import 'package:flutter_application_1/features/student/attestation/domain/grades_repository.dart';
import 'package:flutter_application_1/features/student/attestation/presentation/attestation_screen.dart';
import 'package:flutter_application_1/features/student/grade_journal/domain/grade_journal_models.dart';
import 'package:flutter_application_1/features/student/grade_journal/presentation/grade_journal_screen.dart';

import 'package:flutter_application_1/features/student/documents/application/documents_providers.dart';
import 'package:flutter_application_1/features/student/documents/presentation/documents_screen.dart';

import 'documents/documents_fixture.dart';
import 'grades/grades_fixture.dart';
import 'support/notifications_fakes.dart';
import 'remote_courses/remote_courses_fake.dart';

/// The dock stays on screen. This only settles animations before a tap.
Future<void> _revealDock(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<void> _scrollVisibleContent(WidgetTester tester) async {
  final scrollables = find.byType(Scrollable);
  final count = tester.widgetList(scrollables).length;
  for (var i = 0; i < count; i++) {
    final finder = scrollables.at(i);
    if (finder.hitTestable().evaluate().isEmpty) continue;
    final state = tester.state<ScrollableState>(finder);
    if (state.position.axis != Axis.vertical ||
        state.position.maxScrollExtent <= 0) {
      continue;
    }
    await tester.drag(finder, const Offset(0, -480));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void _expectDockReachable() {
  expect(
    find.byKey(const Key('student-tab-home')).hitTestable(),
    findsOneWidget,
  );
  expect(
    find.byKey(const Key('student-tab-profile')).hitTestable(),
    findsOneWidget,
  );
  expect(
    find.byKey(const Key('student-tab-more')).hitTestable(),
    findsOneWidget,
  );
}

Future<void> _openProfileSection(WidgetTester tester, String key) async {
  final section = find.byKey(Key(key));
  await tester.scrollUntilVisible(
    section,
    220,
    scrollable: find
        .descendant(
          of: find.byType(StudentProfileScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: section, matching: find.byType(InkWell)).first,
  );
  await tester.pumpAndSettle();
}

Future<void> _openScheduleFromMore(WidgetTester tester) async {
  await _revealDock(tester);
  await tester.tap(find.byKey(const Key('student-tab-more')));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.calendar_month_outlined).last);
  await tester.pumpAndSettle();
}

StudentDashboardScreen _dashboard(WidgetTester tester) => tester.widget(
  find.byType(StudentDashboardScreen, skipOffstage: false),
);

/// Android reports a swipe from the edge of the screen.
Future<void> _systemSwipe(
  WidgetTester tester,
  String method, [
  double? progress,
]) =>
    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.backGesture.name,
      SystemChannels.backGesture.codec.encodeMethodCall(
        MethodCall(
          method,
          progress == null
              ? null
              : {
                  'touchOffset': [5.0, 300.0],
                  'progress': progress,
                  'swipeEdge': 0,
                },
        ),
      ),
      (_) {},
    );

class _AuthRepo implements AuthRepository {
  int logoutCalls = 0;
  int logoutAllCalls = 0;
  int logoutOthersCalls = 0;
  int clearCalls = 0;
  @override
  Future<AuthUser?> restoreSession() => getCurrentUser();
  @override
  Future<AuthUser> getCurrentUser() async => const AuthUser(
    userType: 'STUDENT',
    fullName: 'Test Student',
    username: 'student-login',
  );
  @override
  Future<AuthUser> login(String username, String password) => getCurrentUser();
  @override
  Future<void> logout() async {
    logoutCalls++;
  }

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {}

  @override
  Future<void> clearLocalSession() async {
    clearCalls++;
  }

  @override
  Future<List<MobileSession>> getMobileSessions() async => const [];
  @override
  Future<void> revokeMobileSession(String sessionIdEnc) async {}
  @override
  Future<void> logoutAll(String currentPassword) async {
    logoutAllCalls++;
  }

  @override
  Future<void> logoutOthers(String currentPassword) async {
    logoutOthersCalls++;
  }
}

class _ScheduleRepo
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  _ScheduleRepo({this.rows = const []});

  final List<Map<String, Object?>> rows;
  int gridCalls = 0;
  int studentCalls = 0;
  int termCalls = 0;
  int referenceCalls = 0;
  int attendanceCalls = 0;
  @override
  Future<StudentProfile> getStudent() async {
    studentCalls++;
    return const StudentProfile(
      idEnc: 'student',
      fullName: 'Test Student',
      groupIdEnc: 'group',
      groupName: 'БЖр-32',
      subgroupIdsEnc: {},
    );
  }

  @override
  Future<List<AcademicTerm>> getTerms() async {
    termCalls++;
    return [
      AcademicTerm(
        idEnc: 'term',
        name: '1 семестр',
        startDate: DateTime(2026, 9, 1),
        endDate: DateTime(2026, 12, 31),
        weeksCount: 18,
        isActive: true,
      ),
    ];
  }

  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) async {
    gridCalls++;
    return TimetableGridDto.fromJson({
      'weekNo': week,
      'dates': [
        '2026-10-26',
        '2026-10-27',
        '2026-10-28',
        '2026-10-29',
        '2026-10-30',
        '2026-10-31',
      ],
      'sessions': rows,
    });
  }

  @override
  Future<Map<String, String>> getGroups() async {
    referenceCalls++;
    return {'group': 'БЖр-32'};
  }

  @override
  Future<Map<String, String>> getRooms() async {
    referenceCalls++;
    return {};
  }

  @override
  Future<Map<String, String>> getTeachers() async {
    referenceCalls++;
    return {};
  }

  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) async {
    referenceCalls++;
    return SubjectReferencePage(
      items: const {},
      pageNumber: pageNumber,
      pageSize: pageSize,
      totalCount: 0,
    );
  }

  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    attendanceCalls++;
    return MyAttendanceStatusDto.fromJson({
      'marked': false,
      'codeState': 'off',
      'codeWindowMin': 0,
    });
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => throw UnimplementedError();
  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) => throw UnimplementedError();
}

class _SummaryRepo implements AttendanceSummaryRepository {
  int calls = 0;
  @override
  Future<MyAttendanceSummary> getMySummary(String termIdEnc) async {
    calls++;
    return MyAttendanceSummaryDto.fromJson({
      'termID_Enc': termIdEnc,
      'subjects': const [],
      'absences': const [],
    });
  }
}

class _PhotoRepo implements ProfilePhotoRepository {
  @override
  Future<void> delete() async {}
  @override
  Future<Uint8List> getPhoto(String fileName) async => Uint8List(0);
  @override
  Future<ProfilePhotoRequirement> getState() async =>
      const ProfilePhotoRequirement(replacementRequired: false);
  @override
  Future<void> upload(ProfilePhotoFile file) async {}
}

class _PrivacyMaintenance extends MaintenanceController {
  @override
  MaintenanceState build() => const MaintenanceState();

  void setActive(bool active) {
    state = MaintenanceState(
      phase: active ? MaintenancePhase.active : MaintenancePhase.open,
      window: MaintenanceWindow(isActive: active),
    );
  }
}

class _GradesRepo implements GradesRepository {
  @override
  Future<AttestationOverview> fetchAttestation({String? termIdEnc}) async =>
      parseAttestation(gradesData());

  @override
  Future<GradeJournal> fetchJournal({
    required String subjectIdEnc,
    String? termIdEnc,
  }) async => parseJournal(journalData());
}

Future<(ProviderContainer, _AuthRepo, _ScheduleRepo, _SummaryRepo)> _pumpShell(
  WidgetTester tester, {
  bool calendar = false,
  List<Map<String, Object?>> scheduleRows = const [],
  FakeRemoteCoursesRepository? remoteCourses,
  _PrivacyMaintenance? maintenance,
  GradesRepository? grades,
  FakeDocumentsRepository? documents,
}) async {
  SharedPreferences.setMockInitialValues({});
  final auth = _AuthRepo();
  final schedule = _ScheduleRepo(rows: scheduleRows);
  final summary = _SummaryRepo();
  final container = ProviderContainer(
    overrides: [
      if (calendar) ...[
        calendarYearsProvider.overrideWith(
          (ref) async => [const CalendarYear('enc-year-2026', '2026–2027')],
        ),
        calendarTypesProvider.overrideWith((ref) async => sampleTypes()),
        academicCalendarProvider.overrideWith(
          (ref, year) async => sampleCalendar(),
        ),
      ],
      authRepositoryProvider.overrideWithValue(auth),
      if (maintenance != null)
        maintenanceProvider.overrideWith(() => maintenance),
      notificationsRepositoryProvider.overrideWithValue(
        FakeNotificationsRepository(),
      ),
      scheduleRepositoryProvider.overrideWithValue(schedule),
      // Inside the term of _ScheduleRepo, with weeks left on both sides.
      scheduleNowProvider.overrideWithValue(() => DateTime(2026, 12, 2, 12)),
      attendanceCheckinRepositoryProvider.overrideWithValue(schedule),
      if (scheduleRows.isNotEmpty)
        scheduleReferenceRepositoryProvider.overrideWithValue(schedule),
      attendanceSummaryRepositoryProvider.overrideWithValue(summary),
      profilePhotoRepositoryProvider.overrideWithValue(_PhotoRepo()),
      if (remoteCourses != null)
        remoteCoursesRepositoryProvider.overrideWithValue(remoteCourses),
      if (grades != null) gradesRepositoryProvider.overrideWithValue(grades),
      if (documents != null)
        documentsRepositoryProvider.overrideWithValue(documents),
    ],
  );
  await container.read(authStateProvider.notifier).checkSession();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          builder: (_, child) => AppHeaderActions(
            child: maintenance == null
                ? child!
                : MaintenanceGate(recovering: false, child: child!),
          ),
          locale: ref.watch(localeProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routes: {
            studentShellRouteName: (_) => const StudentShell(),
            '/student-login': (_) => const Scaffold(key: Key('login-screen')),
          },
          home: const StudentShell(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, auth, schedule, summary);
}

void main() {
  testWidgets(
    'preview privacy follows the profile and keeps its nested route',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(mobileHostChannel, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(mobileHostChannel, null),
      );
      final maintenance = _PrivacyMaintenance();
      final (container, _, _, _) = await _pumpShell(
        tester,
        maintenance: maintenance,
      );
      addTearDown(container.dispose);
      Iterable<Object?> settings() => calls
          .where((call) => call.method == 'setProfilePrivacy')
          .map((call) => call.arguments);
      expect(settings(), isEmpty);

      await tester.tap(find.byKey(const Key('student-tab-profile')));
      await tester.pumpAndSettle();
      expect(settings(), [true]);

      final document = find.byKey(const Key('profile-identity-document'));
      await tester.scrollUntilVisible(
        document,
        220,
        scrollable: find
            .descendant(
              of: find.byType(StudentProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await Scrollable.ensureVisible(tester.element(document), alignment: .4);
      await tester.pumpAndSettle();
      await tester.tap(document);
      await tester.pumpAndSettle();
      final screen = tester.element(find.byType(ProfileDocumentScreen));
      expect(settings(), [true]);

      void background() {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      }

      void foreground() {
        for (final state in [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      }

      for (var i = 0; i < 2; i++) {
        calls.clear();
        background();
        expect(calls, isEmpty);
        foreground();
        await tester.pumpAndSettle();
        expect(calls.map((call) => call.method), ['profilePrivacyFrameReady']);
        expect(
          tester.element(find.byType(ProfileDocumentScreen)),
          same(screen),
        );
      }

      final root = Navigator.of(screen, rootNavigator: true);
      unawaited(
        showDialog<void>(
          context: screen,
          builder: (_) => const AlertDialog(content: Text('Profile dialog')),
        ),
      );
      await tester.pumpAndSettle();
      expect(settings(), isEmpty);
      root.pop();
      await tester.pumpAndSettle();

      unawaited(
        root.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Other page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(settings(), [false]);
      root.pop();
      await tester.pumpAndSettle();
      expect(settings(), [false, true]);
      expect(tester.element(find.byType(ProfileDocumentScreen)), same(screen));

      final module = Navigator.of(screen);
      unawaited(module.push(notificationsRoute()));
      await tester.pumpAndSettle();
      expect(settings(), [false, true, false]);
      module.pop();
      await tester.pumpAndSettle();
      expect(settings(), [false, true, false, true]);

      maintenance.setActive(true);
      await tester.pumpAndSettle();
      expect(find.byType(MaintenanceScreen), findsOneWidget);
      expect(settings(), [false, true, false, true, false]);
      maintenance.setActive(false);
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(ProfileDocumentScreen)), same(screen));
      expect(settings(), [false, true, false, true, false, true]);

      await tester.tap(find.byKey(const Key('student-tab-home')));
      await tester.pumpAndSettle();
      expect(settings(), [false, true, false, true, false, true, false]);
      calls.clear();
      background();
      foreground();
      await tester.pumpAndSettle();
      expect(
        calls.where((call) => call.method.startsWith('profilePrivacy')),
        isEmpty,
      );
    },
  );

  testWidgets('system Back returns from root tabs and confirms exit at Home', (
    tester,
  ) async {
    final platformCalls = <MethodCall>[];
    final taskRemovals = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      mobileHostChannel,
      (call) async {
        if (call.method == 'finishAndRemoveTask') taskRemovals.add(call);
        return null;
      },
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call);
        return null;
      },
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final (container, auth, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    final authBefore = container.read(authStateProvider);
    final dock = find.byType(FloatingGlassDock);
    final dialog = find.byKey(const Key('app-exit-dialog'));

    for (final (tab, index) in [('more', 1), ('profile', 2)]) {
      await tester.tap(find.byKey(Key('student-tab-$tab')));
      await tester.pumpAndSettle();
      expect(tester.widget<FloatingGlassDock>(dock).selectedIndex, index);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(tester.widget<FloatingGlassDock>(dock).selectedIndex, 0);
      expect(dialog, findsNothing);
    }

    expect(taskRemovals, isEmpty);
    expect(
      platformCalls
          .lastWhere(
            (call) => call.method == 'SystemNavigator.setFrameworkHandlesBack',
          )
          .arguments,
      isTrue,
    );
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(taskRemovals, isEmpty);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(dialog))!;
    await tester.tap(
      find.descendant(of: dialog, matching: find.text(l10n.studentUiClose)),
    );
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(taskRemovals, hasLength(1));
    expect(container.read(authStateProvider), same(authBefore));
    expect([
      auth.logoutCalls,
      auth.logoutAllCalls,
      auth.logoutOthersCalls,
      auth.clearCalls,
    ], everyElement(0));
  });

  testWidgets('system Back closes modals before the Home inbox', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('notification-bell')));
    await tester.pumpAndSettle();
    final inbox = find.byType(NotificationsScreen);
    final inboxContext = tester.element(inbox);

    final dialog = showDialog<void>(
      context: inboxContext,
      useRootNavigator: false,
      builder: (_) => const AlertDialog(title: Text('Module dialog')),
    );
    await tester.pumpAndSettle();
    final sheet = showModalBottomSheet<void>(
      context: inboxContext,
      useRootNavigator: true,
      builder: (_) => const Text('Root sheet'),
    );
    await tester.pumpAndSettle();

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    await sheet;
    expect(find.text('Root sheet'), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    await dialog;
    expect(find.byType(AlertDialog), findsNothing);
    expect(inbox, findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(inbox, findsNothing);
    expect(
      tester
          .widget<FloatingGlassDock>(find.byType(FloatingGlassDock))
          .selectedIndex,
      0,
    );
  });

  testWidgets(
    'Android predictive Back gives the root sheet priority over the module route',
    (tester) async {
      final (container, _, _, _) = await _pumpShell(tester);
      addTearDown(container.dispose);
      await tester.tap(find.byKey(const Key('notification-bell')));
      await tester.pumpAndSettle();
      final inbox = find.byType(NotificationsScreen);
      final inboxContext = tester.element(inbox);
      final route = ModalRoute.of(inboxContext)!;

      Future<void> gesture(MethodCall call) =>
          tester.binding.defaultBinaryMessenger.handlePlatformMessage(
            SystemChannels.backGesture.name,
            SystemChannels.backGesture.codec.encodeMethodCall(call),
            (_) {},
          );
      const start = MethodCall('startBackGesture', {
        'touchOffset': [5.0, 300.0],
        'progress': 0.0,
        'swipeEdge': 0,
      });

      await gesture(start);
      expect(route.popGestureInProgress, isTrue);
      await gesture(const MethodCall('cancelBackGesture'));
      await tester.pumpAndSettle();
      expect(inbox, findsOneWidget);

      final sheet = showModalBottomSheet<void>(
        context: inboxContext,
        useRootNavigator: true,
        builder: (_) => const Text('Root sheet'),
      );
      await tester.pumpAndSettle();
      await gesture(start);
      expect(route.popGestureInProgress, isFalse);
      await gesture(const MethodCall('commitBackGesture'));
      await tester.pumpAndSettle();
      expect(find.text('Root sheet'), findsNothing);
      await sheet;
      expect(inbox, findsOneWidget);

      await gesture(start);
      expect(route.popGestureInProgress, isTrue);
      await gesture(const MethodCall('commitBackGesture'));
      await tester.pumpAndSettle();
      expect(inbox, findsNothing);
    },
  );
  int selectedTab(WidgetTester tester) => tester
      .widget<FloatingGlassDock>(find.byType(FloatingGlassDock))
      .selectedIndex;

  testWidgets('a swipe goes through the tabs and stops at the ends', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    Future<void> swipe(double dx) async {
      await tester.dragFrom(const Offset(400, 300), Offset(dx, 0));
      await tester.pumpAndSettle();
    }

    await swipe(350);
    expect(selectedTab(tester), 0);
    // Too short: it returns.
    await swipe(-120);
    expect(selectedTab(tester), 0);
    await swipe(-380);
    expect(selectedTab(tester), 1);
    await swipe(-380);
    expect(selectedTab(tester), 2);
    expect(find.byType(StudentProfileScreen).hitTestable(), findsOneWidget);
    await swipe(-380);
    expect(selectedTab(tester), 2);
    await swipe(380);
    expect(selectedTab(tester), 1);
    expect(find.byType(StudentProfileScreen), findsNothing);
  });

  testWidgets('the next tab follows the finger; a profile in sight is private', (
    tester,
  ) async {
    final privacy = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(mobileHostChannel, (call) async {
      if (call.method == 'setProfilePrivacy') privacy.add(call.arguments);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(mobileHostChannel, null),
    );
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-more')));
    await tester.pumpAndSettle();

    final finger = await tester.startGesture(const Offset(400, 300));
    await finger.moveBy(const Offset(-40, 0));
    await finger.moveBy(const Offset(-100, 0));
    await tester.pump();
    final profile = find.byType(StudentProfileScreen);
    final before = tester.getTopLeft(profile).dx;
    await finger.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.getTopLeft(profile).dx, closeTo(before - 50, 0.5));
    expect(selectedTab(tester), 1);
    expect(privacy, [true]);
    // Held still, then let go short of the middle: back to where it was.
    await tester.pump(const Duration(seconds: 1));
    await finger.moveBy(const Offset(60, 0));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);
    expect(profile, findsNothing);
    expect(privacy, [true, false]);
  });

  testWidgets('the highlight of the dock goes along with the swipe', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    final highlight = find.descendant(
      of: find.byType(FloatingGlassDock),
      matching: find.byType(AnimatedPositioned),
    );
    double at() => tester.getCenter(highlight).dx;
    double icon(String tab) =>
        tester.getCenter(find.byKey(Key('student-tab-$tab'))).dx;
    expect(at(), closeTo(icon('home'), 0.5));

    final finger = await tester.startGesture(const Offset(600, 300));
    await finger.moveBy(const Offset(-40, 0));
    await tester.pump();
    await finger.moveBy(const Offset(-200, 0));
    await tester.pump();
    final page = find.byType(StudentDashboardScreen);
    double share() =>
        -tester.getTopLeft(page).dx / tester.getSize(page).width;
    final step = icon('more') - icon('home');
    expect(share(), greaterThan(0.2));
    expect(at(), closeTo(icon('home') + step * share(), 0.5));
    // Back under the finger, then on, past the middle.
    await finger.moveBy(const Offset(100, 0));
    await tester.pump();
    expect(at(), closeTo(icon('home') + step * share(), 0.5));
    await finger.moveBy(const Offset(-350, 0));
    await tester.pump(const Duration(seconds: 1));
    final held = at();
    await finger.up();
    // Let go: no jump, and no way back before it arrives.
    await tester.pump();
    expect(at(), closeTo(held, 1));
    var last = held;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(at(), greaterThanOrEqualTo(last - 0.01));
      expect(at(), lessThanOrEqualTo(icon('more') + 0.5));
      last = at();
    }
    await tester.pumpAndSettle();
    expect(at(), closeTo(icon('more'), 0.5));

    // Not far enough: it returns with the page.
    await tester.dragFrom(const Offset(400, 300), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(at(), closeTo(icon('more'), 0.5));

    // A tap in the middle of a slide wins.
    await tester.dragFrom(const Offset(600, 300), const Offset(-450, 0));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byKey(const Key('student-tab-home')));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);
    expect(at(), closeTo(icon('home'), 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the header of the tabs stays; a section brings its own', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(StudentDashboardScreen)),
    )!;
    final bell = find.byKey(const Key('notification-bell'));
    final back = find.byKey(const Key('universal-header-back'));
    Finder title(String text) => find.descendant(
      of: find.byType(UniversalAppBar),
      matching: find.text(text),
    );
    final place = tester.getCenter(bell);
    expect(back, findsNothing);

    final finger = await tester.startGesture(const Offset(700, 300));
    await finger.moveBy(const Offset(-40, 0));
    await finger.moveBy(const Offset(-300, 0));
    await tester.pump();
    // One bell, where it was; the title waits for the middle.
    expect(bell, findsOneWidget);
    expect(tester.getCenter(bell), place);
    expect(title(l10n.studentHomeTab), findsOneWidget);
    expect(back, findsNothing);
    await finger.moveBy(const Offset(-200, 0));
    await tester.pump();
    // At once: the two titles are never seen together.
    expect(tester.getCenter(bell), place);
    expect(title(l10n.studentUiStudies), findsOneWidget);
    expect(title(l10n.studentHomeTab), findsNothing);
    expect(back, findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);
    // The page still starts below the header.
    expect(
      tester
          .getTopLeft(
            find.ancestor(
              of: find.byType(FoldGroups),
              matching: find.byType(SingleChildScrollView),
            ),
          )
          .dy,
      tester.getBottomLeft(find.byType(AppBar).hitTestable().first).dy,
    );

    await _openScheduleFromMore(tester);
    expect(title(l10n.scheduleTitle), findsOneWidget);
    expect(title(l10n.studentUiStudies), findsNothing);
    expect(bell, findsOneWidget);
    // Swiped back, the section takes its header away and the tab brings the shared one.
    await _systemSwipe(tester, 'startBackGesture', 0);
    await _systemSwipe(tester, 'updateBackGestureProgress', 0.25);
    await tester.pump();
    final width = tester.getSize(find.byType(ScheduleScreen)).width;
    final bells = [
      for (final e in bell.evaluate())
        tester.getCenter(find.byElementPredicate((x) => x == e)).dx,
    ]..sort();
    expect(bells, hasLength(2));
    expect(bells.first, closeTo(place.dx - width * 3 / 4, 1));
    expect(bells.last, closeTo(place.dx + width / 4, 1));
    await _systemSwipe(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(bell, findsOneWidget);
    expect(tester.getCenter(bell), place);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the shared header looks like the header of a section', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    // A page gives the tint of the header no height; the shared one must not show it.
    (Size, Size) header() {
      final bar = find.byType(AppBar).hitTestable().first;
      final tint = find.descendant(
        of: bar,
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).gradient != null,
        ),
      );
      return (tester.getSize(bar), tester.getSize(tint));
    }

    final shared = header();
    await _openScheduleFromMore(tester);
    expect(shared, header());
  });

  testWidgets('a section leaves by a swipe from the edge only', (tester) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await _openScheduleFromMore(tester);
    await tester.dragFrom(const Offset(300, 400), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.byType(ScheduleScreen), findsOneWidget);
    await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.byType(ScheduleScreen), findsNothing);
    // Back to «Учёба», where it was opened from.
    expect(selectedTab(tester), 1);
  });

  testWidgets('Back leaves a section for the tab it was opened from', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    int shown() =>
        tester.widget<SwipeTabStack>(find.byType(SwipeTabStack)).index;
    final ways = <String, Future<void> Function()>{
      'button of the phone': () => tester.binding.handlePopRoute(),
      'arrow': () => tester.tap(
        find
            .descendant(
              of: find.byType(UniversalAppBar),
              matching: find.byIcon(Icons.chevron_left_rounded),
            )
            .hitTestable(),
      ),
      'swipe': () =>
          tester.dragFrom(const Offset(5, 300), const Offset(500, 0)),
    };
    for (final MapEntry(key: way, value: back) in ways.entries) {
      // Schedule, syllabuses, curriculum, attendance; from «Учёба» and from Home.
      for (final tab in [4, 0]) {
        final open = <void Function()>[
          () => _dashboard(tester).openSchedule(ScheduleSection.lessons),
          () => _dashboard(tester).openSyllabus(),
          () => _dashboard(tester).openCurriculum(),
          () => _dashboard(tester).openSchedule(ScheduleSection.attendance),
        ];
        for (final (index, section) in open.indexed) {
          await tester.tap(
            find.byKey(Key(tab == 4 ? 'student-tab-more' : 'student-tab-home')),
          );
          await tester.pumpAndSettle();
          section();
          await tester.pumpAndSettle();
          expect(shown(), [1, 3, 5, 6][index]);
          await back();
          await tester.pumpAndSettle();
          expect(shown(), tab, reason: '$way, section $index');
        }
      }
    }
  });

  testWidgets('Android: a section and a tab follow the system swipe back', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await _openScheduleFromMore(tester);
    final schedule = find.byType(ScheduleScreen);
    Future<void> pull() async {
      await _systemSwipe(tester, 'startBackGesture', 0);
      await _systemSwipe(tester, 'updateBackGestureProgress', 0.25);
      await tester.pump();
    }

    await pull();
    final width = tester.getSize(schedule).width;
    expect(tester.getTopLeft(schedule).dx, closeTo(width / 4, 1));
    await _systemSwipe(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(schedule).dx, 0);

    // A sheet above takes the swipe; the section stays where it is.
    final sheet = showModalBottomSheet<void>(
      context: tester.element(schedule),
      useRootNavigator: true,
      builder: (_) => const Text('Root sheet'),
    );
    await tester.pumpAndSettle();
    await pull();
    expect(tester.getTopLeft(schedule).dx, 0);
    await _systemSwipe(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    await sheet;
    expect(schedule, findsOneWidget);

    await pull();
    await _systemSwipe(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(schedule, findsNothing);
    expect(selectedTab(tester), 1);

    // «Учёба» itself goes to Home the same way; Home is left to the system.
    await pull();
    final home = find.byType(StudentDashboardScreen);
    expect(tester.getTopLeft(home).dx, closeTo(-width * 3 / 4, 1));
    await _systemSwipe(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);
    await pull();
    expect(tester.getTopLeft(home).dx, 0);
    await _systemSwipe(tester, 'cancelBackGesture');
  });

  testWidgets('no motion when the phone asks for none', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-more')));
    await tester.pump();
    expect(selectedTab(tester), 1);
    expect(find.byType(StudentDashboardScreen), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('profile sections open and close with animations off', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // The personal section starts open.
    final section = find.byKey(const Key('profile-section-personal'));
    final header = find
        .descendant(of: section, matching: find.byType(InkWell))
        .first;
    await tester.ensureVisible(header);
    await tester.pumpAndSettle();
    final open = tester.getSize(section).height;
    await tester.tap(header);
    await tester.pump();
    expect(tester.getSize(section).height, lessThan(open));
    await tester.tap(header);
    await tester.pump();
    expect(tester.getSize(section).height, open);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android: a page follows the system swipe and leaves without a jump', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('notification-bell')));
    await tester.pumpAndSettle();
    final inbox = find.byType(NotificationsScreen);
    await _systemSwipe(tester, 'startBackGesture', 0);
    await _systemSwipe(tester, 'updateBackGestureProgress', 0.5);
    await tester.pump();
    final width = tester.getSize(inbox).width;
    final held = tester.getTopLeft(inbox).dx;
    expect(held, closeTo(width / 2, 1));
    await _systemSwipe(tester, 'commitBackGesture');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getTopLeft(inbox).dx, greaterThanOrEqualTo(held));
    await tester.pumpAndSettle();
    expect(inbox, findsNothing);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    expect(navigator.userGestureInProgress, isFalse);
  });

  testWidgets('Android with buttons: a swipe from the edge returns', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('notification-bell')));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(selectedTab(tester), 0);
  });

  testWidgets('iOS edge swipe still returns from a nested route', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('notification-bell')));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.byType(FloatingGlassDock), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  for (final (orientation, size, padding) in [
    ('portrait', const Size(390, 680), const FakeViewPadding(bottom: 34)),
    (
      'landscape',
      const Size(680, 390),
      const FakeViewPadding(left: 36, top: 20, right: 28, bottom: 26),
    ),
  ]) {
    testWidgets('last schedule lesson scrolls above the dock ($orientation)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = padding;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      final (container, _, repository, _) = await _pumpShell(
        tester,
        scheduleRows: [
          for (var hour = 8; hour <= 17; hour++)
            {
              'sessionID_Enc': 'lesson-$hour',
              'date': '2026-10-26',
              'subjectName': 'Lesson $hour',
              'timeStart': '$hour:00',
              'timeEnd': '$hour:50',
              'groups': [
                {'groupID_Enc': 'group', 'isAllActive': true},
              ],
            },
        ],
      );
      addTearDown(container.dispose);
      container
          .read(confirmedAttendanceProvider.notifier)
          .accept('lesson-17', 0);
      await _openScheduleFromMore(tester);
      expect(repository.attendanceCalls, 0);
      final refresh = find.descendant(
        of: find.byType(ScheduleScreen),
        matching: find.byType(RefreshIndicator),
      );
      final refreshing = tester.widget<RefreshIndicator>(refresh).onRefresh();
      await tester.pumpAndSettle();
      await refreshing;
      expect(repository.attendanceCalls, 0);
      final content = find.byKey(const ValueKey('schedule-content'));
      final appBar = find.descendant(
        of: find.byType(ScheduleScreen),
        matching: find.byType(AppBar),
      );
      final viewport = tester.getRect(content);
      expect(viewport.top, tester.getBottomLeft(appBar).dy);
      expect(viewport.left, greaterThanOrEqualTo(padding.left));
      expect(viewport.right, lessThanOrEqualTo(size.width - padding.right));

      final day = find.byKey(
        const ValueKey('schedule-day-card-2026-10-26T00:00:00.000'),
      );
      await tester.ensureVisible(day);
      await tester.pumpAndSettle();
      final dayHeader = find
          .descendant(of: day, matching: find.byType(InkWell))
          .first;
      final arrow = find.descendant(
        of: dayHeader,
        matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
      );
      final l10n = AppLocalizations.of(tester.element(dayHeader))!;
      final count = find.descendant(
        of: dayHeader,
        matching: find.text(l10n.scheduleLessonCount(10)),
      );
      final headerRect = tester.getRect(dayHeader);
      expect(tester.getTopRight(arrow).dx, closeTo(headerRect.right - 16, 1));
      expect(
        tester.getTopRight(count).dx,
        closeTo(tester.getTopLeft(arrow).dx, 1),
      );
      await tester.tap(dayHeader);
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byKey(const ValueKey('schedule-content')),
            matching: find.byType(Scrollable),
          )
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();

      final last = find.byKey(const Key('lesson-card-lesson-17'));
      final dock = find.byKey(const Key('student-navigation-bar'));
      expect(
        tester.getBottomLeft(last).dy,
        lessThan(tester.getTopLeft(dock).dy),
      );
      expect(last.hitTestable(), findsOneWidget);
    });

    testWidgets('last profile card clears the dock ($orientation)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = padding;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      final (container, _, _, _) = await _pumpShell(tester);
      addTearDown(container.dispose);
      final dock = find.byKey(const Key('student-navigation-bar'));

      await tester.tap(find.byKey(const Key('student-tab-profile')));
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(StudentProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, greaterThan(0));
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();

      final last = find.byKey(const Key('profile-section-security'));
      expect(
        tester.getTopLeft(dock).dy - tester.getBottomLeft(last).dy,
        closeTo(16, 1),
      );
      expect(last.hitTestable(), findsOneWidget);
    });
  }

  for (final action in ['current', 'all', 'others']) {
    for (final dismissal in [
      'button',
      'back',
      'barrier',
      if (action != 'current') 'screen-disposed',
    ]) {
      testWidgets(
        dismissal == 'screen-disposed'
            ? 'cancel $action logout after screen disposal ignores stale context'
            : 'cancel $action logout via $dismissal preserves session and route',
        (tester) async {
          final (container, auth, _, _) = await _pumpShell(tester);
          addTearDown(() async {
            await tester.pumpWidget(const SizedBox.shrink());
            container.dispose();
          });
          await tester.tap(find.byKey(const Key('student-tab-profile')));
          await tester.pumpAndSettle();
          await _openProfileSection(
            tester,
            action == 'current'
                ? 'profile-section-settings'
                : 'profile-section-security',
          );
          await tester.drag(find.byType(ListView).last, const Offset(0, -650));
          await tester.pumpAndSettle();
          if (action != 'current') {
            final l10n = AppLocalizations.of(
              tester.element(find.byType(StudentProfileScreen)),
            )!;
            final sessions = find.widgetWithText(
              ListTile,
              l10n.mobileSessionsTitle,
            );
            await tester.ensureVisible(sessions);
            await tester.tap(sessions);
            await tester.pumpAndSettle();
          }
          final screen = action == 'current'
              ? find.byType(StudentProfileScreen)
              : find.byType(MobileSessionsScreen);
          final screenElement = tester.element(screen);
          final rootNavigator = tester.state<NavigatorState>(
            find.byType(Navigator).first,
          );
          final moduleNavigator = tester.state<NavigatorState>(
            find.byType(Navigator).last,
          );
          final canPopModule = moduleNavigator.canPop();
          final canPopRoot = rootNavigator.canPop();
          final authBefore = container.read(authStateProvider);
          for (
            var repeat = 0;
            repeat < (dismissal == 'screen-disposed' ? 1 : 2);
            repeat++
          ) {
            final button = action == 'current'
                ? find.byKey(const Key('profile-logout-button'))
                : find.widgetWithText(
                    FilledButton,
                    action == 'all'
                        ? AppLocalizations.of(screenElement)!
                              .mobileSessionsLogoutAll
                        : AppLocalizations.of(screenElement)!
                              .mobileSessionsLogoutOthers,
                  );
            if (action == 'current') {
              await tester.scrollUntilVisible(
                button,
                250,
                scrollable: find
                    .descendant(
                      of: find.byType(ListView).last,
                      matching: find.byType(Scrollable),
                    )
                    .first,
              );
            } else {
              await tester.ensureVisible(button);
            }
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(find.byType(AlertDialog), findsOneWidget);
            if (action != 'current') {
              await tester.enterText(find.byType(TextField), 'test-password');
            }
            if (dismissal == 'screen-disposed') {
              moduleNavigator.pop();
              await tester.pumpAndSettle();
              expect(find.byType(AlertDialog), findsOneWidget);
            }
            if (dismissal == 'button' || dismissal == 'screen-disposed') {
              await tester.tap(
                find.descendant(
                  of: find.byType(AlertDialog),
                  matching: find.byType(TextButton),
                ),
              );
            } else if (dismissal == 'back') {
              await tester.binding.handlePopRoute();
            } else {
              await tester.tapAt(const Offset(5, 5));
            }
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.byType(AlertDialog), findsNothing);
            if (dismissal == 'screen-disposed') {
              expect(screenElement.mounted, isFalse);
              expect(find.byType(StudentProfileScreen), findsOneWidget);
              expect(moduleNavigator.canPop(), isFalse);
            } else {
              expect(tester.element(screen), same(screenElement));
              expect(moduleNavigator.canPop(), canPopModule);
            }
            expect(rootNavigator.canPop(), canPopRoot);
            expect(container.read(authStateProvider), same(authBefore));
            expect(auth.logoutCalls, 0);
            expect(auth.logoutAllCalls, 0);
            expect(auth.logoutOthersCalls, 0);
            expect(auth.clearCalls, 0);
            await _revealDock(tester);
            expect(find.byType(FloatingGlassDock), findsOneWidget);
          }
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }

  testWidgets(
    'academic calendar opens inside Shell, preserves dock and handles back',
    (tester) async {
      final (container, _, schedule, _) = await _pumpShell(
        tester,
        calendar: true,
      );
      addTearDown(container.dispose);
      final calls = schedule.gridCalls;
      final entry = find.byKey(
        const Key('dashboard-academic-calendar-service'),
      );
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(AcademicCalendarScreen), findsOneWidget);
      expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AcademicCalendarScreen), findsNothing);
      expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
      expect(schedule.gridCalls, calls);
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await _openScheduleFromMore(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AcademicCalendarScreen), findsNothing);
      expect(find.byType(ScheduleScreen), findsOneWidget);
    },
  );
  testWidgets(
    'dashboard catalog appends missing Study modules in all locales',
    (tester) async {
      final (container, _, _, _) = await _pumpShell(
        tester,
        remoteCourses: FakeRemoteCoursesRepository(),
      );
      addTearDown(container.dispose);
      for (final language in ['ru', 'kk', 'en']) {
        await container
            .read(localeProvider.notifier)
            .changeLocale(Locale(language));
        await tester.pumpAndSettle();
        final catalog = tester.widget<EditableDashboardServices>(
          find.byType(EditableDashboardServices),
        );
        final l = AppLocalizations.of(
          tester.element(find.byType(StudentShell)),
        )!;
        expect(catalog.modules.map((m) => m.title), [
          l.scheduleTitle,
          l.studentMyAttendance,
          l.studentUiSyllabusModule,
          l.studentUiCurriculumShort,
          l.acTitle,
          l.remoteCourses,
          l.teacherRatingTitle,
          l.dormitoryTitle,
          l.gradesTitle,
          l.documentsTitle,
        ]);
        expect(catalog.modules[5].icon, Icons.school_outlined);
        expect(catalog.modules[6].icon, Icons.star_border);
      }
      tester
          .widget<EditableDashboardServices>(
            find.byType(EditableDashboardServices),
          )
          .modules[5]
          .open();
      await tester.pumpAndSettle();
      expect(find.byType(RemoteCoursesScreen), findsOneWidget);
      _expectDockReachable();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(RemoteCoursesScreen), findsNothing);
      expect(find.byType(EditableDashboardServices), findsOneWidget);
    },
  );

  testWidgets('distance courses use the nested navigator and close on logout', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(
      tester,
      remoteCourses: FakeRemoteCoursesRepository(),
    );
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-more')));
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(StudentShell)))!;
    await tester.tap(find.text(l.studyGroupMaterials));
    await tester.pumpAndSettle();
    final entry = find.text(l.remoteCourses);
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(RemoteCoursesScreen), findsOneWidget);
    await tester.tap(find.text('Математика'));
    await tester.pumpAndSettle();
    expect(find.byType(RemoteCourseScreen), findsOneWidget);
    final open = find.text('Упражнение A').hitTestable().first;
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.byType(RemoteWorkScreen), findsOneWidget);
    _expectDockReachable();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(RemoteWorkScreen), findsNothing);
    expect(find.byType(RemoteCourseScreen), findsOneWidget);
    await container.read(authStateProvider.notifier).logout();
    await tester.pumpAndSettle();
    expect(find.byType(RemoteCourseScreen), findsNothing);
    expect(find.byType(RemoteCoursesScreen), findsNothing);
    expect(find.byKey(const Key('login-screen')), findsOneWidget);
  });

  testWidgets('Documents show their number at home and in Study', (
    tester,
  ) async {
    final documents = FakeDocumentsRepository()
      ..summary = {'waiting': 1, 'newServices': 2};
    final (container, _, _, _) = await _pumpShell(
      tester,
      documents: documents,
    );
    addTearDown(container.dispose);
    int moduleCount() => tester
        .widget<EditableDashboardServices>(
          find.byType(EditableDashboardServices, skipOffstage: false),
        )
        .modules
        .last
        .count;
    // Новые услуги не смешиваются с тем, что ждёт подписи.
    expect(moduleCount(), 1);

    await tester.tap(find.byKey(const Key('student-tab-more')));
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(StudentShell)))!;
    // Число видно и у свёрнутой группы.
    expect(find.widgetWithText(ListTile, l.documentsTitle), findsNothing);
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.text(l.studyGroupServices));
    await tester.pumpAndSettle();
    final row = find.widgetWithText(ListTile, l.documentsTitle);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(find.descendant(of: row, matching: find.text('1')), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(DocumentsScreen), findsOneWidget);
    expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);

    // Отказ не оставляет старое число.
    documents.failures['summary'] = StateError('offline');
    await tester.tap(find.byKey(const Key('student-tab-home')));
    await tester.pumpAndSettle();
    expect(moduleCount(), 0);
  });

  testWidgets('Study opens the grades next to attendance, then a journal', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(
      tester,
      grades: _GradesRepo(),
    );
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-more')));
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(StudentShell)))!;
    for (final heading in [
      l.studyGroupClasses,
      l.studyGroupMaterials,
      l.studyGroupServices,
    ]) {
      expect(find.text(heading, skipOffstage: false), findsOneWidget);
    }
    final titles = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => (tile.title as Text?)?.data)
        .toList();
    // Аттестация и журнал — один раздел.
    expect(titles, [
      l.scheduleTitle,
      l.studentMyAttendance,
      l.gradesTitle,
    ]);
    expect(find.text(l.gradesJournalTitle), findsNothing);
    final entry = find.text(l.gradesTitle);
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(AttestationScreen), findsOneWidget);
    _expectDockReachable();
    await tester.tap(find.text('Базы данных'));
    await tester.pumpAndSettle();
    expect(find.byType(GradeJournalScreen), findsOneWidget);
    _expectDockReachable();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GradeJournalScreen), findsNothing);
    expect(find.byType(AttestationScreen), findsOneWidget);
  });

  testWidgets('dock stays reachable on every tab while the content scrolls', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);

    await _scrollVisibleContent(tester);
    _expectDockReachable();

    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    await _scrollVisibleContent(tester);
    _expectDockReachable();

    await tester.tap(find.byKey(const Key('student-tab-more')));
    await tester.pumpAndSettle();
    await _scrollVisibleContent(tester);
    _expectDockReachable();

    final schedule = find.byIcon(Icons.calendar_month_outlined).last;
    await tester.ensureVisible(schedule);
    await tester.pumpAndSettle();
    await tester.tap(schedule);
    await tester.pumpAndSettle();
    await _scrollVisibleContent(tester);
    _expectDockReachable();

    await tester.tap(find.byKey(const Key('student-tab-home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dashboard-schedule-service')), findsOneWidget);
  });

  testWidgets('existing Dock stays usable on wide screens and after resizing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (container, _, repo, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
    await _openScheduleFromMore(tester);
    await tester.pumpAndSettle();
    final calls = repo.gridCalls;
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Test Student'), findsWidgets);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
    await _openScheduleFromMore(tester);
    await tester.pumpAndSettle();
    expect(repo.gridCalls, calls);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switches three tabs and keeps schedule state without reload', (
    tester,
  ) async {
    final (container, _, repository, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    final dock = find.byKey(const Key('student-navigation-bar'));
    expect(dock, findsOneWidget);
    final dockRect = tester.getRect(dock);
    expect(
      dockRect.bottom,
      closeTo(
        tester.view.physicalSize.height / tester.view.devicePixelRatio - 10,
        1,
      ),
    );
    expect(dockRect.left, greaterThanOrEqualTo(24));
    final scheduleTile = tester.getRect(
      find.byKey(const Key('dashboard-schedule-service')),
    );
    final attendanceTile = tester.getRect(
      find.byKey(const Key('dashboard-attendance-service')),
    );
    final addTile = tester.getRect(
      find.byKey(const Key('dashboard-curriculum-service')),
    );
    expect(scheduleTile.width, closeTo(attendanceTile.width, .1));
    expect(addTile.width, closeTo(scheduleTile.width, .1));
    expect(attendanceTile.top, closeTo(scheduleTile.top, .1));
    expect(addTile.top, closeTo(scheduleTile.top, .1));
    expect(addTile.left, greaterThan(attendanceTile.right));
    await _openScheduleFromMore(tester);
    await tester.pumpAndSettle();
    final initialCalls = repository.gridCalls;
    await tester.tap(find.byKey(const Key('schedule-next-week')));
    await tester.pumpAndSettle();
    final selectedWeek = container.read(scheduleProvider).requireValue.week;
    expect(repository.gridCalls, initialCalls + 1);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Test Student'), findsWidgets);
    expect(find.text('БЖр-32'), findsWidgets);
    await _openScheduleFromMore(tester);
    expect(find.byType(ScheduleScreen), findsOneWidget);
    expect(container.read(scheduleProvider).requireValue.week, selectedWeek);
    expect(repository.gridCalls, initialCalls + 1);
  });

  testWidgets('student header shows notifications and returns home', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    final appBar = find.byType(AppBar);
    final bell = find.byKey(const Key('notification-bell'));
    expect(find.descendant(of: appBar, matching: bell), findsOneWidget);
    expect(bell, findsOneWidget);
    expect(tester.getSize(bell), const Size.square(48));
    final title = find.descendant(of: appBar, matching: find.text('Home'));
    expect(tester.getCenter(title).dx, tester.getCenter(appBar).dx);
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    expect(bell.hitTestable(), findsOneWidget);
    await tester.tap(bell.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('universal-header-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dashboard-schedule-service')), findsOneWidget);
  });

  testWidgets('personal section starts open; settings reveal their actions', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    expect(find.byType(AccountProfile), findsOneWidget);
    expect(find.byKey(const Key('profile-identity-document')), findsOneWidget);
    expect(find.byKey(const Key('profile-study')), findsOneWidget);
    await _openProfileSection(tester, 'profile-section-personal');
    await _openProfileSection(tester, 'profile-section-personal');
    expect(tester.takeException(), isNull);
    expect(
      tester
          .widget<SelectableText>(
            find.byKey(const Key('student-profile-login')),
          )
          .data,
      'student-login',
    );
    expect(
      find.byKey(const Key('profile-language')).hitTestable(),
      findsNothing,
    );
    expect(find.byKey(const Key('profile-support')), findsOneWidget);
    await _openProfileSection(tester, 'profile-section-settings');
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile-language')),
      300,
      scrollable: find
          .descendant(
            of: find.byType(StudentProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('profile-language')), findsOneWidget);
  });

  testWidgets('changes language through shared language sheet', (tester) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);

    expect(find.byType(LanguageSelectorButton), findsNothing);

    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();

    await _openProfileSection(tester, 'profile-section-settings');

    final language = find.byKey(const Key('profile-language'));

    await tester.scrollUntilVisible(
      language,
      300,
      scrollable: find
          .descendant(
            of: find.byType(StudentProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    await tester.pumpAndSettle();
    await tester.tap(language);
    await tester.pumpAndSettle();

    expect(find.byType(QuickSettingsSheet), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('language-kk')));
    await tester.pumpAndSettle();

    expect(find.byType(QuickSettingsSheet), findsNothing);
    expect(container.read(localeProvider)?.languageCode, 'kk');

    await _revealDock(tester);
    await tester.tap(find.byKey(const Key('student-tab-home')));
    await tester.pumpAndSettle();

    expect(find.text('Университет сервистері'), findsOneWidget);
    expect(find.text('Менің қатысуым'), findsOneWidget);
  });

  testWidgets('attendance loads lazily and refreshes on every visit', (
    tester,
  ) async {
    final (container, _, _, summary) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await _openScheduleFromMore(tester);
    expect(summary.calls, 0);
    for (var visit = 0; visit < 2; visit++) {
      await tester.tap(find.byKey(const Key('student-tab-home')));
      await tester.pumpAndSettle();
      final entry = find.byKey(const Key('dashboard-attendance-service'));
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(AttendanceSummaryScreen), findsOneWidget);
      expect(summary.calls, visit + 1);
    }
  });

  testWidgets(
    'dashboard services reuse schedule state, cache and handle Android back',
    (tester) async {
      final (container, _, schedule, summary) = await _pumpShell(tester);
      addTearDown(container.dispose);
      final initialGridCalls = schedule.gridCalls;
      final initialReferenceCalls = schedule.referenceCalls;

      await tester.ensureVisible(
        find.byKey(const Key('dashboard-schedule-service')),
      );
      final dashboardScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(
                const PageStorageKey<String>('student-dashboard-scroll'),
              ),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final dashboardOffset = dashboardScroll.position.pixels;
      await tester.tap(find.byKey(const Key('dashboard-schedule-service')));
      await tester.pumpAndSettle();
      expect(find.byType(ScheduleScreen), findsOneWidget);

      expect(find.byKey(const Key('schedule-current-term')), findsNothing);
      await tester.tap(find.byKey(const Key('schedule-next-week')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('schedule-current-term')), findsNothing);
      await tester.tap(find.byKey(const Key('schedule-settings-button')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('schedule-content')),
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      final scheduleScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('schedule-content')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final scheduleOffset = scheduleScroll.position.pixels;
      final selectedWeek = container.read(scheduleProvider).requireValue.week;
      expect(schedule.gridCalls, initialGridCalls + 1);

      await _revealDock(tester);
      await tester.tap(find.byKey(const Key('student-tab-home')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('dashboard-schedule-service')),
      );
      await tester.tap(find.byKey(const Key('dashboard-schedule-service')));
      await tester.pumpAndSettle();
      expect(container.read(scheduleProvider).requireValue.week, selectedWeek);
      expect(find.byKey(const Key('schedule-current-term')), findsOneWidget);
      expect(scheduleScroll.position.pixels, closeTo(scheduleOffset, 0.1));
      expect(schedule.gridCalls, initialGridCalls + 1);
      expect(schedule.studentCalls, 1);
      expect(schedule.termCalls, 1);
      expect(schedule.referenceCalls, initialReferenceCalls);

      await tester.tap(find.byKey(const Key('student-tab-home')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('dashboard-attendance-service')),
      );
      await tester.tap(find.byKey(const Key('dashboard-attendance-service')));
      await tester.pumpAndSettle();
      expect(find.byType(AttendanceSummaryScreen), findsOneWidget);
      expect(summary.calls, 1);

      await tester.tap(find.byKey(const Key('student-tab-home')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('dashboard-attendance-service')),
      );
      await tester.tap(find.byKey(const Key('dashboard-attendance-service')));
      await tester.pumpAndSettle();
      expect(summary.calls, 2);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AttendanceSummaryScreen), findsNothing);
      expect(
        find.byKey(const Key('dashboard-schedule-service')),
        findsOneWidget,
      );
      expect(dashboardScroll.position.pixels, closeTo(dashboardOffset, 0.1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('logout confirms, clears providers and opens login', (
    tester,
  ) async {
    final (container, auth, schedule, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await _openScheduleFromMore(tester);
    final gridCalls = schedule.gridCalls;
    await tester.tap(find.byKey(const Key('schedule-settings-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('schedule-current-term')), findsOneWidget);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    await _openProfileSection(tester, 'profile-section-settings');
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile-logout-button')),
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('profile-logout-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(auth.logoutCalls, 1);
    expect(find.byKey(const Key('login-screen')), findsOneWidget);

    await container.read(authStateProvider.notifier).checkSession();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const StudentShell()),
        );
    await tester.pumpAndSettle();
    await _openScheduleFromMore(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ScheduleScreen), findsOneWidget);
    expect(find.byKey(const Key('schedule-current-term')), findsNothing);
    expect(schedule.gridCalls, greaterThan(gridCalls));
  });

  testWidgets(
    'destroying StudentShell preserves navigation to welcome and login',
    (tester) async {
      final auth = _AuthRepo();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          scheduleRepositoryProvider.overrideWithValue(_ScheduleRepo()),
          attendanceSummaryRepositoryProvider.overrideWithValue(_SummaryRepo()),
          profilePhotoRepositoryProvider.overrideWithValue(_PhotoRepo()),
        ],
      );
      await container.read(authStateProvider.notifier).checkSession();

      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(key: Key('welcome-screen')),
            routes: {
              studentShellRouteName: (_) => const StudentShell(),
              '/student-login': (_) => const Scaffold(key: Key('login-screen')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      navigatorKey.currentState!.pushNamed(studentShellRouteName);
      await tester.pumpAndSettle();
      expect(find.byType(StudentShell), findsOneWidget);

      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('welcome-screen')), findsOneWidget);
      expect(find.byType(StudentShell), findsNothing);

      navigatorKey.currentState!.pushNamed(studentShellRouteName);
      await tester.pumpAndSettle();

      expect(find.byType(StudentShell), findsOneWidget);

      navigatorKey.currentState!.pushNamedAndRemoveUntil(
        '/student-login',
        (_) => false,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(StudentShell), findsNothing);
      expect(find.byKey(const Key('login-screen')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );
}
