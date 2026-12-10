import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/home/presentation/student_dashboard_screen.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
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
}) => TimetableSessionDto.tryFromJson({
  'sessionID_Enc': id,
  'date': date,
  'subjectName': _longSubject,
  'timeStart': '9:05',
  'timeEnd': '11:00',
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
  _CurrentSchedule(this.sessions);

  final List<TimetableSession> sessions;

  @override
  Future<ScheduleState> build() async {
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
      week: 15,
      sessions: sessions,
      dates: [],
      invalidDateCount: 0,
      undeterminedCount: 0,
    );
  }
}

class _References extends ScheduleReferencesController {
  @override
  Future<ScheduleReferences> build() async =>
      const ScheduleReferences(rooms: {'science': 'Science / Library'});
}

Future<void> _pump(
  WidgetTester tester, {
  required Locale locale,
  required List<TimetableSession> sessions,
  Brightness brightness = Brightness.light,
  double scale = 1,
  ValueChanged<ScheduleSection>? onSchedule,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentScheduleProvider.overrideWith(() => _CurrentSchedule(sessions)),
        scheduleReferencesProvider.overrideWith(_References.new),
        scheduleNowProvider.overrideWithValue(() => _friday),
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
        await tester.tap(find.text(l10n.studentAllLessons));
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
        expect(tester.widget<Text>(subject).maxLines, 3);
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
