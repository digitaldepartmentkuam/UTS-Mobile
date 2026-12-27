import 'helpers/personal_exam.dart';

import 'dart:async';

import 'package:flutter_application_1/features/student/schedule/application/personal_exams.dart';
import 'package:flutter_application_1/features/student/schedule/domain/exam_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/maintenance/application/maintenance_controller.dart';
import 'package:flutter_application_1/features/student/home/presentation/student_dashboard_screen.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_details_sheet.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _friday = DateTime(2026, 12, 11, 8);
const _longSubject =
    'International comparative law and interdisciplinary research methods';
const _teacher = 'Александрова Константинопольская Мария Александровна';

TimetableSession _lesson(
  String id,
  String date, {
  String? room,
  String? roomId,
  bool cancelled = false,
  String start = '9:05',
  String end = '11:00',
}) => TimetableSessionDto.tryFromJson({
  'sessionID_Enc': id,
  'date': date,
  'subjectName': _longSubject,
  'timeStart': start,
  'timeEnd': end,
  'slotNo': 2,
  'roomName': room,
  'roomID_Enc': roomId,
  'state': cancelled ? 1 : 0,
  'teachers': [
    {'fullName': _teacher, 'isPrimary': true},
    {'fullName': 'Айтжан Иманов'},
  ],
  'groups': [
    {'groupName': 'КН-32'},
  ],
})!;

class _CurrentSchedule extends CurrentScheduleController {
  _CurrentSchedule(this.sessions, {this.following});

  final List<TimetableSession> sessions;
  final Map<int, List<TimetableSession>>? following;
  final requestedWeeks = <int>[];

  void publishWeek(int week, List<TimetableSession> rows) {
    state = AsyncData(_week(week, rows));
  }

  @override
  Future<ScheduleState> build() async => _week(15, sessions);

  @override
  Future<ScheduleState> loadFollowingWeek(
    ScheduleState current,
    AcademicTerm term,
    int week,
  ) async {
    requestedWeeks.add(week);
    return _week(week, following?[week] ?? const []);
  }

  ScheduleState _week(int week, List<TimetableSession> rows) {
    final term = AcademicTerm(
      idEnc: 'term',
      name: '1',
      startDate: DateTime(2026, 9),
      endDate: DateTime(2026, 12, 31),
      weeksCount: 18,
      isActive: true,
    );
    return ScheduleState(
      student: const StudentProfile(
        idEnc: 'student',
        fullName: 'Student',
        groupIdEnc: 'group',
        groupName: 'Group',
        subgroupIdsEnc: {},
      ),
      terms: [term],
      term: term,
      week: week,
      sessions: rows,
      dates: const [],
      invalidDateCount: 0,
      undeterminedCount: 0,
    );
  }
}

class _CampusClock extends MaintenanceController {
  @override
  MaintenanceState build() => const MaintenanceState();

  @override
  int get campusOffsetMinutes => 120;

  @override
  DateTime get estimatedServerTime => DateTime.utc(2026, 12, 11, 23);
}

class _References extends ScheduleReferencesController {
  @override
  Future<ScheduleReferences> build() async =>
      const ScheduleReferences(rooms: {'science': 'Science / Library'});
}

class _DashboardAttendance implements AttendanceCheckinRepository {
  final reads = <String>[];
  final marks = <String, int?>{};
  final pending = <String, Completer<MyAttendanceStatus>>{};

  static MyAttendanceStatus status(int? mark) => MyAttendanceStatusDto.fromJson(
    {'marked': mark != null, 'status': mark, 'codeState': 'open'},
  );

  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    reads.add(sessionIdEnc);
    final reply = pending[sessionIdEnc];
    if (reply != null) return reply.future;
    return status(marks[sessionIdEnc]);
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => throw UnsupportedError('This test only reads attendance');

  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) => throw UnsupportedError('This test only reads attendance');
}

