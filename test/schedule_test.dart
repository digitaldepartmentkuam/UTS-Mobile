import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';

import 'helpers/http.dart';

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'helpers/personal_exam.dart';

import 'package:flutter_application_1/features/student/schedule/domain/exam_session.dart';
import 'package:flutter_application_1/features/student/schedule/application/personal_exams.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/data/api_schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/schedule_screen.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_details_sheet.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_header.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_week_list.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

class _FailingRepository
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  int calls = 0;
  @override
  Future<StudentProfile> getStudent() async {
    calls++;
    throw const ScheduleFailure(400);
  }

  @override
  Future<List<AcademicTerm>> getTerms() => throw UnimplementedError();
  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) => throw UnimplementedError();
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) =>
      throw UnimplementedError();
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
  @override
  Future<Map<String, String>> getGroups() => throw UnimplementedError();
  @override
  Future<Map<String, String>> getRooms() => throw UnimplementedError();
  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) => throw UnimplementedError();
  @override
  Future<Map<String, String>> getTeachers() => throw UnimplementedError();
}

class _ReferencesRepository
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  _ReferencesRepository({this.sessions});

  final List<Map<String, dynamic>>? sessions;
  int subjectCalls = 0;
  int roomCalls = 0;
  int teacherCalls = 0;
  int groupCalls = 0;
  bool failRooms = false;
  int gridCalls = 0;
  int attendanceCalls = 0;
  int? attendanceMark = 1;
  bool failAttendance = false;

  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) async {
    subjectCalls++;
    return SubjectReferencePage(
      items: {'subject-$pageNumber': 'Дисциплина $pageNumber'},
      pageNumber: pageNumber,
      pageSize: pageSize,
      totalCount: 2001,
    );
  }

  @override
  Future<Map<String, String>> getRooms() async {
    roomCalls++;
    if (failRooms) throw const ScheduleFailure(503);
    return {'room': '301'};
  }

  @override
  Future<Map<String, String>> getTeachers() async {
    teacherCalls++;
    return {'teacher-1': 'Основной преподаватель'};
  }

  @override
  Future<Map<String, String>> getGroups() async {
    groupCalls++;
    return {'group': 'БЖр-32', 'foreign': 'Объединённая группа'};
  }

  @override
  Future<StudentProfile> getStudent() async => _student();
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
      'sessions': sessions ?? [_classDto()],
    });
  }

  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async {
    attendanceCalls++;
    if (failAttendance) throw const ScheduleFailure(503);
    return _status(attendanceMark);
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) async => const CheckinResult(
    status: 0,
    verdict: CheckinVerdict.present,
    previousStatus: null,
  );
  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) async => const CheckinResult(
    status: 0,
    verdict: CheckinVerdict.present,
    previousStatus: null,
  );
}

MyAttendanceStatus _status(int? mark) => MyAttendanceStatusDto.fromJson({
  'marked': mark != null,
  'status': mark,
  'source': 2,
  'isMadeUp': false,
  'markedAt': '2026-10-30T09:01:00Z',
  'codeState': 'open',
  'codeWindowMin': 10,
  'codeOpensAt': null,
  'codeClosesAt': null,
  'codeSecondsToChange': 30,
});

Dio _dio(JsonQueueAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;

Map<String, dynamic> _classDto({
  String id = 'session',
  String date = '2026-10-26',
  String startTime = '09:00',
  String endTime = '09:50',
  int state = 0,
  List<Map<String, dynamic>>? groups,
  List<Map<String, dynamic>>? teachers,
}) => {
  'sessionID_Enc': id,
  'subjectID_Enc': 'subject',
  'activityType': 0,
  'weekNo': 9,
  'dayOfWeek': 1,
  'date': date,
  'slotNo': 1,
  'timeStart': startTime,
  'timeEnd': endTime,
  'roomID_Enc': 'room',
  'publishStatus': 1,
  'state': state,
  'cancelReason': state == 1 ? 'Причина' : null,
  'topicTitle': 'Тема занятия',
  'note': null,
  'teachers':
      teachers ??
      [
        {'teacherID_Enc': 'teacher-1', 'isPrimary': true},
      ],
  'groups':
      groups ??
      [
        {'groupID_Enc': 'group', 'subgroupID_Enc': null, 'isAllActive': true},
      ],
  'hasAttendance': true,
};

StudentProfile _student({Set<String> subgroups = const {'sub-1'}}) =>
    StudentProfile(
      idEnc: 'student',
      fullName: 'Student',
      groupIdEnc: 'group',
      groupName: 'БЖр-32',
      subgroupIdsEnc: subgroups,
    );

class _DelayedRepository extends _ReferencesRepository {
  final pending = <Completer<TimetableGrid>>[];
  bool delay = false;
  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) {
    if (!delay) {
      return super.getGrid(
        termIdEnc: termIdEnc,
        groupIdEnc: groupIdEnc,
        week: week,
      );
    }
    final request = Completer<TimetableGrid>();
    pending.add(request);
    return request.future;
  }
}

class _TwoTermRepository extends _ReferencesRepository {
  @override
  Future<List<AcademicTerm>> getTerms() async => [
    ...await super.getTerms(),
    AcademicTerm(
      idEnc: 'spring',
      name: '2',
      startDate: DateTime(2027, 1, 1),
      endDate: DateTime(2027, 6, 30),
      weeksCount: 24,
      isActive: false,
    ),
  ];
}

TimetableGrid _gridFor(int week) => TimetableGridDto.fromJson({
  'weekNo': week,
  'dates': ['2026-12-02'],
  'sessions': <Object>[],
});

