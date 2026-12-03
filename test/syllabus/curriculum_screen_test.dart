import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/curriculum_screen.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';

import 'syllabus_fixture.dart';

StudentSyllabusList _plan() => const StudentSyllabusList(
  yearOfStudy: 2,
  semesters: [3, 4],
  currentSemester: 3,
  academicYear: '2026-2027',
  programmeCode: '6В01507-1',
  enrollmentTypeIdEnc: 'form-1',
  items: [
    CurriculumDiscipline(
      semester: 3,
      subjectIdEnc: 'math',
      subjectName: 'Математика',
      credits: 5,
      hours: 150,
      lectures: 30,
      seminars: 15,
      labs: null,
      srsp: 15,
      srs: 90,
      syllabi: [
        CurriculumSyllabusRef(
          syllabusIdEnc: 'syl-1',
          languageTrack: 1,
          authorNames: ['Иванов'],
        ),
      ],
    ),
    CurriculumDiscipline(
      semester: 4,
      subjectIdEnc: 'phys',
      subjectName: 'Физика',
      credits: 4,
      hours: 120,
      lectures: 20,
      seminars: null,
      labs: null,
      srsp: null,
      srs: null,
      syllabi: [],
    ),
  ],
);

void main() {
  testWidgets('groups disciplines by semester and opens the syllabus', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          curriculumProvider.overrideWith((ref) async => _plan()),
          syllabusDetailsProvider.overrideWith(
            (ref, id) async => syntheticDetails(),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: CurriculumScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 семестр'), findsOneWidget);
    expect(find.text('Математика'), findsOneWidget);
    expect(find.text('Физика'), findsNothing);
    expect(find.text('5 кредитов · 150 ч.'), findsOneWidget);
    expect(find.text('Лекции 30'), findsOneWidget);
    expect(find.text('Практика 15'), findsOneWidget);
    expect(find.textContaining('Лаб.'), findsNothing);
    expect(find.text('Текущий семестр'), findsNothing);

    await tester.tap(find.byKey(const Key('curriculum-next-semester')));
    await tester.pumpAndSettle();
    expect(find.text('4 семестр'), findsOneWidget);
    expect(find.text('Математика'), findsNothing);
    expect(find.text('Физика'), findsOneWidget);
    expect(find.text('Лекции 20'), findsOneWidget);
    expect(find.text('Текущий семестр'), findsOneWidget);

    await tester.tap(find.byKey(const Key('curriculum-phys-4')));
    await tester.pumpAndSettle();
    expect(
      find.text('Силлабус для этой дисциплины ещё не утверждён'),
      findsOneWidget,
    );
    expect(find.byType(SyllabusDetailsScreen), findsNothing);

    await tester.tap(find.byKey(const Key('curriculum-current-semester')));
    await tester.pumpAndSettle();
    expect(find.text('Математика'), findsOneWidget);
    await tester.tap(find.byKey(const Key('curriculum-math-3')));
    await tester.pumpAndSettle();
    expect(find.byType(SyllabusDetailsScreen), findsOneWidget);
  });
}