Future<void> _pump(
  WidgetTester tester, {
  required Locale locale,
  required List<TimetableSession> sessions,
  Brightness brightness = Brightness.light,
  double scale = 1,
  ValueChanged<ScheduleSection>? onSchedule,
  DateTime Function()? now,
  _CurrentSchedule? currentSchedule,
  bool useCampusClock = false,
  _DashboardAttendance? attendance,
  List<ExamSession> exams = const [],
  bool examError = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        examsProvider.overrideWithValue((
          rows: exams,
          error: examError,
          loading: false,
        )),
        currentScheduleProvider.overrideWith(
          () => currentSchedule ?? _CurrentSchedule(sessions),
        ),
        scheduleReferencesProvider.overrideWith(_References.new),
        attendanceCheckinRepositoryProvider.overrideWithValue(
          attendance ?? _DashboardAttendance(),
        ),
        scheduleNowProvider.overrideWithValue(now ?? () => _friday),
        if (useCampusClock) maintenanceProvider.overrideWith(_CampusClock.new),
        syllabusListProvider.overrideWith((_) async => []),
        attendanceStatusProvider.overrideWith(
          (_, _) async => MyAttendanceStatus(
            marked: false,
            status: 1,
            source: null,
            isMadeUp: false,
            markedAt: null,
            codeState: AttendanceCodeState.notYet,
            codeWindowMin: 10,
            codeOpensAt: DateTime(2026, 12, 11, 8, 55),
            codeClosesAt: null,
            codeSecondsToChange: null,
          ),
        ),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: StudentDashboardScreen(
          openSchedule: onSchedule ?? (_) {},
          openSyllabus: () {},
          openCurriculum: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('exam and lessons share two dates without exam check-in', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(460, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final attendance = _DashboardAttendance();
    await _pump(
      tester,
      locale: const Locale('en'),
      attendance: attendance,
      examError: true,
      sessions: [
        _lesson('today', '2026-12-11'),
        _lesson('later', '2026-12-14'),
      ],
      exams: [
        ExamSession.fromJson(examRow('first')),
        ExamSession.fromJson(
          examRow('cancel', date: '2026-12-12', cancelled: true),
        ),
        ExamSession.fromJson(examRow('second', date: '2026-12-13')),
      ],
    );
    expect(find.textContaining('Could not load all exams'), findsOneWidget);
    expect(find.text('TEST-EXAM cancel'), findsNothing);
    expect(find.text('TEST-EXAM second'), findsOneWidget);
    expect(attendance.reads, ['today']);
    expect(find.text('Upcoming events'), findsOneWidget);
    expect(find.text('Oral exam'), findsNWidgets(2));
    expect(find.byIcon(Icons.assignment_outlined), findsNWidgets(2));
    expect(find.textContaining('Ivanov'), findsNothing);
    expect(find.byKey(const Key('lesson-qr-today')), findsOneWidget);
    final first = find.text('TEST-EXAM first');
    expect(
      tester.getTopLeft(first).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('lesson-card-today'))).dy,
      ),
    );
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.byType(ExamDetailsSheet), findsOneWidget);
    expect(find.text('Exam details'), findsOneWidget);
    expect(find.text('ORAL EXAM'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ExamDetailsSheet),
        matching: find.text('Changed'),
      ),
      findsOneWidget,
    );
    expect(find.text('304, B'), findsNWidgets(3));
    expect(find.byType(LessonDetailsSheet), findsNothing);
  });

  testWidgets('cold dashboard restores marks for all lessons on two dates', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final attendance = _DashboardAttendance();
    final first = attendance.pending['first'] = Completer<MyAttendanceStatus>();
    final schedule = _CurrentSchedule([
      _lesson('old', '2026-12-10'),
      _lesson('first', '2026-12-11'),
      _lesson('second', '2026-12-11', start: '10:00'),
      _lesson('third', '2026-12-12'),
      _lesson('fourth', '2026-12-12', start: '10:00'),
      _lesson('hidden', '2026-12-13'),
    ], following: const {});
    await _pump(
      tester,
      locale: const Locale('en'),
      attendance: attendance,
      sessions: const [],
      currentSchedule: schedule,
    );
    expect(attendance.reads, ['first', 'second', 'third', 'fourth']);
    expect(schedule.requestedWeeks, isEmpty);
    final fourth = find.byKey(const Key('lesson-card-fourth'));
    await tester.scrollUntilVisible(
      fourth,
      100,
      scrollable: find.byType(Scrollable),
    );
    expect(fourth, findsOneWidget);
    expect(
      find.byKey(const Key('lesson-card-hidden'), skipOffstage: false),
      findsNothing,
    );
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
    await tester.pumpAndSettle();
    final card = find.byKey(const Key('lesson-card-first'));
    expect(card, findsOneWidget);
    expect(find.text('Absent'), findsNothing);
    expect(find.text('Present'), findsNothing);

    // A pull-to-refresh while the first lookup is pending joins that lookup.
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    await refresh;
    expect(attendance.reads.where((id) => id == 'first'), hasLength(1));
    first.complete(_DashboardAttendance.status(0));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: card, matching: find.text('Present')),
      findsOneWidget,
    );
    await tester.binding.setSurfaceSize(const Size(440, 1300));
    await tester.pumpAndSettle();
    expect(attendance.reads, [
      'first',
      'second',
      'third',
      'fourth',
      'second',
      'third',
      'fourth',
    ]);
  });

  testWidgets('manual dashboard refresh applies teacher edits and removal', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final attendance = _DashboardAttendance()..marks['lesson'] = 0;
    await _pump(
      tester,
      locale: const Locale('en'),
      attendance: attendance,
      sessions: [_lesson('lesson', '2026-12-11')],
    );
    expect(find.text('Present'), findsOneWidget);
    final indicator = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    attendance.marks['lesson'] = 1;
    final refresh = indicator.onRefresh();
    await tester.pumpAndSettle();
    await refresh;
    expect(find.text('Absent'), findsOneWidget);
    expect(find.text('Present'), findsNothing);

    attendance.marks['lesson'] = null;
    final afterRemoval = indicator.onRefresh();
    await tester.pumpAndSettle();
    await afterRemoval;
    expect(find.text('Absent'), findsNothing);
    expect(find.byKey(const Key('lesson-qr-lesson')), findsOneWidget);
    expect(attendance.reads, ['lesson', 'lesson', 'lesson']);
  });
  testWidgets(
    'keeps an ongoing lesson when midnight changes the schedule week',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var now = DateTime(2026, 12, 13, 23, 59, 59);
      final schedule = _CurrentSchedule([
        _lesson('overnight', '2026-12-13', start: '23:30', end: '00:05'),
      ]);
      await _pump(
        tester,
        locale: const Locale('en'),
        sessions: const [],
        currentSchedule: schedule,
        now: () => now,
      );
      final ongoing = find.byKey(const Key('lesson-card-overnight'));
      expect(ongoing, findsOneWidget);

      now = DateTime(2026, 12, 14);
      schedule.publishWeek(16, [_lesson('monday', '2026-12-14')]);
      await tester.pump(const Duration(seconds: 1));
      expect(ongoing, findsOneWidget);
      expect(find.text('Today, December 14'), findsOneWidget);

      now = DateTime(2026, 12, 14, 0, 5);
      await tester.pump(const Duration(minutes: 5));
      expect(ongoing, findsNothing);
    },
  );
  testWidgets('uses the configured campus date instead of the device date', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pump(
      tester,
      locale: const Locale('en'),
      useCampusClock: true,
      sessions: [
        _lesson('previous-day', '2026-12-11'),
        _lesson('today', '2026-12-12'),
      ],
    );
    expect(find.byKey(const Key('lesson-card-previous-day')), findsNothing);
    expect(find.text('Today, December 12'), findsOneWidget);
  });

  testWidgets(
    'loads the next available week when the current week is exhausted',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final schedule = _CurrentSchedule(
        [_lesson('finished', '2026-12-11')],
        following: {
          16: [],
          17: [_lesson('next-published', '2026-12-21')],
        },
      );
      await _pump(
        tester,
        locale: const Locale('en'),
        sessions: const [],
        now: () => DateTime(2026, 12, 11, 12),
        currentSchedule: schedule,
      );
      expect(find.byKey(const Key('lesson-card-finished')), findsNothing);
      expect(
        find.byKey(const Key('lesson-card-next-published')),
        findsOneWidget,
      );
      expect(schedule.requestedWeeks, [16, 17, 18]);
    },
  );
  testWidgets(
    'fills a missing date from the next week and reuses it at lesson end',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var now = DateTime(2026, 12, 11, 10, 59, 50);
      final schedule = _CurrentSchedule(
        [_lesson('friday', '2026-12-11')],
        following: {
          16: [_lesson('monday', '2026-12-14')],
          17: [_lesson('next-monday', '2026-12-21')],
        },
      );
      await _pump(
        tester,
        locale: const Locale('en'),
        sessions: const [],
        now: () => now,
        currentSchedule: schedule,
      );
      expect(find.byKey(const Key('lesson-card-friday')), findsOneWidget);
      expect(find.byKey(const Key('lesson-card-monday')), findsOneWidget);
      expect(find.byKey(const Key('lesson-card-next-monday')), findsNothing);
      expect(schedule.requestedWeeks, [16]);

      now = DateTime(2026, 12, 11, 11);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lesson-card-friday')), findsNothing);
      expect(find.byKey(const Key('lesson-card-monday')), findsOneWidget);
      expect(find.byKey(const Key('lesson-card-next-monday')), findsOneWidget);
      expect(schedule.requestedWeeks, [16, 17]);
    },
  );
  testWidgets(
    'replaces an ended lesson at its boundary on the open dashboard',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var now = DateTime(2026, 12, 11, 10, 59, 50);
      final attendance = _DashboardAttendance();
      await _pump(
        tester,
        locale: const Locale('en'),
        attendance: attendance,
        now: () => now,
        sessions: [
          _lesson('current', '2026-12-11'),
          _lesson('next', '2026-12-12'),
          _lesson('third', '2026-12-13'),
          _lesson('fourth', '2026-12-14'),
        ],
      );
      expect(find.byKey(const Key('lesson-card-current')), findsOneWidget);
      expect(find.byKey(const Key('lesson-card-fourth')), findsNothing);
      expect(find.byKey(const Key('lesson-card-third')), findsNothing);
      expect(attendance.reads, ['current', 'next']);
      now = DateTime(2026, 12, 11, 11);
      await tester.pump(const Duration(seconds: 10));
      expect(find.byKey(const Key('lesson-card-current')), findsNothing);
      expect(find.byKey(const Key('lesson-card-third')), findsOneWidget);
      expect(find.byKey(const Key('lesson-card-fourth')), findsNothing);
      expect(attendance.reads, ['current', 'next', 'next', 'third']);
    },
  );

  testWidgets(
    'recalculates ended lessons after returning from the background',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.binding.setSurfaceSize(const Size(420, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var now = DateTime(2026, 12, 11, 10, 45);
      final attendance = _DashboardAttendance()..marks['tomorrow'] = 0;
      await _pump(
        tester,
        locale: const Locale('en'),
        attendance: attendance,
        now: () => now,
        sessions: [
          _lesson('current', '2026-12-11'),
          _lesson('tomorrow', '2026-12-12'),
          _lesson('following', '2026-12-13'),
        ],
      );
      expect(find.byKey(const Key('lesson-card-current')), findsOneWidget);
      expect(find.text('Present'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = DateTime(2026, 12, 11, 11, 1);
      attendance.marks['tomorrow'] = 2;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lesson-card-current')), findsNothing);
      expect(find.byKey(const Key('lesson-card-tomorrow')), findsOneWidget);
      expect(find.byKey(const Key('lesson-card-following')), findsOneWidget);
      expect(find.text('Late'), findsOneWidget);
      expect(attendance.reads, [
        'current',
        'tomorrow',
        'tomorrow',
        'following',
      ]);
    },
  );
  for (final (language, today, monday, location, roomOnly) in [
    (
      'ru',
      'Сегодня, 11 декабря',
      'Понедельник, 14 декабря',
      'Корпус 2 · ауд. 206',
      'ауд. 101',
    ),
    (
      'kk',
      'Бүгін, 11 желтоқсан',
      'Дүйсенбі, 14 желтоқсан',
      '2-корпус · 206-ауд.',
      '101-ауд.',
    ),
    (
      'en',
      'Today, December 11',
      'Monday, December 14',
      'Building 2 · Room 206',
      'Room 101',
    ),
  ]) {
    testWidgets(
      'groups calendar dates and localizes lesson cards in $language',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 1350));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        ScheduleSection? opened;
        final locale = Locale(language);
        await _pump(
          tester,
          locale: locale,
          brightness: language == 'en' ? Brightness.dark : Brightness.light,
          scale: 2,
          sessions: [
            _lesson('monday', '2026-12-14', roomId: 'science'),
            _lesson('first', '2026-12-11', room: '206/2'),
            _lesson(
              'second',
              '2026-12-11T00:00:00Z',
              room: '101',
              cancelled: true,
            ),
          ],
          onSchedule: (section) => opened = section,
        );

        final firstCard = find.byKey(const Key('lesson-card-first'));
        final secondCard = find.byKey(const Key('lesson-card-second'));
        final mondayCard = find.byKey(const Key('lesson-card-monday'));
        final todayLabel = find.text(today);
        final mondayLabel = find.text(monday);
        final l10n = lookupAppLocalizations(locale);
        await tester.tap(find.text(l10n.studentOpenSchedule));
        expect(opened, ScheduleSection.lessons);
        final scrollable = find.byType(Scrollable);
        await tester.scrollUntilVisible(firstCard, 100, scrollable: scrollable);
        expect(todayLabel, findsOneWidget);
        expect(
          tester.getTopLeft(todayLabel).dy,
          lessThan(tester.getTopLeft(firstCard).dy),
        );
        expect(find.text(location), findsOneWidget);

        final start = find.descendant(
          of: firstCard,
          matching: find.text('09:05'),
        );
        final end = find.descendant(
          of: firstCard,
          matching: find.text('11:00'),
        );
        expect(
          tester.getTopLeft(start).dy,
          lessThan(tester.getTopLeft(end).dy),
        );
        final subject = find.descendant(
          of: firstCard,
          matching: find.text(_longSubject),
        );
        expect(tester.widget<Text>(subject).maxLines, 2);
        expect(tester.widget<Text>(subject).overflow, TextOverflow.ellipsis);
        final qr = find.byKey(const Key('lesson-qr-first'));
        final button = tester.widget<IconButton>(qr);
        expect(button.onPressed, isNotNull);
        expect(button.tooltip, l10n.attendanceScanQr);
        expect(button.iconSize, 25);
        expect(button.icon, isA<Icon>());
        expect(tester.getSize(qr), const Size.square(48));
        expect(button.style?.backgroundColor?.resolve({}), Colors.transparent);
        expect(
          button.style?.overlayColor?.resolve({WidgetState.pressed})?.a,
          greaterThan(0),
        );

        ProviderScope.containerOf(tester.element(firstCard))
            .read(confirmedAttendanceProvider.notifier)
            .accept('first', 0);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: firstCard,
            matching: find.text(l10n.attendanceStatusPresent),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: firstCard,
            matching: find.byIcon(Icons.check_circle_outline),
          ),
          findsOneWidget,
        );
        expect(qr, findsNothing);

        await tester.scrollUntilVisible(
          secondCard,
          100,
          scrollable: scrollable,
        );
        expect(find.text(roomOnly), findsOneWidget);
        await tester.scrollUntilVisible(
          mondayCard,
          100,
          scrollable: scrollable,
        );
        expect(mondayLabel, findsOneWidget);
        expect(
          tester.getTopLeft(mondayLabel).dy,
          lessThan(tester.getTopLeft(mondayCard).dy),
        );
        expect(find.text('Science / Library'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final language in ['ru', 'kk', 'en']) {
    testWidgets('keeps the lesson header accessible in landscape ($language)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 1100);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final locale = Locale(language);
      final l10n = lookupAppLocalizations(locale);
      await _pump(
        tester,
        locale: locale,
        brightness: language == 'en' ? Brightness.dark : Brightness.light,
        scale: 2,
        sessions: [_lesson('landscape', '2026-12-11', room: '206/2')],
      );
      final title = find.descendant(
        of: find.byKey(const Key('lesson-card-landscape')),
        matching: find.text(_longSubject),
      );
      await tester.scrollUntilVisible(title, 100);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.byType(PinnedHeaderSliver), findsNothing);

      tester.view.physicalSize = const Size(640, 320);
      await tester.pumpAndSettle();

      final details = find.byType(LessonDetailsSheet);
      final header = find.text(l10n.scheduleDetails);
      final close = find.byTooltip(l10n.studentUiClose);
      expect(find.byType(PinnedHeaderSliver), findsOneWidget);
      expect(header.hitTestable(), findsOneWidget);
      expect(close.hitTestable(), findsOneWidget);
      final scrollable = find.descendant(
        of: details,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text(l10n.attendanceLessonNotStarted),
        100,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.pixels, greaterThan(0));
      expect(header.hitTestable(), findsOneWidget);
      expect(close.hitTestable(), findsOneWidget);
      expect(
        find.text(l10n.attendanceLessonNotStarted).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(details, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (language, date, location) in [
    ('ru', '11 декабря, пятница', 'Корпус 2 · ауд. 206'),
    ('kk', '11 желтоқсан, жұма', '2-корпус · 206-ауд.'),
    ('en', 'Friday, 11 December', 'Building 2 · Room 206'),
  ]) {
    testWidgets('details fit, scroll and localize the date in $language', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final locale = Locale(language);
      final l10n = lookupAppLocalizations(locale);
      await _pump(
        tester,
        locale: locale,
        brightness: language == 'ru' ? Brightness.dark : Brightness.light,
        scale: 2,
        sessions: [_lesson('future', '2026-12-11T00:00:00Z', room: '206/2')],
      );
      final heading = find.text(l10n.studentUpcomingEvents);
      expect(
        tester.getTopLeft(heading).dx,
        tester.getTopLeft(find.text(l10n.studentUniversityServices)).dx,
      );
      expect(
        tester.getTopLeft(find.text(l10n.studentOpenSchedule)).dy,
        greaterThan(tester.getBottomLeft(heading).dy),
      );
      final title = find.descendant(
        of: find.byKey(const Key('lesson-card-future')),
        matching: find.text(_longSubject),
      );
      await tester.scrollUntilVisible(title, 150);
      await tester.tap(title);
      await tester.pumpAndSettle();

      final details = find.byType(LessonDetailsSheet);
      final scrollable = find.descendant(
        of: details,
        matching: find.byType(Scrollable),
      );
      Finder textInSheet(String text) =>
          find.descendant(of: details, matching: find.text(text));
      expect(textInSheet(_longSubject), findsOneWidget);
      expect(textInSheet(date), findsOneWidget);
      final time = textInSheet('09:05–11:00');
      final period = textInSheet(l10n.studentUiLessonSlot('2'));
      await tester.scrollUntilVisible(time, 100, scrollable: scrollable);
      expect(
        tester.getCenter(period).dx,
        greaterThan(tester.getCenter(time).dx),
      );
      expect(
        tester.getCenter(period).dy,
        closeTo(tester.getCenter(time).dy, 1),
      );
      expect(
        tester.getTopLeft(textInSheet(location)).dy,
        greaterThan(tester.getTopLeft(time).dy),
      );
      for (final label in [
        location,
        _teacher,
        'Айтжан Иманов',
        'КН-32',
        l10n.studentUiSyllabusModule,
        l10n.attendanceLessonNotStarted,
      ]) {
        await tester.scrollUntilVisible(
          textInSheet(label),
          100,
          scrollable: scrollable,
        );
      }
      await tester.pumpAndSettle();
      expect(textInSheet(l10n.attendanceStatusAbsent), findsNothing);
      expect(textInSheet(l10n.attendanceNotMarked), findsNothing);
      expect(
        find.descendant(
          of: details,
          matching: find.textContaining('${l10n.attendanceEntryNotYet}:'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: details, matching: find.textContaining('8:55')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      tester.state<ScrollableState>(scrollable).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.studentUiClose));
      await tester.pumpAndSettle();
      expect(details, findsNothing);
    });
  }

  testWidgets('shows tomorrow and handles a missing room or building', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pump(
      tester,
      locale: const Locale('ru'),
      sessions: [
        _lesson('today', '2026-12-11', room: '206 (2)'),
        _lesson('tomorrow', '2026-12-12', room: ' (3)'),
        _lesson('no-room', '2026-12-12'),
      ],
    );
    expect(find.text('Завтра, 12 декабря'), findsOneWidget);
    expect(find.text('Корпус 2 · ауд. 206'), findsOneWidget);
    expect(find.text('Корпус 3'), findsOneWidget);
    expect(find.text('Аудитория не назначена'), findsOneWidget);
  });

  testWidgets('shows the empty schedule message without a date group', (
    tester,
  ) async {
    await _pump(tester, locale: const Locale('en'), sessions: []);
    expect(find.text('No upcoming lessons'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_today_outlined), findsNothing);
    expect(find.byIcon(Icons.qr_code_2), findsNothing);
  });
}
