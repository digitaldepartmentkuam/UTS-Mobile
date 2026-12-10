import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/admissions/calendar/application/public_calendar_providers.dart';
import 'package:flutter_application_1/features/admissions/calendar/domain/admission_event.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/admissions/calendar/data/mock_admission_calendar_repository.dart';
import 'package:flutter_application_1/features/admissions/calendar/presentation/admission_calendar_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

Widget _calendarApp({Locale locale = const Locale('ru')}) => ProviderScope(
  overrides: [
    admissionYearsProvider.overrideWith((ref) async => []),
    publicCalendarProvider(null).overrideWith((ref) async {
      final now = DateTime.now();
      return [
        AdmissionEvent(
          id: 'event',
          title: 'Приём документов',
          description: 'Описание события',
          startDate: DateTime(now.year, now.month, 8),
          endDate: DateTime(now.year, now.month, 18),
          type: AdmissionEventType.other,
        ),
      ];
    }),
  ],
  child: MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    home: const AdmissionCalendarScreen(),
  ),
);

void main() {
  test('mock repository returns localized, multi-day events', () async {
    final repository = MockAdmissionCalendarRepository(
      now: DateTime(2026, 6, 1),
    );
    final events = await repository.getEvents(languageCode: 'en');

    expect(events, hasLength(4));
    expect(events.first.title, contains('Demo'));
    expect(events.first.occursOn(DateTime(2026, 6, 8)), isTrue);
    expect(events.first.occursOn(DateTime(2026, 6, 18)), isTrue);
    expect(events.first.occursOn(DateTime(2026, 6, 19)), isFalse);
  });

  testWidgets('calendar renders and switches months', (tester) async {
    await tester.pumpWidget(_calendarApp());
    await tester.pumpAndSettle();

    expect(find.text('Календарь поступления'), findsOneWidget);
    expect(find.byTooltip('Следующий месяц'), findsOneWidget);

    final before = find.byKey(
      ValueKey(
        'calendar-day-${DateTime.now().year.toString().padLeft(4, '0')}-'
        '${DateTime.now().month.toString().padLeft(2, '0')}-01',
      ),
    );
    expect(before, findsOneWidget);
    await tester.tap(find.byTooltip('Следующий месяц'));
    await tester.pumpAndSettle();
    expect(before, findsNothing);
  });

  testWidgets('selecting a multi-day event date shows the event', (
    tester,
  ) async {
    await tester.pumpWidget(_calendarApp());
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final key = ValueKey(
      'calendar-day-${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-08',
    );

    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
    expect(find.text('Приём документов'), findsWidgets);
  });

  testWidgets('empty day displays an empty state', (tester) async {
    await tester.pumpWidget(_calendarApp());
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final key = ValueKey(
      'calendar-day-${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-02',
    );

    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
    expect(find.text('На выбранный день событий нет'), findsOneWidget);
  });

  testWidgets('calendar interface follows the selected language', (
    tester,
  ) async {
    await tester.pumpWidget(_calendarApp(locale: const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Admission calendar'), findsOneWidget);

    await tester.pumpWidget(_calendarApp(locale: const Locale('kk')));
    await tester.pumpAndSettle();
    expect(find.text('Қабылдау күнтізбесі'), findsOneWidget);
  });
}
