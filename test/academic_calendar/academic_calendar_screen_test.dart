import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/student/academic_calendar/application/academic_calendar_repository_provider.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar_failure.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar_repository.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/academic_calendar_screen.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/widgets/calendar_month_view.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'calendar_fixture.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/widgets/calendar_period_list.dart';

class _Repository implements AcademicCalendarRepository {
  int calendarCalls = 0, typeCalls = 0;
  List<CalendarYear> available = [
    const CalendarYear('enc-year-2026', '2026–2027'),
  ];
  Object? calendarError, typeError;
  AcademicCalendar data = sampleCalendar();
  List<AcademicPeriodType> options = sampleTypes();
  Completer<AcademicCalendar>? waiting;
  @override
  Future<List<CalendarYear>> years() async => available;
  @override
  Future<List<AcademicPeriodType>> types() async {
    typeCalls++;
    if (typeError != null) throw typeError!;
    return options;
  }

  @override
  Future<AcademicCalendar> calendar(String year) async {
    calendarCalls++;
    if (calendarError != null) throw calendarError!;
    return waiting?.future ?? data;
  }
}

Future<void> _show(
  WidgetTester tester,
  _Repository repository, {
  String language = 'en',
  double width = 390,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        academicCalendarRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const AcademicCalendarScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _tapMode(WidgetTester tester, int mode) async {
  final finder = find.byKey(ValueKey('calendar-mode-$mode'));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _selectMonth(WidgetTester tester, DateTime target) async {
  final month = find.byType(CalendarMonthView);
  final current = tester.widget<CalendarMonthView>(month).month;
  final delta = (target.year - current.year) * 12 + target.month - current.month;
  final arrow = find.descendant(
    of: month,
    matching: find.byIcon(delta < 0 ? Icons.chevron_left : Icons.chevron_right),
  );
  for (var step = 0; step < delta.abs(); step++) {
    await tester.ensureVisible(arrow);
    await tester.tap(arrow);
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final language in ['ru', 'kk', 'en']) {
    for (final (width, scale) in [(320.0, 2.0), (1000.0, 1.3)]) {
      testWidgets(
        '$language width $width scale $scale all modes have no overflow',
        (tester) async {
          final repo = _Repository();
          repo.options = [longType(), ...repo.options.skip(1)];
          await _show(
            tester,
            repo,
            language: language,
            width: width,
            scale: scale,
          );
          expect(tester.takeException(), isNull);
          await _tapMode(tester, 1);
          expect(tester.takeException(), isNull);
          await _tapMode(tester, 2);
          expect(tester.takeException(), isNull);
          await _tapMode(tester, 0);
          expect(repo.calendarCalls, 1);
          expect(repo.typeCalls, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('month taps show server week, all overlaps and exceptions', (
    tester,
  ) async {
    final repo = _Repository();
    repo.data = modifiedCalendar((j) {
      j['calendar']['periods'][1]['dateStart'] = '2026-12-16';
    });
    await _show(tester, repo);
    final month = find.byType(CalendarMonthView);
    await tester.ensureVisible(month);
    // Navigate to the contract month independent of the machine date.
    await _selectMonth(tester, DateTime.utc(2026, 12));
    final day = find.descendant(
      of: find.byType(CalendarMonthView),
      matching: find.text('16'),
    );
    await tester.ensureVisible(day);
    await tester.tap(day);
    await tester.pumpAndSettle();
    expect(find.text('День независимости'), findsOneWidget);
    expect(find.text('Exceptions'), findsOneWidget);
    expect(find.text('Military training'), findsWidgets);
    await _selectMonth(tester, DateTime.utc(2026, 9));
    expect(find.text('Semester 1 · Academic week: 1'), findsOneWidget);
  });
  testWidgets(
    'unknown and inactive types retain labels with neutral fallback',
    (tester) async {
      final repo = _Repository();
      repo.options = [repo.options.last];
      repo.data = modifiedCalendar((j) {
        j['calendar']['periods'].add({
          ...j['calendar']['periods'][1] as Map<String, dynamic>,
          'periodID_Enc': 'inactive-period',
          'periodType': 11,
        });
      });
      await _show(tester, repo);
      await _tapMode(tester, 2);
      expect(find.text('Unknown type (0)'), findsWidgets);
      expect(find.text('Unknown type (10)'), findsWidgets);
      expect(find.text('Legacy type · Inactive'), findsWidgets);
    },
  );
  testWidgets('empty years do not request calendar or types', (tester) async {
    final repo = _Repository()..available = [];
    await _show(tester, repo);
    expect(find.text('No academic years available'), findsOneWidget);
    expect(repo.calendarCalls, 0);
    expect(repo.typeCalls, 0);
  });
  testWidgets(
    'dictionary failure has Retry and recovers without fabricated types',
    (tester) async {
      final repo = _Repository()
        ..typeError = const AcademicCalendarFailure(
          CalendarFailureKind.offline,
        );
      await _show(tester, repo);
      expect(find.text('Could not load period types'), findsOneWidget);
      expect(find.text('Study period'), findsNothing);
      repo.typeError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(repo.typeCalls, 2);
      expect(find.byKey(const ValueKey('calendar-mode-0')), findsOneWidget);
    },
  );
  testWidgets(
    'new year failure never leaves previous calendar under new heading',
    (tester) async {
      final repo = _Repository()
        ..available = [
          const CalendarYear('enc-year-2026', '2026–2027'),
          const CalendarYear('other', '2027–2028'),
        ];
      await _show(tester, repo);
      expect(find.text(repo.data.name), findsOneWidget);
      repo.calendarError = const AcademicCalendarFailure(
        CalendarFailureKind.unassigned,
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2027–2028').last);
      await tester.pumpAndSettle();
      expect(find.text(repo.data.name), findsNothing);
      expect(
        find.text('No published calendar is assigned for this academic year'),
        findsOneWidget,
      );
    },
  );
  testWidgets('loading new year removes previous data before response', (
    tester,
  ) async {
    final repo = _Repository()
      ..available = [
        const CalendarYear('enc-year-2026', '2026–2027'),
        const CalendarYear('other', '2027–2028'),
      ];
    await _show(tester, repo);
    repo.waiting = Completer<AcademicCalendar>();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2027–2028').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(repo.data.name), findsNothing);
    repo.waiting!.complete(repo.data);
    await tester.pumpAndSettle();
  });
  testWidgets('month switching, year drill-down and Today do not fetch', (
    tester,
  ) async {
    final repo = _Repository();
    await _show(tester, repo);
    final next = find.byTooltip('Next month');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    await _tapMode(tester, 1);
    final month = find.byType(CalendarMonthView).first;
    await tester.ensureVisible(month);
    await tester.tap(month);
    await tester.pumpAndSettle();
    expect(find.byType(CalendarMonthView), findsOneWidget);
    final today = find.byKey(const Key('calendar-today'));
    await tester.ensureVisible(today);
    await tester.tap(today);
    await tester.pumpAndSettle();
    expect(
      tester.widget<CalendarMonthView>(find.byType(CalendarMonthView)).selected,
      calendarDay(DateTime.now()),
    );
    expect(repo.calendarCalls, 1);
    expect(repo.typeCalls, 1);
  });
  testWidgets('locale change updates dynamic names without requests', (
    tester,
  ) async {
    final repo = _Repository();
    await _show(tester, repo, language: 'ru');
    await _tapMode(tester, 2);
    expect(find.text('Военная подготовка'), findsWidgets);
    await _show(tester, repo, language: 'kk');
    await tester.pumpAndSettle();
    expect(find.text('Әскери дайындық'), findsWidgets);
    await _show(tester, repo);
    await tester.pumpAndSettle();
    expect(find.text('Military training'), findsWidgets);
    expect(repo.calendarCalls, 1);
    expect(repo.typeCalls, 1);
  });
  testWidgets('type and semester filters include periods without semester', (
    tester,
  ) async {
    final repo = _Repository();
    await _show(tester, repo, width: 320, scale: 2);
    await _tapMode(tester, 2);
    final type = find.byKey(const Key('calendar-type-filter'));
    await tester.ensureVisible(type);
    await tester.tap(type);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Military training').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final term = find.byKey(const Key('calendar-term-filter'));
    await tester.ensureVisible(term);
    await tester.tap(term);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semester 1').last);
    await tester.pumpAndSettle();
    expect(find.text('No periods match the selected filters'), findsOneWidget);
    await tester.ensureVisible(term);
    await tester.tap(term);
    await tester.pumpAndSettle();
    await tester.tap(find.text('No semester').last);
    await tester.pumpAndSettle();
    expect(find.text('No periods match the selected filters'), findsNothing);
    expect(repo.calendarCalls, 1);
    expect(repo.typeCalls, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('current overlapping periods all have progress and server week', (
    tester,
  ) async {
    final repo = _Repository();
    final today = calendarDay(DateTime.now());
    String date(DateTime value) => value.toIso8601String().substring(0, 10);
    repo.data = modifiedCalendar((j) {
      for (final p in j['calendar']['periods']) {
        p['dateStart'] = date(today.subtract(const Duration(days: 2)));
        p['dateEnd'] = date(today.add(const Duration(days: 2)));
      }
      j['terms'][0]['weeks'][0]['dateStart'] = date(today);
      j['terms'][0]['weeks'][0]['dateEnd'] = date(today);
      j['terms'][0]['weeks'][0]['weekNo'] = 7;
    });
    await _show(tester, repo);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    expect(find.text('2 days remaining'), findsNWidgets(2));
    expect(find.text('Academic week: 7'), findsNWidgets(2));
    final title = find.text('Study period').first;
    await tester.ensureVisible(title);
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });
  testWidgets('published empty calendar and refresh are supported', (
    tester,
  ) async {
    final repo = _Repository()
      ..data = modifiedCalendar((j) {
        j['calendar']['periods'] = [];
        j['terms'] = [];
        j['warnings'] = [];
      });
    await _show(tester, repo);
    expect(
      find.text('The published calendar has no periods yet'),
      findsOneWidget,
    );
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(repo.calendarCalls, 2);
    expect(repo.typeCalls, 2);
    expect(
      find.text('The published calendar has no periods yet'),
      findsOneWidget,
    );
  });
  for (final (width, scale, horizontal) in [
    (1000.0, 1.0, true),
    (390.0, 1.0, false),
    (1000.0, 2.0, false),
  ]) {
    testWidgets('month panels adapt at $width and text scale $scale', (
      tester,
    ) async {
      await _show(tester, _Repository(), width: width, scale: scale);
      final month = tester.getRect(
        find.byKey(const Key('calendar-month-panel')),
      );
      final date = tester.getRect(find.byKey(const Key('calendar-date-panel')));
      if (horizontal) {
        expect(date.left, greaterThan(month.right));
        expect(date.top, closeTo(month.top, 1));
      } else {
        expect(date.top, greaterThan(month.bottom));
        expect(date.left, closeTo(month.left, 1));
      }
      expect(find.byType(SegmentedButton<int>), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final language in ['ru', 'kk', 'en']) {
    testWidgets('$language weekday abbreviations are all distinct', (
      tester,
    ) async {
      await _show(tester, _Repository(), language: language);
      final table = tester.widget<Table>(
        find.descendant(
          of: find.byType(CalendarMonthView),
          matching: find.byType(Table),
        ),
      );
      final labels = [
        for (final cell in table.children.first.children)
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byWidget(cell),
                  matching: find.byType(Text),
                ),
              )
              .data!,
      ];
      expect(labels.length, DateTime.daysPerWeek);
      expect(labels.toSet().length, DateTime.daysPerWeek);
      expect(labels.every((text) => text.length > 1), isTrue);
    });
  }
  test('localized durations use numeric plural rules', () async {
    final ru = await AppLocalizations.delegate.load(const Locale('ru'));
    expect([1, 2, 5, 11, 21, 22, 25].map(ru.acDays), [
      '1 день',
      '2 дня',
      '5 дней',
      '11 дней',
      '21 день',
      '22 дня',
      '25 дней',
    ]);
    expect(ru.acRemaining(1), 'До окончания — 1 день');
    expect(ru.acRemaining(2), 'До окончания — 2 дня');
    expect(ru.acRemaining(5), 'До окончания — 5 дней');
    final kk = await AppLocalizations.delegate.load(const Locale('kk'));
    expect(kk.acDays(1), '1 күн');
    expect(kk.acDays(5), '5 күн');
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    expect(en.acDays(1), '1 day');
    expect(en.acDays(2), '2 days');
  });
  testWidgets('year month cards have equal height within each row', (
    tester,
  ) async {
    await _show(tester, _Repository(), width: 1000);
    await _tapMode(tester, 1);
    final cards = find.byWidgetPredicate(
      (w) =>
          w is StudentGlassCard &&
          (w.key?.toString().contains('calendar-year-card-') ?? false),
    );
    expect(cards, findsNWidgets(12));
    final rects = [
      for (var index = 0; index < 12; index++) tester.getRect(cards.at(index)),
    ];
    for (final row in rects) {
      final siblings = rects.where((rect) => (rect.top - row.top).abs() < 1);
      for (final sibling in siblings) {
        expect(sibling.height, closeTo(row.height, .1));
      }
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('Today and selected date use different visible treatments', (
    tester,
  ) async {
    await _show(tester, _Repository());
    final todayAction = find.byKey(const Key('calendar-today'));
    await tester.ensureVisible(todayAction);
    await tester.tap(todayAction);
    await tester.pumpAndSettle();
    final today = calendarDay(DateTime.now());
    final other = DateTime.utc(today.year, today.month, today.day == 1 ? 2 : 1);
    final day = find.descendant(
      of: find.byType(CalendarMonthView),
      matching: find.text(other.day.toString()),
    );
    await tester.ensureVisible(day);
    await tester.tap(day);
    await tester.pumpAndSettle();
    final todayCell = tester.widget<Container>(
      find.byKey(ValueKey('calendar-day-${today.toIso8601String()}')),
    );
    final selectedCell = tester.widget<Container>(
      find.byKey(ValueKey('calendar-day-${other.toIso8601String()}')),
    );
    expect((todayCell.decoration as BoxDecoration).color, isNull);
    expect(
      ((todayCell.decoration as BoxDecoration).border as Border).top.color,
      AppColors.primary,
    );
    expect((selectedCell.decoration as BoxDecoration).color, AppColors.primary);
  });
  testWidgets(
    'list statuses are shown in group headings without repeating in cards',
    (tester) async {
      await _show(tester, _Repository());
      await _tapMode(tester, 2);
      final texts = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(CalendarPeriodList),
          matching: find.byType(Text),
        ),
      );
      expect(
        texts.where(
          (text) =>
              RegExp(r'^(Current|Completed|Upcoming) ·')
                  .hasMatch(text.data ?? ''),
        ),
        isEmpty,
      );
      expect(find.byKey(const Key('calendar-type-legend')), findsOneWidget);
    },
  );
  testWidgets(
    'safe insets and scroll clearance keep content above floating dock',
    (tester) async {
      tester.view.padding = const FakeViewPadding(
        left: 20,
        right: 20,
        bottom: 34,
      );
      addTearDown(tester.view.resetPadding);
      await _show(tester, _Repository());
      expect(
        find.ancestor(
          of: find.byType(RefreshIndicator),
          matching: find.byType(SafeArea),
        ),
        findsOneWidget,
      );
      final scroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView).first,
      );
      final padding = scroll.padding! as EdgeInsets;
      expect(padding.bottom, greaterThanOrEqualTo(76 + 10 + 16 + 34));
      expect(
        tester.getRect(find.byKey(const Key('calendar-month-panel'))).left,
        greaterThanOrEqualTo(20 + 16),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

AcademicPeriodType longType() => const AcademicPeriodType(
  id: 'type',
  value: 0,
  code: 'STUDY',
  nameRu: 'Очень длинное название академического учебного периода для проверки доступности',
  nameKk: 'Академиялық оқу кезеңінің қолжетімділігін тексеруге арналған өте ұзын қазақша атауы',
  nameEn: 'A very long academic study period name to verify accessible responsive layouts',
  color: '#1677FF',
  isActive: true,
  isSystem: true,
);
