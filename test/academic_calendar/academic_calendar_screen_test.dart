import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/student/academic_calendar/application/academic_calendar_repository_provider.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar_failure.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar_repository.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/academic_calendar_screen.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/calendar_formatters.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'calendar_fixture.dart';

import 'package:flutter_application_1/features/student/academic_calendar/presentation/widgets/calendar_period_list.dart';
import 'package:flutter_application_1/features/student/academic_calendar/presentation/widgets/current_period_card.dart';
import 'package:intl/intl.dart';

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
  double height = 900,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width, height);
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

Future<void> _expandCompleted(WidgetTester tester) async {
  final tile = find.byKey(const Key('calendar-completed'));
  if (tile.evaluate().isEmpty) return;
  await tester.ensureVisible(tile);
  await tester.tap(
    find.descendant(of: tile, matching: find.byType(ListTile)).first,
  );
  await tester.pumpAndSettle();
}

Future<void> _expand(WidgetTester tester, String key) async {
  final tile = find.byKey(ValueKey(key));
  final title = find
      .descendant(of: tile, matching: find.byType(ListTile))
      .first;
  await tester.ensureVisible(title);
  await tester.tap(title);
  await tester.pumpAndSettle();
}

AcademicCalendar _relativeCalendar() {
  final today = calendarDay(DateTime.now());
  final next = DateTime.utc(today.year + 1, 1, 2);
  String date(DateTime day) => day.toIso8601String().substring(0, 10);
  return modifiedCalendar((j) {
    final base = Map<String, dynamic>.from(j['calendar']['periods'][0]);
    j['calendar']['periods'] = [
      for (final (id, start, end, type) in [
        (
          'later',
          DateTime.utc(next.year, 2, 1),
          DateTime.utc(next.year, 2, 3),
          10,
        ),
        ('overlap', today, today.add(const Duration(days: 3)), 10),
        (
          'past',
          today.subtract(const Duration(days: 4)),
          today.subtract(const Duration(days: 1)),
          0,
        ),
        ('next', next, next, 0),
        (
          'current',
          today.subtract(const Duration(days: 2)),
          today.add(const Duration(days: 2)),
          0,
        ),
      ])
        {
          ...base,
          'periodID_Enc': id,
          'periodType': type,
          'dateStart': date(start),
          'dateEnd': date(end),
        },
    ];
    j['terms'][0]['weeks'][0]['dateStart'] = date(today);
    j['terms'][0]['weeks'][0]['dateEnd'] = date(today);
    j['terms'][0]['weeks'][0]['weekNo'] = 7;
  });
}

