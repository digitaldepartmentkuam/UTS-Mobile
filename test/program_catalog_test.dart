import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/admissions/programs/application/program_providers.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/programs_page.dart';
import 'package:flutter_application_1/features/admissions/programs/presentation/programs_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

Map<String, dynamic> catalog() => {
  'academicYearID_Enc': 'year',
  'items': [
    {
      'educationLevel': 'bachelor',
      'baseCourseCode': '6B000',
      'variants': [
        {
          'programID_Enc': 'Qp++W4G4nYoQeiHrWmlvtw==',
          'courseID_Enc': 'course',
          'courseCode': '6B000',
          'courseName': 'Информационные системы и технологии',
          'courseLanguageTrack': 'Russian',
          'description': 'Описание программы',
          'examType': 'ent',
          'minScorePaid': 50,
          'minScoreGrant': 55,
          'tuitions': [
            {
              'enrollmentTypeName': 'Очная',
              'amount': 500000,
              'currency': 'KZT',
            },
            {
              'enrollmentTypeName': 'Дистанционная',
              'amount': 350000,
              'currency': 'KZT',
            },
          ],
        },
      ],
    },
  ],
  'totalCount': 1,
  'pageNumber': 1,
  'pageSize': 20,
};

Map<String, dynamic> nestedCatalog() {
  final response = catalog();
  response['academicYear'] = '2026-2027';
  final group = (response['items'] as List).single as Map<String, dynamic>;
  final variant = (group['variants'] as List).single as Map<String, dynamic>;
  final admission = <String, dynamic>{};
  for (final key in [
    'programID_Enc',
    'examType',
    'minScorePaid',
    'minScoreGrant',
    'tuitions',
  ]) {
    admission[key] = variant.remove(key);
  }
  admission['profileSubjects'] = ['informatics', 'mathematics'];
  variant['admission'] = admission;
  return response;
}

