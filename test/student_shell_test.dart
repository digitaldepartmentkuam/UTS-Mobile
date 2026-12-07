import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';

import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/features/student/academic_calendar/application/academic_calendar_controller.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/academic_calendar_screen.dart';

import 'academic_calendar/calendar_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/app/app_navigator_observer.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/profile/application/profile_photo_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo_repository.dart';
import 'package:flutter_application_1/features/student/profile/presentation/student_profile_screen.dart';
import 'package:flutter_application_1/features/student/profile/presentation/mobile_sessions_screen.dart';
import 'package:flutter_application_1/features/student/shell/presentation/floating_glass_dock.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_day_strip.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/schedule_view_mode.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/global_settings_button.dart';
import 'package:flutter_application_1/shared/widgets/global_settings_overlay.dart';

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

class _AuthRepo implements AuthRepository {
  int logoutCalls = 0;
  int logoutAllCalls = 0;
  int logoutOthersCalls = 0;
  int clearCalls = 0;
  @override
  Future<AuthUser?> restoreSession() => getCurrentUser();
  @override
  Future<AuthUser> getCurrentUser() async =>
      const AuthUser(userType: 'STUDENT', fullName: 'Test Student');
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
  int gridCalls = 0;
  int studentCalls = 0;
  int termCalls = 0;
  int referenceCalls = 0;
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
      'sessions': const [],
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
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async =>
      MyAttendanceStatusDto.fromJson({
        'marked': false,
        'codeState': 'off',
        'codeWindowMin': 0,
      });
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

Future<(ProviderContainer, _AuthRepo, _ScheduleRepo, _SummaryRepo)> _pumpShell(
  WidgetTester tester, {
  bool calendar = false,
  bool globalSettings = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final auth = _AuthRepo();
  final schedule = _ScheduleRepo();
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
      scheduleRepositoryProvider.overrideWithValue(schedule),
      attendanceSummaryRepositoryProvider.overrideWithValue(summary),
      profilePhotoRepositoryProvider.overrideWithValue(_PhotoRepo()),
    ],
  );
  await container.read(authStateProvider.notifier).checkSession();
  final navigatorKey = GlobalKey<NavigatorState>();
  final observer = AppNavigatorObserver();
  if (globalSettings) {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      observer.dispose();
    });
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          navigatorKey: globalSettings ? navigatorKey : null,
          navigatorObservers: globalSettings ? [observer] : [],
          initialRoute: globalSettings ? studentShellRouteName : null,
          locale: ref.watch(localeProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routes: {
            studentShellRouteName: (_) => const StudentShell(),
            '/student-login': (_) => const Scaffold(key: Key('login-screen')),
          },
          home: const StudentShell(),
          builder: globalSettings
              ? (context, child) => Stack(
                  children: [
                    ?child,
                    GlobalSettingsOverlay(
                      navigatorKey: navigatorKey,
                      navigatorObserver: observer,
                    ),
                  ],
                )
              : null,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, auth, schedule, summary);
}

