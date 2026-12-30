import 'package:flutter_application_1/app/app_header_actions.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_link.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';
import 'package:flutter_application_1/features/notifications/presentation/notification_settings_screen.dart';
import 'package:flutter_application_1/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';
import 'package:flutter_application_1/features/student/dormitory/presentation/student_dormitory_screen.dart';
import 'package:flutter_application_1/features/student/profile/application/profile_photo_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/profile/presentation/student_profile_screen.dart';
import 'package:flutter_application_1/features/student/shell/presentation/floating_glass_dock.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';
import 'package:flutter_application_1/features/support/presentation/support_hub_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'support/notifications_fakes.dart';
import 'support/support_fakes.dart';

/// Order of the calls that matter for logout.
final _events = <String>[];

/// The support chat's server for the shell under test (replaced by every `_pumpShell`).
var _support = FakeSupportRepository();

class _Auth implements AuthRepository {
  int logoutCalls = 0;
  @override
  Future<AuthUser?> restoreSession() => getCurrentUser();
  @override
  Future<AuthUser> getCurrentUser() async =>
      const AuthUser(userType: 'STUDENT', fullName: 'Test Student');
  @override
  Future<AuthUser> login(String username, String password) => getCurrentUser();
  @override
  Future<void> logout() async {
    _events.add('auth.logout');
    logoutCalls++;
  }

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {}
  @override
  Future<void> clearLocalSession() async {}
  @override
  Future<List<MobileSession>> getMobileSessions() async => const [];
  @override
  Future<void> revokeMobileSession(String sessionIdEnc) async {}
  @override
  Future<void> logoutAll(String currentPassword) async {}
  @override
  Future<void> logoutOthers(String currentPassword) async {}
}