void main() {
  for (final language in ['ru', 'kk', 'en']) {
    for (final brightness in Brightness.values) {
      testWidgets('exam rows at 320dp and 2x $language $brightness', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 1800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final locale = Locale(language);
        final l = lookupAppLocalizations(locale);
        final subject =
            'Длинное название дисциплины и дополнительные материалы ' * 3;
        final written = ExamSession.fromJson({
          ...examRow('written'),
          'primaryExaminer': 'Ivanov Александр Константинович ' * 4,
          'form': {'name': 'Письменный экзамен'},
          'changedAt': null,
          'subject': subject,
        });
        final oral = ExamSession.fromJson(examRow('oral'));
        final cancelled = ExamSession.fromJson({
          ...examRow('test', cancelled: true),
          'form': {'name': 'Тестирование'},
        });
        final lesson = TimetableSessionDto.tryFromJson(_classDto())!;
        final days = <List<TimetableSession>>[
          [written, oral],
          [cancelled],
          [written, oral, lesson],
          [lesson],
          [lesson, lesson],
        ];
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: locale,
              theme: ThemeData(brightness: brightness),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: CustomScrollView(
                    slivers: [
                      ScheduleWeekListSliver(
                        groups: [
                          for (var i = 0; i < days.length; i++)
                            ScheduleDayGroup(
                              date: DateTime(2026, 12, 16 + i),
                              sessions: days[i],
                            ),
                        ],
                        references: const AsyncLoading(),
                        onLessonTap: (session) =>
                            showScheduleDetails(context, session),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final label in [
          l.scheduleExamCount(2),
          l.scheduleExamCount(1),
          l.scheduleEventCount(3),
          l.scheduleLessonCount(1),
          l.scheduleLessonCount(2),
        ]) {
          expect(tester.widget<Text>(find.text(label)).maxLines, isNull);
        }
        expect(
          tester.widget<Text>(find.textContaining(' · 16').first).maxLines,
          isNull,
        );
        await tester.tap(find.text(l.scheduleExamCount(2)));
        await tester.pumpAndSettle();
        final day = find.byKey(
          const ValueKey('schedule-day-card-2026-12-16T00:00:00.000'),
        );
        Finder inside(Finder matcher) =>
            find.descendant(of: day, matching: matcher);
        expect(inside(find.text(l.scheduleWrittenExam)), findsOneWidget);
        expect(inside(find.text(l.scheduleOralExam)), findsOneWidget);
        expect(inside(find.text(l.scheduleExamChanged)), findsOneWidget);
        expect(inside(find.byIcon(Icons.chevron_right)), findsNWidgets(2));
        expect(
          inside(find.byIcon(Icons.location_on_outlined)),
          findsNWidgets(2),
        );
        expect(inside(find.byIcon(Icons.assignment_outlined)), findsNothing);
        expect(tester.widget<Text>(inside(find.text(subject))).maxLines, 2);
        expect(tester.takeException(), isNull);
        await tester.tap(inside(find.text(subject)));
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(find.text(subject).last).maxLines, isNull);
        final sheet = find.byType(ExamDetailsSheet);
        Finder detail(Finder matcher) =>
            find.descendant(of: sheet, matching: matcher);
        expect(detail(find.text(l.scheduleExamDetails)), findsOneWidget);
        expect(detail(find.byTooltip(l.studentUiClose)), findsOneWidget);
        expect(tester.getSize(sheet).width, 320);
        final scroll = detail(find.byType(Scrollable));
        await tester.scrollUntilVisible(
          detail(find.text(l.studentUiLessonTimeAndPlace)),
          180,
          scrollable: scroll,
        );
        expect(detail(find.text('08:30–10:00')), findsOneWidget);
        await tester.scrollUntilVisible(
          detail(find.textContaining('Ivanov')),
          180,
          scrollable: scroll,
        );
        expect(detail(find.text(l.scheduleExaminers)), findsOneWidget);
        expect(detail(find.text(l.attendanceCheckinTitle)), findsNothing);
        expect(detail(find.text(l.studentUiStudyGroups)), findsNothing);
        expect(detail(find.byIcon(Icons.qr_code_scanner)), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('week merges exams in start order and keeps other weeks out', (
    tester,
  ) async {
    final repo = _ReferencesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scheduleNowProvider.overrideWithValue(() => DateTime(2026, 10, 26)),
          scheduleRepositoryProvider.overrideWithValue(repo),
          scheduleReferenceRepositoryProvider.overrideWithValue(repo),
          attendanceCheckinRepositoryProvider.overrideWithValue(repo),
          examsProvider.overrideWithValue((
            rows: [
              ExamSession.fromJson(examRow('today', date: '2026-10-26')),
              ExamSession.fromJson(examRow('later', date: '2026-11-02')),
            ],
            error: true,
            loading: false,
          )),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ScheduleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l = lookupAppLocalizations(const Locale('ru'));
    expect(find.text(l.scheduleExamFailure), findsOneWidget);
    final groups = tester
        .widget<ScheduleWeekListSliver>(find.byType(ScheduleWeekListSliver))
        .groups;
    expect(groups.single.sessions.map((s) => s.idEnc), [
      'exam:today',
      'session',
    ]);
  });

  testWidgets('cancelled exam remains accessible if lesson API fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scheduleRepositoryProvider.overrideWithValue(_FailingRepository()),
          scheduleReferenceRepositoryProvider.overrideWithValue(
            _ReferencesRepository(),
          ),
          examsProvider.overrideWithValue((
            rows: [ExamSession.fromJson(examRow('X', cancelled: true))],
            error: false,
            loading: false,
          )),
        ],
        child: MaterialApp(
          locale: const Locale('kk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ScheduleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l = lookupAppLocalizations(const Locale('kk'));
    expect(find.text(l.scheduleLessonsFailure), findsOneWidget);
    await tester.tap(find.text(l.scheduleExamCount(1)));
    await tester.pumpAndSettle();
    expect(find.textContaining(l.studentUiLessonCancelled), findsOneWidget);
    expect(find.textContaining('Ауызша'), findsOneWidget);
    await tester.tap(find.text('TEST-EXAM X'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ExamDetailsSheet),
        matching: find.text(l.studentUiLessonCancelled),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip(l.studentUiClose));
    await tester.pumpAndSettle();
    expect(find.byType(ExamDetailsSheet), findsNothing);
    expect(find.byIcon(Icons.qr_code_scanner), findsNothing);
  });

  testWidgets(
    'dashboard lessons show marks and schedule lessons only show details arrows',
    (tester) async {
      final repository = _ReferencesRepository();
      final container = ProviderContainer(
        overrides: [
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final sessions = TimetableGridDto.fromJson({
        'weekNo': 9,
        'dates': ['2026-10-26', '2026-10-27'],
        'sessions': [_classDto(), _classDto(id: 'future', date: '2026-10-27')],
      }).sessions;
      const references = AsyncData(ScheduleReferences());
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ListView(
                children: [
                  LessonCard(
                    session: sessions.first,
                    references: references,
                    onTap: () {},
                  ),
                  LessonListCard(
                    sessions: sessions,
                    references: references,
                    onLessonTap: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.attendanceCalls, 0);
      final card = find.byKey(const Key('lesson-card-session')).first;
      Finder inside(Finder finder) =>
          find.descendant(of: card, matching: finder);
      expect(find.text('Absent'), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsNWidgets(2));
      expect(inside(find.byIcon(Icons.chevron_right)), findsNothing);
      expect(find.byKey(const Key('lesson-qr-session')), findsOneWidget);

      repository.attendanceMark = 0;
      await container
          .read(attendanceActionProvider.notifier)
          .submitQr('session', 'token');
      await tester.pumpAndSettle();
      expect(repository.attendanceCalls, 1);
      expect(find.text('Present'), findsOneWidget);
      final checkmark = inside(find.byIcon(Icons.check_circle_outline));
      expect(checkmark, findsOneWidget);
      expect(
        tester.getCenter(checkmark).dx,
        greaterThan(tester.getCenter(inside(find.text('Present'))).dx),
      );
      expect(find.byKey(const Key('lesson-qr-session')), findsNothing);
      expect(find.byKey(const Key('lesson-qr-future')), findsNothing);

      final controller = container.read(confirmedAttendanceProvider.notifier);
      repository.attendanceMark = 1;
      await controller.refreshRecent();
      await tester.pumpAndSettle();
      expect(repository.attendanceCalls, 2);
      expect(find.text('Absent'), findsOneWidget);
      expect(find.byKey(const Key('lesson-qr-session')), findsOneWidget);
      expect(inside(find.byIcon(Icons.cancel_outlined)), findsNothing);
      expect(
        tester
            .widget<IconButton>(
              inside(find.byKey(const Key('lesson-qr-session'))),
            )
            .onPressed,
        isNotNull,
      );

      repository.attendanceMark = 2;
      await controller.refreshRecent();
      await tester.pumpAndSettle();
      expect(inside(find.text('Late')), findsOneWidget);
      expect(inside(find.byIcon(Icons.schedule_outlined)), findsOneWidget);
      expect(find.byKey(const Key('lesson-qr-session')), findsNothing);

      repository.attendanceMark = 3;
      await controller.refreshRecent();
      await tester.pumpAndSettle();
      expect(inside(find.text('Excused')), findsOneWidget);
      expect(inside(find.byIcon(Icons.event_available_outlined)), findsNothing);
      expect(find.byKey(const Key('lesson-qr-session')), findsOneWidget);

      repository.failAttendance = true;
      await controller.refreshRecent();
      await tester.pumpAndSettle();
      expect(inside(find.text('Excused · not updated')), findsOneWidget);
      expect(inside(find.byIcon(Icons.event_available_outlined)), findsNothing);
      expect(find.byKey(const Key('lesson-qr-session')), findsOneWidget);

      repository
        ..failAttendance = false
        ..attendanceMark = 99;
      await controller.refreshRecent();
      await tester.pumpAndSettle();
      expect(inside(find.text('Unknown status')), findsNothing);
      expect(inside(find.byIcon(Icons.help_outline)), findsNothing);
      expect(find.byKey(const Key('lesson-qr-session')), findsOneWidget);

      repository.attendanceMark = null;
      await controller.refreshRecent();
      await tester.pumpAndSettle();
      expect(repository.attendanceCalls, 7);
      expect(find.text('Absent'), findsNothing);
      expect(find.text('Present'), findsNothing);
    },
  );
  testWidgets('current schedule switches terms at the period boundary', (
    tester,
  ) async {
    final repository = _TwoTermRepository();
    var now = DateTime(2026, 12, 31, 23, 59, 59);
    final container = ProviderContainer(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(repository),
        scheduleNowProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    container.listen(currentScheduleProvider, (_, _) {});
    expect(
      (await container.read(currentScheduleProvider.future)).term.idEnc,
      'term',
    );
    now = DateTime(2027, 1, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    final updated = container.read(currentScheduleProvider).requireValue;
    expect(updated.term.idEnc, 'spring');
    expect(updated.week, 1);
    expect(repository.gridCalls, 2);
    container.dispose();
  });

  for (final logout in [false, true]) {
    testWidgets(
      'week rollover handles ${logout ? 'session invalidation' : 'load failure'}',
      (tester) async {
        final repository = _DelayedRepository();
        var now = DateTime(2026, 10, 25, 23, 59, 59);
        final container = ProviderContainer(
          overrides: [
            scheduleRepositoryProvider.overrideWithValue(repository),
            scheduleNowProvider.overrideWithValue(() => now),
          ],
        );
        addTearDown(container.dispose);
        container.listen(currentScheduleProvider, (_, _) {});
        final initial = await container.read(currentScheduleProvider.future);

        repository.delay = true;
        now = DateTime(2026, 10, 26);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        final pending = repository.pending.single;
        if (logout) {
          repository.delay = false;
          container.invalidate(currentScheduleProvider);
          await container.read(currentScheduleProvider.future);
          pending.complete(_gridFor(18));
          await tester.pump();
          expect(
            container.read(currentScheduleProvider).requireValue.week,
            initial.week + 1,
          );
        } else {
          pending.completeError(const ScheduleFailure(503));
          await tester.pump();
          expect(
            container.read(currentScheduleProvider).error,
            isA<ScheduleFailure>(),
          );
          expect(repository.pending, hasLength(1));
        }
        container.dispose();
      },
    );
  }

  for (final resume in [false, true]) {
    testWidgets(
      'current schedule rolls over ${resume ? 'on resume' : 'at midnight'}',
      (tester) async {
        final repository = _ReferencesRepository();
        var now = DateTime(2026, 10, 25, 23, 59, 59);
        final container = ProviderContainer(
          overrides: [
            scheduleRepositoryProvider.overrideWithValue(repository),
            scheduleNowProvider.overrideWithValue(() => now),
          ],
        );
        addTearDown(container.dispose);
        container.listen(scheduleProvider, (_, _) {});
        await container.read(scheduleProvider.future);
        final initial = container.read(currentScheduleProvider).requireValue;
        await container.read(scheduleProvider.notifier).changeWeek(-1);
        final selectedWeek = container.read(scheduleProvider).requireValue.week;

        if (resume) {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.hidden,
          );
        }
        now = DateTime(2026, 10, 26);
        if (resume) {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        }
        await tester.pump(Duration(seconds: resume ? 0 : 1));
        await tester.pump();

        expect(
          container.read(currentScheduleProvider).requireValue.week,
          initial.week + 1,
        );
        expect(
          container.read(scheduleProvider).requireValue.week,
          selectedWeek,
        );
        expect(repository.gridCalls, 3);
        now = DateTime(2026, 10, 27);
        await tester.pump(const Duration(days: 1));
        expect(repository.gridCalls, 3);
        container.dispose();
      },
    );
  }
  for (final locale in ['ru', 'kk', 'en']) {
    testWidgets('compact schedule settings fit narrow large text ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _ReferencesRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [scheduleRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  return ref
                      .watch(scheduleProvider)
                      .when(
                        data: (data) => ScheduleHeader(data: data),
                        loading: () => const SizedBox.shrink(),
                        error: (error, stack) => Text(error.toString()),
                      );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('schedule-current-term')), findsNothing);
      final previous = find.byKey(const Key('schedule-previous-week'));
      final next = find.byKey(const Key('schedule-next-week'));
      final settings = find.byKey(const Key('schedule-settings-button'));
      expect(
        tester.getCenter(previous).dx,
        lessThan(tester.getCenter(next).dx),
      );
      expect(
        tester.getCenter(next).dx,
        lessThan(tester.getCenter(settings).dx),
      );
      final calls = repository.gridCalls;
      await tester.tap(find.byKey(const Key('schedule-settings-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('schedule-current-term')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('schedule-current-week')),
      );
      await tester.pumpAndSettle();
      expect(repository.gridCalls, calls);
      expect(tester.takeException(), isNull);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tap(find.byKey(const Key('schedule-settings-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('schedule-current-term')), findsNothing);
      expect(find.byKey(const Key('schedule-settings-button')), findsOneWidget);
    });
  }

  test(
    'dashboard snapshot stays on current week and term while browsing',
    () async {
      final repo = _ReferencesRepository();
      final container = ProviderContainer(
        overrides: [
          scheduleRepositoryProvider.overrideWithValue(repo),
          scheduleReferenceRepositoryProvider.overrideWithValue(repo),
          attendanceCheckinRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      final dashboard = await container.read(currentScheduleProvider.future);
      final initial = await container.read(scheduleProvider.future);
      expect(identical(initial, dashboard), isTrue);
      expect(repo.gridCalls, 1);
      final controller = container.read(scheduleProvider.notifier);
      await controller.changeWeek(initial.week == 1 ? 1 : -1);
      expect(
        container.read(scheduleProvider).requireValue.week,
        isNot(initial.week),
      );
      await controller.selectAcademicTerm(
        AcademicTerm(
          idEnc: 'other-term',
          name: '2',
          startDate: DateTime(2027, 1),
          endDate: DateTime(2027, 6),
          weeksCount: 18,
          isActive: false,
        ),
      );
      expect(
        container.read(scheduleProvider).requireValue.term.idEnc,
        'other-term',
      );
      expect(
        await container.read(currentScheduleProvider.future),
        same(dashboard),
      );
      final refreshed = await container.refresh(currentScheduleProvider.future);
      expect(refreshed.term.idEnc, dashboard.term.idEnc);
      expect(repo.gridCalls, 4);
    },
  );

  for (final failFirst in [false, true]) {
    test(
      'latest week/term request wins over stale ${failFirst ? "failure" : "success"}',
      () async {
        final repo = _DelayedRepository();
        final container = ProviderContainer(
          overrides: [
            scheduleRepositoryProvider.overrideWithValue(repo),
            scheduleReferenceRepositoryProvider.overrideWithValue(repo),
            attendanceCheckinRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);
        final initial = await container.read(scheduleProvider.future);
        repo.delay = true;
        final controller = container.read(scheduleProvider.notifier);
        final first = controller.changeWeek(initial.week == 1 ? 1 : -1);
        final term = AcademicTerm(
          idEnc: 'new-term',
          name: '2',
          startDate: DateTime(2027, 1),
          endDate: DateTime(2027, 6),
          weeksCount: 18,
          isActive: false,
        );
        final second = controller.selectAcademicTerm(term);
        repo.pending[1].complete(_gridFor(1));
        await second;
        if (failFirst) {
          repo.pending[0].completeError(const ScheduleFailure(503));
        } else {
          repo.pending[0].complete(_gridFor(2));
        }
        await first;
        final result = container.read(scheduleProvider).requireValue;
        expect(result.term.idEnc, term.idEnc);
        expect(result.changeError, isNull);
        expect(result.isChangingWeek, isFalse);
      },
    );
  }

  test('refresh discards a pending browse request', () async {
    final repo = _DelayedRepository();
    final container = ProviderContainer(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(repo),
        scheduleReferenceRepositoryProvider.overrideWithValue(repo),
        attendanceCheckinRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final initial = await container.read(scheduleProvider.future);
    repo.delay = true;
    final pending = container
        .read(scheduleProvider.notifier)
        .changeWeek(initial.week == 1 ? 1 : -1);
    repo.delay = false;
    await container.refresh(currentScheduleProvider.future);
    await container.read(scheduleProvider.future);
    repo.pending.single.complete(_gridFor(2));
    await pending;
    expect(container.read(scheduleProvider).requireValue.week, initial.week);
  });

  test('pending schedule request is safe after disposal', () async {
    final repo = _DelayedRepository();
    final container = ProviderContainer(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(repo),
        scheduleReferenceRepositoryProvider.overrideWithValue(repo),
        attendanceCheckinRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final initial = await container.read(scheduleProvider.future);
    repo.delay = true;
    final pending = container
        .read(scheduleProvider.notifier)
        .changeWeek(initial.week == 1 ? 1 : -1);
    container.dispose();
    repo.pending.single.complete(_gridFor(2));
    await pending;
  });

  for (final data in <Object?>[
    null,
    {},
    {'dates': [], 'sessions': {}},
    {'dates': 'bad', 'sessions': []},
  ]) {
    test('rejects malformed grid container ${jsonEncode(data)}', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = JsonQueueAdapter([
          JsonReply(200, {'data': data}),
        ]);
      await expectLater(
        ApiScheduleRepository(dio)
            .getGrid(termIdEnc: 'term', groupIdEnc: 'group', week: 1),
        throwsA(isA<ScheduleFailure>()),
      );
    });
  }

  test('rejects unsuccessful envelope despite a valid looking grid', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = JsonQueueAdapter([
        JsonReply(200, {
          'success': false,
          'data': {'dates': [], 'sessions': []},
        }),
      ]);
    await expectLater(
      ApiScheduleRepository(dio)
          .getGrid(termIdEnc: 'term', groupIdEnc: 'group', week: 1),
      throwsA(isA<ScheduleFailure>()),
    );
  });

  test('counts malformed rows and preserves valid timetable rows', () {
    final grid = TimetableGridDto.fromJson({
      'dates': ['2026-12-02'],
      'sessions': [
        null,
        42,
        'bad',
        {..._classDto(), 'slotNo': {}},
        _classDto(),
      ],
    });
    expect(grid.rawSessionCount, 5);
    expect(grid.invalidDateCount, 4);
    expect(grid.sessions, hasLength(1));
  });

  test('parses the confirmed GridDTO and October 2026 week dates', () {
    final grid = TimetableGridDto.fromJson({
      'weekNo': 9,
      'dates': [
        '2026-10-26',
        '2026-10-27',
        '2026-10-28',
        '2026-10-29',
        '2026-10-30',
        '2026-10-31',
      ],
      'slots': const [],
      'sessions': [_classDto()],
    });
    expect(grid.weekNo, 9);
    expect(grid.dates.map((date) => date.day), [26, 27, 28, 29, 30, 31]);
    expect(grid.sessions.single.slot.startTime, '09:00');
    expect(grid.sessions.single.topic, 'Тема занятия');
    expect(grid.invalidDateCount, 0);
  });

  test('parses multiple teachers and selects primary teacher', () {
    final session = TimetableSessionDto.tryFromJson(
      _classDto(
        teachers: [
          {'teacherID_Enc': 'teacher-1', 'isPrimary': false},
          {'teacherID_Enc': 'teacher-2', 'isPrimary': true},
        ],
      ),
    )!;
    expect(session.teachers, hasLength(2));
    expect(session.primaryTeacher?.idEnc, 'teacher-2');
  });

  test(
    'maps subjects, rooms, teachers and groups using confirmed fields',
    () async {
      final adapter = JsonQueueAdapter([
        const JsonReply(200, {
          'data': {
            'items': [
              {'subjectID_Enc': 'subject', 'name': 'Математика'},
            ],
            'pageNumber': 1,
            'pageSize': 2000,
            'totalCount': 1,
          },
        }),
        const JsonReply(200, {
          'data': [
            {
              'roomID_Enc': 'room',
              'roomNumber': '301',
              'buildingID_Enc': 'building',
            },
          ],
        }),
        const JsonReply(200, {
          'data': [
            {'staffID_Enc': 'teacher-1', 'fullName': 'Основной преподаватель'},
            {
              'staffID_Enc': 'teacher-2',
              'lastName': 'Дополнительный',
              'firstName': 'Преподаватель',
            },
          ],
        }),
        const JsonReply(200, {
          'data': [
            {'groupID_Enc': 'group', 'groupName': 'БЖр-32'},
            {'groupID_Enc': 'foreign', 'groupName': 'Объединённая группа'},
          ],
        }),
      ]);
      final repository = ApiScheduleRepository(_dio(adapter));
      expect(
        (await repository.getSubjectsPage(pageNumber: 1)).items['subject'],
        'Математика',
      );
      expect((await repository.getRooms())['room'], '301');
      final teachers = await repository.getTeachers();
      expect(teachers['teacher-1'], 'Основной преподаватель');
      expect(teachers['teacher-2'], 'Дополнительный Преподаватель');
      expect((await repository.getGroups())['group'], 'БЖр-32');
    },
  );

  test(
    'loads all subject pages once and resolves partial failures independently',
    () async {
      final repository = _ReferencesRepository()..failRooms = true;
      final container = ProviderContainer(
        overrides: [
          scheduleRepositoryProvider.overrideWithValue(repository),
          scheduleReferenceRepositoryProvider.overrideWithValue(repository),
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final references = await container.read(
        scheduleReferencesProvider.future,
      );
      expect(references.subjects, {
        'subject-1': 'Дисциплина 1',
        'subject-2': 'Дисциплина 2',
      });
      expect(repository.subjectCalls, 2);
      expect(references.failed, {ScheduleReferenceKind.rooms});
      expect(references.teachers['teacher-1'], 'Основной преподаватель');
    },
  );

  test('switching schedule week does not reload reference catalogs', () async {
    final repository = _ReferencesRepository();
    final container = ProviderContainer(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(repository),
        scheduleReferenceRepositoryProvider.overrideWithValue(repository),
        attendanceCheckinRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await container.read(scheduleReferencesProvider.future);
    await container.read(scheduleProvider.future);
    await container.read(scheduleProvider.notifier).changeWeek(1);
    expect(repository.subjectCalls, 2);
    expect(repository.roomCalls, 1);
    expect(repository.teacherCalls, 1);
    expect(repository.groupCalls, 1);
  });

  test('keeps personal attendance status endpoint', () async {
    final adapter = JsonQueueAdapter([
      const JsonReply(200, {
        'data': {
          'marked': true,
          'status': 1,
          'source': 2,
          'isMadeUp': false,
          'markedAt': '2026-10-30T09:01:00Z',
          'codeState': 'open',
          'codeWindowMin': 10,
          'codeSecondsToChange': 30,
        },
      }),
    ]);
    final repository = ApiScheduleRepository(_dio(adapter));
    expect((await repository.getAttendanceStatus('session')).marked, isTrue);
    expect(adapter.requests.single.path, '/api/attendance/myStatus');
    expect(adapter.requests.single.queryParameters['sessionIdEnc'], 'session');
  });

  testWidgets('shows a clear message when a reference name is missing', (
    tester,
  ) async {
    final repository = _ReferencesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          examsProvider.overrideWithValue((
            rows: const [],
            error: false,
            loading: false,
          )),
          scheduleRepositoryProvider.overrideWithValue(repository),
          scheduleReferenceRepositoryProvider.overrideWithValue(repository),
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ScheduleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final day = find.byKey(
      ValueKey('schedule-day-card-${DateTime(2026, 10, 26).toIso8601String()}'),
    );
    await tester.ensureVisible(day);
    await tester.tap(
      find.descendant(of: day, matching: find.byType(InkWell)).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Название дисциплины не найдено'), findsOneWidget);
  });

  testWidgets('week navigation requests one adjacent server week', (
    tester,
  ) async {
    final repository = _ReferencesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          examsProvider.overrideWithValue((
            rows: const [],
            error: false,
            loading: false,
          )),
          scheduleRepositoryProvider.overrideWithValue(repository),
          scheduleReferenceRepositoryProvider.overrideWithValue(repository),
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ScheduleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = repository.gridCalls;
    expect(find.byKey(const Key('schedule-current-term')), findsNothing);
    expect(find.byKey(const Key('schedule-next-week')), findsOneWidget);
    expect(repository.gridCalls, before);
    await tester.tap(find.byKey(const Key('schedule-next-week')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(repository.gridCalls, before + 1);
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ScheduleScreen)),
    );
    final selectedWeek = container.read(scheduleProvider).value!.week;
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ScheduleScreen)),
    )!;
    // Week controls work while settings stay collapsed.
    expect(find.byKey(const Key('schedule-current-term')), findsNothing);
    await tester.tap(find.byKey(const Key('schedule-settings-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('schedule-current-term')), findsOneWidget);
    expect(find.text(l10n.scheduleAcademicWeek(selectedWeek)), findsWidgets);
    await tester.tap(find.byKey(const Key('schedule-previous-week')));
    await tester.pumpAndSettle();
    expect(repository.gridCalls, before + 2);
    await tester.ensureVisible(
      find.byKey(const Key('schedule-settings-button')),
    );
    await tester.tap(find.byKey(const Key('schedule-settings-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('schedule-current-term')), findsNothing);
    expect(find.byKey(const Key('schedule-settings-button')), findsOneWidget);
    final callsAfterSelection = repository.gridCalls;
    await tester.tap(find.byKey(const Key('schedule-settings-button')));
    await tester.pumpAndSettle();
    expect(repository.gridCalls, callsAfterSelection);
    expect(find.byKey(const Key('schedule-current-term')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lesson card opens the scrollable details bottom sheet', (
    tester,
  ) async {
    final repository = _ReferencesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          examsProvider.overrideWithValue((
            rows: const [],
            error: false,
            loading: false,
          )),
          scheduleRepositoryProvider.overrideWithValue(repository),
          scheduleReferenceRepositoryProvider.overrideWithValue(repository),
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
          syllabusListProvider.overrideWith((_) async => []),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ScheduleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final day = find.byKey(
      ValueKey('schedule-day-card-${DateTime(2026, 10, 26).toIso8601String()}'),
    );
    await tester.ensureVisible(day);
    await tester.tap(
      find.descendant(of: day, matching: find.byType(InkWell)).first,
    );
    await tester.pumpAndSettle();
    final card = find.byKey(const Key('lesson-card-session'));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byIcon(Icons.chevron_right)),
      findsOneWidget,
    );
    expect(find.byKey(const Key('lesson-qr-session')), findsNothing);
    expect(repository.attendanceCalls, 0);
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    final details = find.byType(DraggableScrollableSheet);
    final qr = find.descendant(
      of: details,
      matching: find.byKey(const Key('details-qr-session')),
    );
    expect(qr, findsNothing);
    expect(
      find.descendant(of: details, matching: find.byIcon(Icons.qr_code_2)),
      findsNothing,
    );
    final pin = find.byKey(const Key('attendance-pin-field'));
    await tester.scrollUntilVisible(
      pin,
      220,
      scrollable: find
          .descendant(of: details, matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    expect(pin.hitTestable(), findsOneWidget);
    expect(find.text('Отсутствовал'), findsOneWidget);
    expect(repository.attendanceCalls, 1);
    final container = ProviderScope.containerOf(tester.element(details));
    repository.attendanceMark = 0;
    await container.read(confirmedAttendanceProvider.notifier).refreshRecent();
    await tester.pumpAndSettle();
    expect(find.text('Присутствовал'), findsOneWidget);
    expect(qr, findsNothing);
    expect(pin, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(find.byType(ScheduleScreen), findsOneWidget);
  });

  testWidgets(
    'displays week days and lesson details without another grid request',
    (tester) async {
      tester.binding.platformDispatcher.localeTestValue = const Locale('ru');
      addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);

      final repository = _ReferencesRepository(
        sessions: [
          _classDto(id: 'late', startTime: '13:00', endTime: '13:50'),
          _classDto(id: 'early', startTime: '08:00', endTime: '08:50'),
          _classDto(id: 'cancelled', startTime: '10:00', state: 1),
          _classDto(id: 'moved', date: '2026-10-27', state: 2),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            examsProvider.overrideWithValue((
              rows: const [],
              error: false,
              loading: false,
            )),
            scheduleRepositoryProvider.overrideWithValue(repository),
            scheduleReferenceRepositoryProvider.overrideWithValue(repository),
            attendanceCheckinRepositoryProvider.overrideWithValue(repository),
            syllabusListProvider.overrideWith((_) async => []),
            scheduleNowProvider.overrideWithValue(
              () => DateTime(2026, 10, 28, 14),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ScheduleScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final initialGridCalls = repository.gridCalls;

      final contentFinder = find.byKey(const ValueKey('schedule-content'));

      final l10n = AppLocalizations.of(
        tester.element(find.byType(ScheduleScreen)),
      )!;
      final monday = find.text(l10n.scheduleLessonCount(3));
      await tester.ensureVisible(monday);
      expect(monday, findsOneWidget);
      expect(
        find.byKey(const Key('lesson-card-early')).hitTestable(),
        findsNothing,
      );
      await tester.tap(monday);
      await tester.pumpAndSettle();
      final earlyFinder = find.byKey(const Key('lesson-card-early'));
      final lateFinder = find.byKey(const Key('lesson-card-late'));
      expect(earlyFinder, findsOneWidget);
      expect(
        tester.getTopLeft(earlyFinder).dy,
        lessThan(tester.getTopLeft(lateFinder).dy),
      );

      await tester.ensureVisible(
        find.byKey(const Key('lesson-card-cancelled')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.studentUiLessonCancelled), findsNothing);

      // День в недельном списке свёрнут: сначала открываем вторник, потом занятие.
      final movedFinder = find.byKey(const Key('lesson-card-moved'));
      final tuesdayHeader = find.text(l10n.scheduleLessonCount(1));

      final weekScrollable = find
          .descendant(of: contentFinder, matching: find.byType(Scrollable))
          .first;

      await tester.scrollUntilVisible(
        tuesdayHeader,
        200,
        scrollable: weekScrollable,
      );
      await tester.pumpAndSettle();
      expect(tuesdayHeader, findsOneWidget);
      await tester.tap(tuesdayHeader);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        movedFinder,
        200,
        scrollable: weekScrollable,
      );
      await tester.pumpAndSettle();
      expect(movedFinder, findsOneWidget);
      expect(find.text('Перенесено'), findsNothing);

      await tester.tap(movedFinder);
      await tester.pumpAndSettle();

      expect(find.byType(DraggableScrollableSheet), findsOneWidget);
      expect(find.text('Перенесено'), findsOneWidget);

      // Закрываем подробности.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(DraggableScrollableSheet), findsNothing);

      expect(movedFinder, findsOneWidget);
      expect(repository.gridCalls, initialGridCalls);
    },
  );

  testWidgets('shows a distinct empty-week state', (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ru');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    final repository = _ReferencesRepository(sessions: const []);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          examsProvider.overrideWithValue((
            rows: const [],
            error: false,
            loading: false,
          )),
          scheduleRepositoryProvider.overrideWithValue(repository),
          scheduleReferenceRepositoryProvider.overrideWithValue(repository),
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ScheduleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('schedule-content')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ScheduleScreen)),
    )!;
    expect(find.text(l10n.scheduleNoLessonsWeek), findsOneWidget);
    expect(find.text(l10n.scheduleNoLessonsWeekMessage), findsOneWidget);
  });

  testWidgets('schedule controls fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _ReferencesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          examsProvider.overrideWithValue((
            rows: const [],
            error: false,
            loading: false,
          )),
          scheduleRepositoryProvider.overrideWithValue(repository),
          scheduleReferenceRepositoryProvider.overrideWithValue(repository),
          attendanceCheckinRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 720),
              textScaler: TextScaler.linear(1.8),
            ),
            child: const ScheduleScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('filters matching subgroup and rejects another subgroup', () {
    final mine = TimetableSessionDto.tryFromJson(
      _classDto(
        id: 'mine',
        groups: [
          {
            'groupID_Enc': 'group',
            'subgroupID_Enc': 'sub-1',
            'isAllActive': false,
          },
        ],
      ),
    )!;
    final other = TimetableSessionDto.tryFromJson(
      _classDto(
        id: 'other',
        groups: [
          {
            'groupID_Enc': 'group',
            'subgroupID_Enc': 'sub-2',
            'isAllActive': false,
          },
        ],
      ),
    )!;
    expect(
      filterForStudent([mine, other], _student()).sessions.map((s) => s.idEnc),
      ['mine'],
    );
  });

  test('isAllActive includes the lesson even without student subgroups', () {
    final session = TimetableSessionDto.tryFromJson(_classDto())!;
    expect(filterForStudent([session], _student(subgroups: {})).sessions, [
      session,
    ]);
  });

  test('empty student subgroup list still retains a whole-group lesson', () {
    final session = TimetableSessionDto.tryFromJson(
      _classDto(
        groups: [
          {
            'groupID_Enc': 'group',
            'subgroupID_Enc': null,
            'isAllActive': false,
          },
        ],
      ),
    )!;
    expect(filterForStudent([session], _student(subgroups: {})).sessions, [
      session,
    ]);
  });

  test(
    'combined groups include own group and exclude a foreign-only lesson',
    () {
      final combined = TimetableSessionDto.tryFromJson(
        _classDto(
          id: 'combined',
          groups: [
            {
              'groupID_Enc': 'foreign',
              'subgroupID_Enc': null,
              'isAllActive': true,
            },
            {
              'groupID_Enc': 'group',
              'subgroupID_Enc': null,
              'isAllActive': true,
            },
          ],
        ),
      )!;
      final foreign = TimetableSessionDto.tryFromJson(
        _classDto(
          id: 'foreign',
          groups: [
            {
              'groupID_Enc': 'foreign',
              'subgroupID_Enc': null,
              'isAllActive': true,
            },
          ],
        ),
      )!;
      expect(
        filterForStudent([
          combined,
          foreign,
        ], _student()).sessions.map((s) => s.idEnc),
        ['combined'],
      );
    },
  );

  test('recognizes cancelled and moved state values', () {
    expect(
      TimetableSessionDto.tryFromJson(_classDto(state: 1))!.state,
      TimetableSessionState.cancelled,
    );
    expect(
      TimetableSessionDto.tryFromJson(_classDto(state: 2))!.state,
      TimetableSessionState.moved,
    );
  });

  test('empty schedule stays valid', () {
    final grid = TimetableGridDto.fromJson({
      'weekNo': 9,
      'dates': ['2026-10-26'],
      'sessions': const [],
    });
    expect(grid.sessions, isEmpty);
    expect(grid.invalidDateCount, 0);
  });

  test('groups by full server dates and sorts each day by start time', () {
    final sessions = [
      TimetableSessionDto.tryFromJson(
        _classDto(id: 'late', startTime: '12:00'),
      )!,
      TimetableSessionDto.tryFromJson(
        _classDto(id: 'moved', date: '2026-10-27', state: 2),
      )!,
      TimetableSessionDto.tryFromJson(
        _classDto(id: 'early', startTime: '08:00', state: 1),
      )!,
      TimetableSessionDto.tryFromJson(
        _classDto(id: 'outside', date: '2026-11-02'),
      )!,
    ];
    final groups = groupSessionsByServerDates([
      DateTime(2026, 10, 26),
      DateTime(2026, 10, 27),
    ], sessions);

    expect(groups.map((group) => group.date.day), [26, 27]);
    expect(groups.first.sessions.map((session) => session.idEnc), [
      'early',
      'late',
    ]);
    expect(groups.last.sessions.single.state, TimetableSessionState.moved);
    expect(
      sessionMatchesServerDate(sessions.last, [DateTime(2026, 10, 26)]),
      isFalse,
    );
  });

  test('invalid dates are counted and never converted to year 2000', () {
    final grid = TimetableGridDto.fromJson({
      'weekNo': 9,
      'dates': ['bad-date'],
      'sessions': [_classDto(date: 'bad-date')],
    });
    expect(grid.sessions, isEmpty);
    expect(grid.dates, isEmpty);
    expect(grid.invalidDateCount, 2);
  });

  test('missing group membership is reported as undetermined data', () {
    final session = TimetableSessionDto.tryFromJson(_classDto(groups: []))!;
    final result = filterForStudent([session], _student());
    expect(result.sessions, isEmpty);
    expect(result.undeterminedCount, 1);
  });

  test(
    'loads the signed-in student week when the group grid is blocked',
    () async {
      final adapter = JsonQueueAdapter([
        const JsonReply(403, {
          'details': {'code': 'not_for_app'},
        }),
        const JsonReply(200, {
          'success': true,
          'data': {
            'weekNo': 9,
            'dates': ['2026-10-26'],
            'classes': [
              {
                'sessionID_Enc': 'lesson',
                'date': '2026-10-26',
                'day': 1,
                'slotNo': 2,
                'timeStart': '10:00',
                'timeEnd': '10:50',
                'subject': 'Math',
                'activityType': 0,
                'room': '204',
                'teachers': ['Teacher'],
                'cancelled': false,
              },
            ],
          },
        }),
      ]);
      final grid = await ApiScheduleRepository(_dio(adapter))
          .getGrid(termIdEnc: 'term', groupIdEnc: 'group', week: 9);

      expect(adapter.requests.map((request) => request.path), [
        '/api/timetable/grid/byGroup',
        '/api/timetable/student/week',
      ]);
      expect(adapter.requests.last.queryParameters, {
        'termIdEnc': 'term',
        'week': 9,
      });
      expect(grid.isStudentWeek, isTrue);
      final lesson = grid.sessions.single;
      expect(lesson.idEnc, 'lesson');
      expect(lesson.subjectName, 'Math');
      expect(lesson.roomName, '204');
      expect(lesson.primaryTeacher?.name, 'Teacher');
      expect(lesson.state, TimetableSessionState.scheduled);
    },
  );

  for (final status in [400, 403]) {
    test('surfaces HTTP $status without converting it to empty data', () async {
      final repository = ApiScheduleRepository(
        _dio(
          JsonQueueAdapter([
            JsonReply(status, {'status': status}),
          ]),
        ),
      );
      await expectLater(
        repository.getGrid(termIdEnc: 't', groupIdEnc: 'g', week: 9),
        throwsA(
          isA<ScheduleFailure>().having((e) => e.statusCode, 'status', status),
        ),
      );
    });
  }

  test('Riverpod does not automatically retry a rejected request', () async {
    final repository = _FailingRepository();
    final container = ProviderContainer(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(repository),
        scheduleReferenceRepositoryProvider.overrideWithValue(repository),
        attendanceCheckinRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await expectLater(
      container.read(scheduleProvider.future),
      throwsA(isA<ScheduleFailure>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repository.calls, 1);
  });
}