void main() {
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
          final (container, auth, _, _) = await _pumpShell(
            tester,
            globalSettings: true,
          );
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
            await tester.tap(find.byIcon(Icons.verified_user_outlined));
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
                    OutlinedButton,
                    action == 'all'
                        ? 'Sign out on all devices'
                        : 'Sign out on other devices',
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
      expect(
        find.byKey(const Key('schedule-view-mode-switch')),
        findsOneWidget,
      );
    },
  );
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

    await tester.tap(find.byIcon(Icons.calendar_month_outlined).last);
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
    await tester.tap(find.byKey(const Key('schedule-view-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule-day-0')));
    await tester.pump();
    expect(
      tester.widget<ScheduleDayStrip>(find.byType(ScheduleDayStrip)).selected,
      0,
    );
    await tester.tap(find.byKey(const Key('schedule-view-week-list')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Test Student'), findsWidgets);
    expect(find.text('БЖр-32'), findsWidgets);
    await _openScheduleFromMore(tester);
    await tester.pump();
    expect(repository.gridCalls, initialCalls);
    expect(
      tester
          .widget<SegmentedButton<ScheduleViewMode>>(
            find.byKey(const Key('schedule-view-mode-switch')),
          )
          .selected,
      {ScheduleViewMode.weekList},
    );
    await tester.tap(find.byKey(const Key('schedule-view-day')));
    await tester.pump();
    expect(
      tester.widget<ScheduleDayStrip>(find.byType(ScheduleDayStrip)).selected,
      0,
    );
  });

  testWidgets('student header shows notifications and returns home', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('universal-header-notifications')));
    await tester.pump();
    expect(find.text('In development'), findsOneWidget);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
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
    expect(
      find.byKey(const Key('profile-language')).hitTestable(),
      findsNothing,
    );
    await _openProfileSection(tester, 'profile-section-settings');
    expect(
      find.byKey(const Key('profile-language')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('changes language in profile and hides global settings button', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    expect(find.byType(GlobalSettingsButton), findsNothing);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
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
    await tester.pumpAndSettle();
    await tester.tap(find.text('ҚАЗ'));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider)?.languageCode, 'kk');
    await _revealDock(tester);
    await tester.tap(find.byKey(const Key('student-tab-home')));
    await tester.pumpAndSettle();
    expect(find.text('Университет сервистері'), findsOneWidget);
    expect(find.text('Менің қатысуым'), findsOneWidget);
  });

  testWidgets('attendance mode is lazy and does not reload when toggled', (
    tester,
  ) async {
    final (container, _, _, summary) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await _openScheduleFromMore(tester);
    await tester.pumpAndSettle();
    expect(summary.calls, 0);
    await tester.tap(find.byKey(const Key('schedule-mode-attendance')));
    await tester.pumpAndSettle();
    expect(summary.calls, 1);
    await tester.tap(find.byKey(const Key('schedule-mode-lessons')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('schedule-mode-attendance')));
    await tester.pumpAndSettle();
    expect(summary.calls, 1);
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
      expect(find.byKey(const Key('schedule-mode-lessons')), findsOneWidget);
      expect(
        tester
            .widget<SegmentedButton<int>>(
              find.byKey(const Key('schedule-mode-switch')),
            )
            .selected,
        {0},
      );

      expect(find.byKey(const Key('schedule-term-selector')), findsNothing);
      await tester.tap(find.byKey(const Key('schedule-next-week')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('schedule-term-selector')), findsNothing);
      await tester.drag(
        find.byKey(const ValueKey('schedule-content')),
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('schedule-view-day')));
      await tester.tap(find.byKey(const Key('schedule-view-day')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule-day-0')));
      await tester.pump();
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
      expect(
        tester.widget<ScheduleDayStrip>(find.byType(ScheduleDayStrip)).selected,
        0,
      );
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
      expect(
        tester
            .widget<SegmentedButton<int>>(
              find.byKey(const Key('schedule-mode-switch')),
            )
            .selected,
        {1},
      );
      expect(summary.calls, 1);

      await tester.tap(find.byKey(const Key('student-tab-home')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('dashboard-attendance-service')),
      );
      await tester.tap(find.byKey(const Key('dashboard-attendance-service')));
      await tester.pumpAndSettle();
      expect(summary.calls, 1);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SegmentedButton<int>>(
              find.byKey(const Key('schedule-mode-switch')),
            )
            .selected,
        {0},
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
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
    final (container, auth, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await _openScheduleFromMore(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule-view-day')));
    await tester.pumpAndSettle();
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
    expect(
      tester
          .widget<SegmentedButton<ScheduleViewMode>>(
            find.byKey(const Key('schedule-view-mode-switch')),
          )
          .selected,
      {ScheduleViewMode.weekList},
    );
  });

  testWidgets(
    'destroying StudentShell updates global settings from the active route',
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
      final observer = AppNavigatorObserver();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            navigatorObservers: [observer],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(key: Key('welcome-screen')),
            routes: {
              studentShellRouteName: (_) => const StudentShell(),
              '/student-login': (_) => const Scaffold(key: Key('login-screen')),
            },
            builder: (context, child) => Stack(
              children: [
                ?child,
                GlobalSettingsOverlay(
                  navigatorKey: navigatorKey,
                  navigatorObserver: observer,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSettingsButton), findsOneWidget);

      navigatorKey.currentState!.pushNamed(studentShellRouteName);
      await tester.pumpAndSettle();
      expect(find.byType(StudentShell), findsOneWidget);
      expect(find.byType(GlobalSettingsButton), findsNothing);

      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('welcome-screen')), findsOneWidget);
      expect(find.byType(GlobalSettingsButton), findsOneWidget);

      navigatorKey.currentState!.pushNamed(studentShellRouteName);
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSettingsButton), findsNothing);

      navigatorKey.currentState!.pushNamedAndRemoveUntil(
        '/student-login',
        (_) => false,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(StudentShell), findsNothing);
      expect(find.byKey(const Key('login-screen')), findsOneWidget);
      expect(find.byType(GlobalSettingsButton), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      observer.dispose();
      container.dispose();
    },
  );
}