void main() {
  test('catalog page state is retained only while listened to', () async {
    final page = ProgramsPage.fromJson(nestedCatalog());
    final first = programsProvider(1);
    final second = catalogForYearProvider((page: 1, year: 'year'));
    var firstLoads = 0;
    var secondLoads = 0;
    final container = ProviderContainer(
      overrides: [
        first.overrideWith((ref) async {
          firstLoads++;
          return page;
        }),
        second.overrideWith((ref) async {
          secondLoads++;
          return ProgramsPage.fromJson(catalog());
        }),
      ],
    );
    addTearDown(container.dispose);
    final firstListener = container.listen(first, (_, _) {});
    final secondListener = container.listen(second, (_, _) {});
    expect(await container.read(first.future), same(page));
    expect(await container.read(second.future), isNot(same(page)));
    firstListener.close();
    await container.pump();
    expect(container.exists(first), isFalse);
    expect(container.exists(second), isTrue);
    expect(secondLoads, 1);

    final reopened = container.listen(first, (_, _) {});
    expect(await container.read(first.future), same(page));
    expect(firstLoads, 2);
    reopened.close();
    secondListener.close();
  });

  test('live catalog format decodes nested admission and subject arrays', () {
    final program = ProgramsPage.fromJson(nestedCatalog()).items.single;
    expect(program.id, 'Qp++W4G4nYoQeiHrWmlvtw==');
    expect(program.admissionId, 'Qp++W4G4nYoQeiHrWmlvtw==');
    expect(program.academicYear, '2026-2027');
    expect(program.profileSubjects, 'informatics, mathematics');
    expect(program.tuitions.first.amount, 500000);
    expect(program.minScorePaid, 50);
  });

  test('catalog without admission uses the course id', () {
    final page = ProgramsPage.fromJson({
      'academicYearID_Enc': '4asgS4/F5jtDfVYP+e2g0g==',
      'academicYear': '2026-2027',
      'items': [
        {
          'baseCourseCode': '6B000',
          'educationLevel': 'bachelor',
          'variants': [
            {
              'courseID_Enc': 'hy4tQLWU3mKjdyA8EYVQmg==',
              'courseCode': '6B000',
              'courseName': 'Test',
              'courseLanguageTrack': 'Russian',
              'description': '',
              'admission': null,
            },
          ],
        },
      ],
      'totalCount': 1,
      'pageNumber': 1,
      'pageSize': 20,
    });
    final program = page.items.single;
    expect(program.id, 'hy4tQLWU3mKjdyA8EYVQmg==');
    expect(program.admissionId, isNull);
    expect(program.courseId, 'hy4tQLWU3mKjdyA8EYVQmg==');
    expect(program.name, 'Test');
    expect(program.academicYearId, '4asgS4/F5jtDfVYP+e2g0g==');
    expect(program.academicYear, '2026-2027');
    expect(program.languageTrack, 'Russian');
    expect(program.tuitions, isEmpty);
  });

  test(
    'catalog preserves variant identity, inherited year and all tariffs',
    () {
      final page = ProgramsPage.fromJson(catalog());
      final program = page.items.single;
      expect(program.id, 'Qp++W4G4nYoQeiHrWmlvtw==');
      expect(program.admissionId, isNull);
      expect(program.academicYearId, 'year');
      expect(program.educationLevel, 'bachelor');
      expect(program.tuitions.map((t) => t.amount), [500000, 350000]);
      expect(program.tuitions.first.enrollmentTypeName, 'Очная');
      expect(program.minScoreGrant, 55);
      expect(page.hasMore, isFalse);
    },
  );

  testWidgets('search and details preserve catalog prices on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final page = ProgramsPage.fromJson(nestedCatalog());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          programsProvider(1).overrideWith((ref) async => page),
          catalogVariantProvider((
            course: page.items.single.courseId,
            year: page.items.single.academicYearId,
          )).overrideWith((ref) async => page.items.single),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProgramsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Prices and study form are shown in details, keeping list cards compact.
    expect(find.textContaining('500'), findsNothing);
    expect(find.text('Очная'), findsNothing);
    expect(tester.takeException(), isNull);

    final toggle = find.byKey(const Key('program-filters-toggle'));
    expect(find.byKey(const ValueKey('exam-null')), findsNothing);
    expect(
      tester.getCenter(toggle).dx,
      greaterThan(
        tester.getRect(find.byKey(const Key('program-search'))).right,
      ),
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('exam-null')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Единое национальное тестирование (ЕНТ)').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('exam-ent')), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('exam-ent')), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byKey(const Key('program-search')), 'missing');
    await tester.pumpAndSettle();
    expect(find.text('Программы не найдены'), findsOneWidget);
    await tester.tap(find.byTooltip('Очистить поиск'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(page.items.single.name));
    await tester.tap(find.text(page.items.single.name));
    await tester.pumpAndSettle();
    expect(find.textContaining('500'), findsOneWidget);
    expect(find.textContaining('350'), findsOneWidget);
    expect(find.text('Стоимость обучения'), findsOneWidget);
    await tester.ensureVisible(find.text('Условия поступления'));
    expect(find.text('Единое национальное тестирование (ЕНТ)'), findsOneWidget);
    expect(find.text('Информатика · Математика'), findsOneWidget);
    expect(find.text('ent'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('internal exam code is shown as an entrance exam', (
    tester,
  ) async {
    final response = nestedCatalog();
    final group = (response['items'] as List).single as Map<String, dynamic>;
    final variant = (group['variants'] as List).single as Map<String, dynamic>;
    (variant['admission'] as Map<String, dynamic>)['examType'] = 'Internal';
    final page = ProgramsPage.fromJson(response);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [programsProvider(1).overrideWith((ref) async => page)],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProgramsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final toggle = find.byKey(const Key('program-filters-toggle'));
    expect(find.byKey(const ValueKey('exam-null')), findsNothing);
    expect(
      tester.getCenter(toggle).dx,
      greaterThan(
        tester.getRect(find.byKey(const Key('program-search'))).right,
      ),
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('exam-null')));
    await tester.pumpAndSettle();
    expect(find.text('Вступительный экзамен'), findsWidgets);
    expect(find.text('internal'), findsNothing);
    expect(find.text('Internal'), findsNothing);
  });
}
