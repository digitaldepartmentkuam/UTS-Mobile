import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_day_strip.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/global_settings_button.dart';
import 'package:flutter_application_1/shared/widgets/global_settings_overlay.dart';

class _AuthRepo implements AuthRepository {
  int logoutCalls = 0;
  @override
  Future<bool> hasSession() async => true;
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
  Future<void> clearLocalSession() async {}
}

class _ScheduleRepo implements ScheduleRepository {
  int gridCalls = 0;
  @override
  Future<StudentProfile> getStudent() async => const StudentProfile(
    idEnc: 'student',
    fullName: 'Test Student',
    groupIdEnc: 'group',
    groupName: 'БЖр-32',
    subgroupIdsEnc: {},
  );
  @override
  Future<List<AcademicTerm>> getTerms() async => [
    AcademicTerm(
      idEnc: 'term',
      name: '1 семестр',
      startDate: DateTime(2026, 9, 1),
      endDate: DateTime(2026, 12, 31),
      weeksCount: 18,
      isActive: true,
    ),
  ];
  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) async {
    gridCalls++;
    return TimetableGrid.fromJson({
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
  Future<Map<String, String>> getGroups() async => {'group': 'БЖр-32'};
  @override
  Future<Map<String, String>> getRooms() async => {};
  @override
  Future<Map<String, String>> getTeachers() async => {};
  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) async => SubjectReferencePage(
    items: const {},
    pageNumber: pageNumber,
    pageSize: pageSize,
    totalCount: 0,
  );
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async =>
      MyAttendanceStatus.fromJson({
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
    return MyAttendanceSummary.fromJson({
      'termID_Enc': termIdEnc,
      'subjects': const [],
      'absences': const [],
    });
  }
}

Future<(ProviderContainer, _AuthRepo, _ScheduleRepo, _SummaryRepo)> _pumpShell(
  WidgetTester tester,
) async {
  final auth = _AuthRepo();
  final schedule = _ScheduleRepo();
  final summary = _SummaryRepo();
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      scheduleRepositoryProvider.overrideWithValue(schedule),
      attendanceSummaryRepositoryProvider.overrideWithValue(summary),
    ],
  );
  await container.read(authStateProvider.notifier).checkSession();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routes: {
          '/student-login': (_) => const Scaffold(key: Key('login-screen')),
        },
        home: const StudentShell(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, auth, schedule, summary);
}

void main() {
  tearDown(() => studentShellActive.value = false);

  test('uses the centralized UTS brand color', () {
    expect(AppColors.primary, const Color(0xFF2456B8));
  });

  testWidgets('switches three tabs and keeps schedule state without reload', (
    tester,
  ) async {
    final (container, _, repository, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.byKey(const Key('student-tab-schedule')));
    await tester.pumpAndSettle();
    final initialCalls = repository.gridCalls;
    await tester.tap(find.byKey(const Key('schedule-day-0')));
    await tester.pump();
    expect(
      tester.widget<ScheduleDayStrip>(find.byType(ScheduleDayStrip)).selected,
      0,
    );
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Test Student'), findsWidgets);
    expect(find.text('БЖр-32'), findsWidgets);
    await tester.tap(find.byKey(const Key('student-tab-schedule')));
    await tester.pump();
    expect(repository.gridCalls, initialCalls);
    expect(
      tester.widget<ScheduleDayStrip>(find.byType(ScheduleDayStrip)).selected,
      0,
    );
  });

  testWidgets('changes language in profile and hides global settings button', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    expect(studentShellActive.value, isTrue);
    expect(find.byType(GlobalSettingsButton), findsNothing);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('ҚАЗ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ҚАЗ'));
    await tester.pump();
    expect(container.read(localeProvider)?.languageCode, 'kk');
  });

  testWidgets('attendance mode is lazy and does not reload when toggled', (
    tester,
  ) async {
    final (container, _, _, summary) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-schedule')));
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

  testWidgets('logout confirms, clears providers and opens login', (
    tester,
  ) async {
    final (container, auth, _, _) = await _pumpShell(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(auth.logoutCalls, 1);
    expect(find.byKey(const Key('login-screen')), findsOneWidget);
  });
}