class _Schedule
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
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
  }) async => TimetableGridDto.fromJson({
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

class _Summary implements AttendanceSummaryRepository {
  @override
  Future<MyAttendanceSummary> getMySummary(String termIdEnc) async =>
      MyAttendanceSummaryDto.fromJson({
        'termID_Enc': termIdEnc,
        'subjects': const [],
        'absences': const [],
      });
}

class _Photo implements ProfilePhotoRepository {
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

/// Counts how often the student's place was asked for.
class _Housing implements StudentHousingRepository {
  int loads = 0;
  @override
  Future<MyHousing> load() async {
    loads++;
    return const MyHousing(categories: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

var _housing = _Housing();

/// Records removeDevice in the shared order list.
class _OrderedRepo extends FakeNotificationsRepository {
  _OrderedRepo({super.items});
  @override
  Future<void> removeDevice(
    String token, {
    required String deviceKey,
    required int version,
  }) {
    _events.add('removeDevice');
    return super.removeDevice(token, deviceKey: deviceKey, version: version);
  }
}

Future<(ProviderContainer, _Auth, _OrderedRepo, FakePushGateway)> _pumpShell(
  WidgetTester tester, {
  FakePushGateway? gateway,
  _OrderedRepo? repo,
  FakeSupportRepository? support,
  NotificationTarget? pendingTarget,
}) async {
  _events.clear();
  _support = support ?? FakeSupportRepository();
  final auth = _Auth();
  final notifications = repo ?? _OrderedRepo(items: [sampleNotification('a')]);
  final push = gateway ?? FakePushGateway();
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      scheduleRepositoryProvider.overrideWithValue(_Schedule()),
      attendanceSummaryRepositoryProvider.overrideWithValue(_Summary()),
      profilePhotoRepositoryProvider.overrideWithValue(_Photo()),
      studentHousingRepositoryProvider.overrideWithValue(
        _housing = _Housing(),
      ),
      notificationsRepositoryProvider.overrideWithValue(notifications),
      supportRepositoryProvider.overrideWithValue(_support),
      pushGatewayProvider.overrideWithValue(push),
      deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
      mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authStateProvider.notifier).checkSession();
  // A push tapped while the app lock hid the shell leaves its target here before the shell exists.
  if (pendingTarget != null) {
    container
        .read(notificationNavigationProvider.notifier)
        .request(pendingTarget);
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        builder: (_, child) => AppHeaderActions(child: child!),
        locale: const Locale('en'),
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
  return (container, auth, notifications, push);
}

int _tab(WidgetTester tester) => tester
    .widget<FloatingGlassDock>(find.byKey(const Key('student-navigation-bar')))
    .selectedIndex;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('once signed in, the shell registers this phone for push', (
    tester,
  ) async {
    final (container, _, repo, gateway) = await _pumpShell(tester);

    expect(gateway.initializeCalls, greaterThanOrEqualTo(1));
    expect(repo.registered.single.token, 'fcm-token-1');
    expect(container.read(pushControllerProvider), PushStatus.on);
  });

  testWidgets(
    'a push tapped while the shell was absent (app lock) is acted on once the shell appears',
    (tester) async {
      await _pumpShell(tester, pendingTarget: const ScheduleTarget());

      expect(_tab(tester), 1);
    },
  );

  testWidgets('a dormitory notice opens the page once, freshly loaded', (
    tester,
  ) async {
    final (container, _, _, _) = await _pumpShell(
      tester,
      pendingTarget: const DormitoryTarget(),
    );
    expect(find.byType(StudentDormitoryScreen), findsOneWidget);
    expect(_housing.loads, 1);

    // Another notice while the page is open: the same page, asked again.
    container
        .read(notificationNavigationProvider.notifier)
        .request(const DormitoryTarget());
    await tester.pumpAndSettle();
    expect(
      find.byType(StudentDormitoryScreen, skipOffstage: false),
      findsOneWidget,
    );
    expect(_housing.loads, 2);

    // A push that only arrives refreshes the page under its banner.
    container
        .read(incomingPushProvider.notifier)
        .show(
          const PushMessage(
            title: 'Вы заселены',
            body: '',
            link: '/home/dormitories/my',
          ),
        );
    await tester.pumpAndSettle();
    expect(_housing.loads, 3);
  });

  testWidgets('an inbox target waiting for the shell opens the inbox', (
    tester,
  ) async {
    await _pumpShell(tester, pendingTarget: const InboxTarget());

    expect(find.byType(NotificationsScreen), findsOneWidget);
  });

  testWidgets('the profile has an entry to the notification settings', (
    tester,
  ) async {
    await _pumpShell(tester);
    await tester.tap(find.byKey(const Key('student-tab-profile')));
    await tester.pumpAndSettle();
    final tile = find.byKey(const Key('profile-notification-settings'));
    await tester.scrollUntilVisible(
      tile,
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // The tile sits under the floating dock in the small test viewport: invoke its handler directly.
    tester.widget<ListTile>(tile).onTap!();
    await tester.pumpAndSettle();

    expect(find.byType(NotificationSettingsScreen), findsOneWidget);
  });

  testWidgets(
    'a revoked session preserves the phone token for separate admissions consent',
    (tester) async {
      final (container, auth, repo, gateway) = await _pumpShell(tester);
      expect(container.read(pushControllerProvider), PushStatus.on);

      final generation = container.read(sessionCoordinatorProvider).generation;
      await container
          .read(authStateProvider.notifier)
          .endLocalSession(generation);
      await tester.pumpAndSettle();

      expect(gateway.deleteTokenCalls, 0);
      expect(repo.removed, isEmpty); // nothing could be sent without a session
      expect(auth.logoutCalls, 0);
      expect(container.read(pushControllerProvider), PushStatus.off);
    },
  );

  testWidgets(
    'without Firebase the shell works normally and registers nothing',
    (tester) async {
      final (container, _, repo, _) = await _pumpShell(
        tester,
        gateway: FakePushGateway(available: false),
      );

      expect(container.read(pushControllerProvider), PushStatus.unavailable);
      expect(repo.registered, isEmpty);
      expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
      expect(find.byKey(const Key('notification-bell')), findsOneWidget);
    },
  );

  testWidgets('the dashboard bell shows the unread count and opens the inbox', (
    tester,
  ) async {
    await _pumpShell(tester);

    expect(find.text('1'), findsWidgets);
    await tester.tap(find.byKey(const Key('notification-bell')));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('Занятие отменено'), findsOneWidget);
  });

  testWidgets(
    'inbox keeps the dock and both back actions restore the originating tab',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _pumpShell(
        tester,
        repo: _OrderedRepo(
          items: [
            for (var i = 0; i < 12; i++)
              sampleNotification('item$i', link: null),
          ],
        ),
      );
      await tester.tap(find.byKey(const Key('student-tab-profile')));
      await tester.pumpAndSettle();
      final origin = _tab(tester);
      final bell = find.byKey(const Key('notification-bell'));
      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(_tab(tester), origin);

      final feed = find.descendant(
        of: find.byType(NotificationsScreen),
        matching: find.byType(ListView),
      );
      final scrollable = find.descendant(
        of: feed,
        matching: find.byType(Scrollable),
      );
      final last = find.byKey(const ValueKey('item11'));
      await tester.scrollUntilVisible(last, 300, scrollable: scrollable);
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final dock = find.byKey(const Key('student-navigation-bar'));
      expect(tester.getRect(last).bottom, lessThan(tester.getRect(dock).top));

      await tester.tap(find.byKey(const Key('universal-header-back')));
      await tester.pumpAndSettle();
      expect(find.byType(StudentProfileScreen), findsOneWidget);
      expect(_tab(tester), origin);

      await tester.tap(bell);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsNothing);
      expect(find.byType(StudentProfileScreen), findsOneWidget);
      expect(_tab(tester), origin);
    },
  );

  testWidgets(
    'a push while the app is open shows a banner whose action opens the schedule',
    (tester) async {
      final (_, _, _, gateway) = await _pumpShell(tester);
      expect(_tab(tester), 0);

      gateway.foreground.add(
        const PushMessage(
          title: 'Class cancelled',
          body: 'Physics',
          link: '/home/timetable/my',
        ),
      );
      await tester.pumpAndSettle(); // let the banner finish sliding in

      expect(find.byKey(const Key('incoming-push-banner')), findsOneWidget);
      expect(find.text('Class cancelled'), findsOneWidget);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(_tab(tester), 1);
    },
  );

  testWidgets(
    'tapping a background push with a timetable link opens the schedule tab',
    (tester) async {
      final (_, _, _, gateway) = await _pumpShell(tester);

      gateway.opened.add(
        const PushMessage(
          title: 'T',
          body: 'B',
          link: '/home/timetable/student?s=1',
        ),
      );
      await tester.pumpAndSettle();

      expect(_tab(tester), 1);
    },
  );

  testWidgets(
    'the dashboard shows support next to the bell, with the unread replies',
    (tester) async {
      await _pumpShell(
        tester,
        support: FakeSupportRepository(
          conversation: supportConversation(unread: 2),
        ),
      );

      expect(find.byKey(const Key('support-entry')), findsOneWidget);
      expect(find.byKey(const Key('notification-bell')), findsOneWidget);
      expect(find.text('2'), findsWidgets);

      await tester.tap(find.byKey(const Key('support-entry')));
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsOneWidget);
      // The hub lives in the shell's navigator, so the dock stays.
      expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
    },
  );

  testWidgets(
    'tapping a push from support opens the support screen, and only once',
    (tester) async {
      final (_, _, _, gateway) = await _pumpShell(tester);

      gateway.opened.add(
        const PushMessage(title: 'T', body: 'B', link: '/home/support'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsOneWidget);

      gateway.opened.add(
        const PushMessage(title: 'T', body: 'B', link: '/home/support'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsOneWidget);

      Navigator.of(tester.element(find.byType(SupportHubScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsNothing);
      expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
    },
  );

  testWidgets(
    'the desk\'s own web page in a link opens the inbox, not the chat',
    (tester) async {
      final (_, _, _, gateway) = await _pumpShell(tester);

      gateway.opened.add(
        const PushMessage(
          title: 'T',
          body: 'B',
          link: '/home/support/desk?c=abc',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.byType(SupportHubScreen), findsNothing);
    },
  );

  testWidgets(
    'a push while the app is open makes the support badge ask again',
    (tester) async {
      final (_, _, _, gateway) = await _pumpShell(tester);
      final before = _support.stateCalls;

      gateway.foreground.add(
        const PushMessage(
          title: 'Support',
          body: 'Reply',
          link: '/home/support',
        ),
      );
      await tester.pumpAndSettle();

      expect(_support.stateCalls, greaterThan(before));
    },
  );

  testWidgets('tapping a push without a screen opens the inbox, and only once', (
    tester,
  ) async {
    final (_, _, _, gateway) = await _pumpShell(tester);

    gateway.opened.add(
      const PushMessage(title: 'T', body: 'B', link: '/home/tasks/my'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);

    gateway.opened.add(
      const PushMessage(title: 'T', body: 'B', link: '/home/events/event?e=1'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);

    // Back returns to the shell, not to another inbox. The inbox lives in the
    // shell's module navigator (so the dock stays), i.e. the nearest navigator.
    final navigator = Navigator.of(
      tester.element(find.byType(NotificationsScreen)),
    );
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.byKey(const Key('student-navigation-bar')), findsOneWidget);
  });

  testWidgets(
    'a push that launched the app opens the schedule once the shell is up',
    (tester) async {
      final (_, _, _, _) = await _pumpShell(
        tester,
        gateway: FakePushGateway(
          initial: const PushMessage(
            title: 'T',
            body: 'B',
            link: '/home/timetable/my',
          ),
        ),
      );

      expect(_tab(tester), 1);
    },
  );

  testWidgets(
    'tapping a timetable notice in the inbox returns to the shell on the schedule tab',
    (tester) async {
      await _pumpShell(tester);
      await tester.tap(find.byKey(const Key('notification-bell')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);

      await tester.tap(find.text('Занятие отменено'));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsScreen), findsNothing);
      expect(_tab(tester), 1);
    },
  );

  testWidgets(
    'logging out removes this phone from push BEFORE the session ends',
    (tester) async {
      final (container, auth, repo, gateway) = await _pumpShell(tester);
      await tester.tap(find.byKey(const Key('student-tab-profile')));
      await tester.pumpAndSettle();
      // The profile is split into sections; sign-out lives in «settings».
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile-section-settings')),
        220,
        scrollable: find
            .descendant(
              of: find.byType(StudentProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-section-settings')));
      await tester.pumpAndSettle();
      final logoutButton = find.byKey(const Key('profile-logout-button'));
      await tester.scrollUntilVisible(
        logoutButton,
        250,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(logoutButton);
      await tester.pumpAndSettle();
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await tester.pumpAndSettle();

      expect(_events, ['removeDevice', 'auth.logout']);
      expect(repo.removed, ['fcm-token-1']);
      expect(gateway.deleteTokenCalls, 1);
      expect(auth.logoutCalls, 1);
      expect(find.byKey(const Key('login-screen')), findsOneWidget);
      // The next sign-in on this phone starts from a clean slate.
      expect(container.read(pushControllerProvider), PushStatus.off);
      expect(container.read(notificationNavigationProvider), isNull);
    },
  );
}