void main() {
  for (final language in ['ru', 'kk', 'en']) {
    testWidgets('$language metadata is in a localized information dialog', (
      tester,
    ) async {
      final repo = _Repository();
      await _show(tester, repo, language: language, width: 320, scale: 2);
      final l10n = await AppLocalizations.delegate.load(Locale(language));
      expect(find.text(repo.data.name), findsNothing);
      expect(find.text(l10n.acVersion('3')), findsNothing);
      await tester.tap(find.byKey(const Key('calendar-info')));
      await tester.pumpAndSettle();
      expect(find.text(repo.data.name), findsOneWidget);
      expect(find.text(l10n.acVersion('3')), findsOneWidget);
      expect(
        find.text(
          l10n.acPublished(
            DateFormat.yMd(language).format(repo.data.publishedAt!),
          ),
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.acWarningMismatch), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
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
      await _expandCompleted(tester);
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
      expect(find.byType(CalendarPeriodList), findsOneWidget);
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
      expect(find.byType(CalendarPeriodList), findsOneWidget);
      repo.calendarError = const AcademicCalendarFailure(
        CalendarFailureKind.unassigned,
      );
      await tester.tap(find.byTooltip('Academic year'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<String>, '2027–2028'),
      );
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
    await tester.tap(find.byTooltip('Academic year'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, '2027–2028'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(repo.data.name), findsNothing);
    repo.waiting!.complete(repo.data);
    await tester.pumpAndSettle();
  });
  testWidgets('locale change updates dynamic names without requests', (
    tester,
  ) async {
    final repo = _Repository();
    await _show(tester, repo, language: 'ru');
    await _expandCompleted(tester);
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
    await _expandCompleted(tester);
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

  testWidgets(
    'timeline is chronological, groups upcoming by month and collapses completed',
    (tester) async {
      final repo = _Repository()..data = _relativeCalendar();
      await _show(tester, repo);
      expect(find.byType(SegmentedButton<int>), findsNothing);
      expect(find.byKey(const Key('calendar-today')), findsNothing);
      expect(find.byType(Table), findsNothing);
      List<String> ids() => tester
          .widgetList<CalendarPeriodCard>(find.byType(CalendarPeriodCard))
          .map((c) => c.period.id)
          .toList();
      expect(ids(), ['current', 'overlap', 'next', 'later']);
      final context = tester.element(find.byType(CalendarPeriodList));
      final next = repo.data.periods.firstWhere((p) => p.id == 'next').start;
      for (final month in [next, DateTime.utc(next.year, 2)]) {
        expect(
          find.text(MaterialLocalizations.of(context).formatMonthYear(month)),
          findsOneWidget,
        );
      }
      await _expandCompleted(tester);
      expect(ids(), ['current', 'overlap', 'next', 'later', 'past']);
      expect(repo.calendarCalls, 1);
      expect(repo.typeCalls, 1);
    },
  );
  testWidgets(
    'all current overlaps show progress, remaining days and server week once',
    (tester) async {
      final repo = _Repository()..data = _relativeCalendar();
      await _show(tester, repo);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      expect(find.text('2 days remaining'), findsOneWidget);
      expect(find.text('3 days remaining'), findsOneWidget);
      expect(find.text('Academic week: 7'), findsNWidgets(2));
      final card = find.byKey(const ValueKey('calendar-current-current'));
      final widget = tester.widget<CalendarPeriodCard>(card);
      final progress = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: card,
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(progress.value, closeTo(3 / 5, .001));
      expect(
        progress.color,
        Color(
          int.parse(repo.options.first.color.substring(1), radix: 16) |
              0xff000000,
        ),
      );
      expect(widget.period.days, 5);
    },
  );
  testWidgets('no current periods leaves no empty summary', (tester) async {
    final repo = _Repository()
      ..data = modifiedCalendar((j) {
        for (final p in j['calendar']['periods']) {
          p['dateStart'] = '2000-01-01';
          p['dateEnd'] = '2000-01-02';
        }
      });
    await _show(tester, repo);
    expect(find.text('Current'), findsNothing);
    expect(find.byType(CalendarPeriodCard), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await _expandCompleted(tester);
    expect(find.byType(CalendarPeriodCard), findsNWidgets(2));
  });
  testWidgets(
    'all server weeks and exceptions remain accessible even without periods',
    (tester) async {
      final repo = _Repository()
        ..data = modifiedCalendar((j) {
          j['calendar']['periods'] = [];
          j['terms'][0]['exceptions'].add({
            'exceptionID_Enc': 'unnamed',
            'date': '2026-12-17',
            'name': null,
          });
        });
      await _show(tester, repo, width: 320, scale: 2);
      await _expand(tester, 'calendar-weeks-exceptions');
      await _expand(tester, 'calendar-term-enc-term-11');
      expect(find.text('Academic week: 1'), findsOneWidget);
      expect(find.text('Academic week: 2'), findsOneWidget);
      expect(find.text('День независимости'), findsOneWidget);
      expect(find.text('Academic calendar exception'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('reset clears both filters and current summary obeys filters', (
    tester,
  ) async {
    final repo = _Repository()..data = _relativeCalendar();
    await _show(tester, repo);
    final type = find.byKey(const Key('calendar-type-filter'));
    await tester.tap(type);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Military training').last);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-current-current')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('calendar-current-overlap')),
      findsOneWidget,
    );
    final term = find.byKey(const Key('calendar-term-filter'));
    await tester.tap(term);
    await tester.pumpAndSettle();
    await tester.tap(find.text('No semester').last);
    await tester.pumpAndSettle();
    expect(find.text('No periods match the selected filters'), findsOneWidget);
    await tester.tap(find.byKey(const Key('calendar-reset-filters')));
    await tester.pumpAndSettle();
    expect(find.text('No periods match the selected filters'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    expect(find.byKey(const Key('calendar-reset-filters')), findsNothing);
    expect(repo.calendarCalls, 1);
    expect(repo.typeCalls, 1);
  });
  for (final language in ['ru', 'kk', 'en']) {
    for (final (width, height) in [(320.0, 640.0), (700.0, 1000.0)]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          '$language $width x $height scale $scale fits and rotates',
          (tester) async {
            final repo = _Repository()..data = _relativeCalendar();
            repo.options = [longType(), ...repo.options.skip(1)];
            await _show(
              tester,
              repo,
              language: language,
              width: width,
              height: height,
              scale: scale,
            );
            for (final size in [Size(width, height), Size(height, width)]) {
              tester.view.physicalSize = size;
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              final year = tester.getRect(
                find.byKey(const Key('calendar-year-toolbar')),
              );
              final info = tester.getRect(
                find.byKey(const Key('calendar-info')),
              );
              expect(info.right, lessThanOrEqualTo(year.right));
              final title = find.byKey(
                const ValueKey('calendar-current-current'),
              );
              final l10n = await AppLocalizations.delegate.load(
                Locale(language),
              );
              final name = find.descendant(
                of: title,
                matching: find.text(longType().name(language)),
              );
              expect(name, findsOneWidget);
              final paragraph = tester.renderObject<RenderParagraph>(name);
              expect(paragraph.didExceedMaxLines, isFalse);
              expect(
                tester.getRect(name).bottom,
                lessThan(tester.getRect(title).bottom),
              );
              expect(
                find.descendant(of: title, matching: find.text(l10n.acDays(5))),
                findsOneWidget,
              );
              expect(tester.takeException(), isNull);
            }
            expect(repo.calendarCalls, 1);
            expect(repo.typeCalls, 1);
          },
        );
      }
    }
  }
  for (final language in ['ru', 'kk', 'en']) {
    testWidgets(
      '$language date ranges are readable and retain calendar years',
      (tester) async {
        await _show(tester, _Repository(), language: language);
        final context = tester.element(find.byType(CalendarPeriodList));
        for (final (start, end) in [
          (DateTime.utc(2026, 12, 16), DateTime.utc(2026, 12, 16)),
          (DateTime.utc(2026, 12, 16), DateTime.utc(2026, 12, 20)),
          (DateTime.utc(2026, 9, 1), DateTime.utc(2026, 12, 20)),
          (DateTime.utc(2026, 12, 31), DateTime.utc(2027, 1, 2)),
        ]) {
          final label = calendarRangeLabel(context, CalendarRange(start, end));
          expect(label, contains(DateFormat.MMM(language).format(start)));
          expect(label, contains(DateFormat.MMM(language).format(end)));
          expect(RegExp('2026').allMatches(label), hasLength(1));
          if (end.year != start.year) expect(label, contains('2027'));
          expect(label.contains(' – '), start != end);
          expect(label, isNot(contains('/')));
        }
        if (language == 'en') {
          expect(
            calendarRangeLabel(
              context,
              CalendarRange(
                DateTime.utc(2026, 9, 1),
                DateTime.utc(2026, 12, 20),
              ),
            ),
            'Sep 1 – Dec 20, 2026',
          );
        }
      },
    );
  }
  testWidgets('tablet uses two columns and enlarged text returns to one', (
    tester,
  ) async {
    final repo = _Repository()..data = _relativeCalendar();
    await _show(tester, repo, width: 1000);
    Rect rect(String id) =>
        tester.getRect(find.byKey(ValueKey('calendar-current-$id')));
    expect(rect('overlap').left, greaterThan(rect('current').right));
    await _show(tester, repo, width: 1000, scale: 2);
    await tester.pumpAndSettle();
    expect(rect('overlap').top, greaterThanOrEqualTo(rect('current').bottom));
    expect(tester.takeException(), isNull);
  });
  testWidgets('safe insets keep content clear with hidden dock', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(
      left: 20,
      right: 20,
      bottom: 34,
    );
    addTearDown(tester.view.resetPadding);
    await _show(tester, _Repository());
    final scroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView).first,
    );
    expect((scroll.padding! as EdgeInsets).bottom, 16 + 34);
    expect(
      tester.getRect(find.byKey(const Key('calendar-year-toolbar'))).left,
      greaterThanOrEqualTo(36),
    );
    expect(tester.takeException(), isNull);
  });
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
