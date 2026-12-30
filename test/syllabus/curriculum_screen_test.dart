import 'package:flutter_application_1/app/app_header_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/data/person_card_dto.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/curriculum_screen.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';

import 'syllabus_fixture.dart';
import '../support/notifications_fakes.dart';

class _StudentAuth extends AuthController {
  @override
  AuthState build() =>
      const AuthState.authenticated(AuthUser(userType: 'STUDENT'));
}

class _StudentCard extends PersonCardController {
  _StudentCard({required this.programmeCode, required this.language});

  final String programmeCode;
  final String? language;

  @override
  Future<PersonCard> build() async => PersonCardDto.fromJson({
    'study': {'officialCode': programmeCode, 'language': language},
  });
}

StudentSyllabusList _plan() => const StudentSyllabusList(
  yearOfStudy: 2,
  semesters: [3, 4],
  currentSemester: 3,
  academicYear: '2026-2027',
  programmeCode: '6В01507-1',
  programmeName: 'Информатика (Kazakh)',
  enrollmentTypeName: 'Очная',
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
      semester: 3,
      subjectIdEnc: 'cs',
      subjectName: 'Алгоритмы и структуры данных',
      credits: 2.5,
      hours: 75,
      lectures: null,
      seminars: null,
      labs: 30,
      srsp: null,
      srs: null,
      syllabi: [],
    ),
    CurriculumDiscipline(
      semester: 4,
      subjectIdEnc: 'phys',
      subjectName: 'Физика',
      credits: null,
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

Future<void> _pumpPlan(
  WidgetTester tester, {
  Size size = const Size(360, 800),
  Locale locale = const Locale('ru'),
  Brightness brightness = Brightness.light,
  double textScale = 1,
  bool disableAnimations = false,
  String profileProgrammeCode = '6В01507-1',
  String? languageOfInstruction = 'Kazakh',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith(_StudentAuth.new),
        notificationsRepositoryProvider.overrideWithValue(
          FakeNotificationsRepository()..unreadOverride = 7,
        ),
        personCardProvider.overrideWith(
          () => _StudentCard(
            programmeCode: profileProgrammeCode,
            language: languageOfInstruction,
          ),
        ),
        curriculumProvider.overrideWith((ref) async => _plan()),
        syllabusDetailsProvider.overrideWith(
          (ref, id) async => syntheticDetails(),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: AppHeaderActions(child: child!),
        ),
        home: CurriculumScreen(onBack: () {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('groups disciplines by semester and opens the syllabus', (
    tester,
  ) async {
    await _pumpPlan(tester);

    final programme = find.text('Информатика');
    final semester = find.byKey(const Key('curriculum-semester'));
    final math = find.byKey(const Key('curriculum-math-3'));
    final algorithms = find.byKey(const Key('curriculum-cs-3'));
    final physics = find.byKey(const Key('curriculum-phys-4'));
    final openSyllabus = find.text('Открыть силлабус');

    expect(find.text('Информатика'), findsOneWidget);
    expect(find.text('6В01507-1 · 2 курс'), findsOneWidget);
    expect(find.textContaining('2026-2027'), findsNothing);
    expect(find.textContaining('Очная'), findsNothing);
    expect(find.textContaining('Язык обучения'), findsNothing);
    await _tap(tester, programme);
    expect(find.text('Учебный год · 2026-2027'), findsOneWidget);
    expect(find.text('Форма обучения · Очная'), findsOneWidget);
    expect(find.text('Язык обучения · Казахский'), findsOneWidget);
    await _tap(tester, programme);

    expect(find.text('3 семестр'), findsOneWidget);
    expect(find.text('2 дисциплины · 7,5 кредита'), findsOneWidget);
    expect(find.text('Математика'), findsOneWidget);
    expect(find.text('Физика'), findsNothing);
    expect(find.text('5 кредитов · 150 ч.'), findsOneWidget);
    expect(find.text('Лекции'), findsNothing);
    expect(openSyllabus, findsNothing);

    await _tap(tester, math);
    final lectures = find.text('Лекции');
    expect(lectures, findsOneWidget);
    expect(
      tester.getBottomLeft(find.text('30')).dy,
      lessThanOrEqualTo(tester.getTopLeft(lectures).dy),
    );
    expect(find.text('Практика'), findsOneWidget);
    expect(find.text('СРОП'), findsOneWidget);
    expect(find.text('СРО'), findsOneWidget);
    final syllabusArrow = find.byIcon(Icons.chevron_right_rounded);
    expect(tester.getSize(syllabusArrow), const Size.square(20));
    expect(
      tester.getCenter(syllabusArrow).dx,
      greaterThan(tester.getCenter(openSyllabus).dx),
    );
    expect(
      tester.getTopLeft(find.byType(Divider)).dy,
      lessThan(tester.getTopLeft(openSyllabus).dy),
    );
    expect(find.textContaining('Лаб.'), findsNothing);
    await _tap(tester, algorithms);
    expect(find.text('Лаб.'), findsOneWidget);
    expect(lectures, findsOneWidget);
    expect(find.text('Текущий семестр'), findsNothing);

    await _tap(tester, find.byKey(const Key('curriculum-next-semester')));
    expect(find.text('4 семестр'), findsOneWidget);
    expect(
      find.descendant(of: semester, matching: find.text('1 дисциплина')),
      findsOneWidget,
    );
    expect(find.text('Математика'), findsNothing);
    expect(find.text('Физика'), findsOneWidget);
    expect(lectures, findsNothing);
    expect(find.text('Текущий семестр'), findsOneWidget);

    await _tap(tester, physics);
    expect(lectures, findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    await _tap(tester, openSyllabus);
    expect(
      find.text('Силлабус для этой дисциплины ещё не утверждён'),
      findsOneWidget,
    );
    expect(find.byType(SyllabusDetailsScreen), findsNothing);

    await _tap(tester, find.byKey(const Key('curriculum-current-semester')));
    expect(find.text('Математика'), findsOneWidget);
    await _tap(tester, math);
    await _tap(tester, syllabusArrow);
    expect(find.byType(SyllabusDetailsScreen), findsOneWidget);
  });

  testWidgets('distributes the available workloads across the card', (
    tester,
  ) async {
    await _pumpPlan(tester, size: const Size(568, 320));
    final math = find.byKey(const Key('curriculum-math-3'));
    await _tap(tester, math);
    final centers = [
      for (final label in ['Лекции', 'Практика', 'СРОП', 'СРО'])
        tester.getCenter(find.text(label)),
    ];
    final gap = centers[1].dx - centers[0].dx;
    for (var i = 1; i < centers.length; i++) {
      expect(centers[i].dy, centers.first.dy);
      expect(centers[i].dx - centers[i - 1].dx, closeTo(gap, .01));
    }
    final card = tester.getRect(math);
    expect(centers.first.dx, lessThan(card.left + card.width / 4));
    expect(centers.last.dx, greaterThan(card.right - card.width / 4));

    final algorithms = find.byKey(const Key('curriculum-cs-3'));
    await tester.scrollUntilVisible(algorithms, 80);
    await _tap(tester, algorithms);
    expect(
      tester.getCenter(find.text('Лаб.')).dx,
      closeTo(tester.getCenter(algorithms).dx, .01),
    );
  });

  for (final (card, header, nextCard, details, color) in [
    (
      'programme',
      find.ancestor(
        of: find.text('Информатика'),
        matching: find.byType(InkWell),
      ),
      find.byKey(const Key('curriculum-semester')),
      find.text('Учебный год · 2026-2027'),
      AppColors.onPrimary,
    ),
    (
      'discipline',
      find.byKey(const Key('curriculum-math-3')),
      find.byKey(const Key('curriculum-cs-3')),
      find.text('Лекции'),
      AppColors.primary,
    ),
  ]) {
    testWidgets('animates the $card and reverses on quick taps', (
      tester,
    ) async {
      await _pumpPlan(tester);
      final arrow = find.descendant(
        of: header,
        matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
      );
      final rotation = find.descendant(
        of: header,
        matching: find.byType(RotationTransition),
      );
      double turns() => tester.widget<RotationTransition>(rotation).turns.value;
      double nextTop() => tester.getTopLeft(nextCard).dy;

      expect(tester.widget<Icon>(arrow).color, color);
      expect(tester.getSize(arrow), const Size.square(24));
      expect(turns(), 0);
      final collapsedTop = nextTop();

      await tester.tap(header);
      await tester.pump();
      expect(nextTop(), closeTo(collapsedTop, .01));
      await tester.pump(const Duration(milliseconds: 100));
      final expandingTop = nextTop();
      expect(expandingTop, greaterThan(collapsedTop));
      expect(turns(), closeTo(.25, .02));

      await tester.tap(header);
      await tester.pump();
      expect(nextTop(), closeTo(expandingTop, .01));
      await tester.pump(const Duration(milliseconds: 60));
      final reversingTop = nextTop();
      expect(reversingTop, lessThan(expandingTop));
      expect(reversingTop, greaterThan(collapsedTop));
      expect(details.hitTestable(), findsNothing);

      await tester.tap(header);
      await tester.pump();
      expect(nextTop(), closeTo(reversingTop, .01));
      await tester.pump(const Duration(milliseconds: 200));
      expect(turns(), .5);
      final beforeEnd = nextTop();
      await tester.pump(const Duration(milliseconds: 50));
      expect(nextTop(), greaterThan(beforeEnd));
      expect(details, findsOneWidget);

      await tester.tap(header);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(turns(), 0);
      expect(nextTop(), greaterThan(collapsedTop));
      await tester.pump(const Duration(milliseconds: 50));
      expect(nextTop(), closeTo(collapsedTop, .01));
      expect(details, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('changes semester with a 200 ms transition on rapid navigation', (
    tester,
  ) async {
    await _pumpPlan(tester);
    final next = find.byKey(const Key('curriculum-next-semester'));
    final previous = find.byKey(const Key('curriculum-previous-semester'));
    final summary = find.descendant(
      of: find.byKey(const Key('curriculum-semester')),
      matching: find.byType(FadeTransition),
    );
    double opacity() => tester.widget<FadeTransition>(summary).opacity.value;

    await tester.tap(next);
    await tester.pump();
    expect(find.text('Физика'), findsOneWidget);
    expect(find.text('Математика'), findsNothing);
    expect(opacity(), lessThan(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), inExclusiveRange(.65, 1.0));

    await tester.tap(previous);
    await tester.pump();
    expect(find.text('Математика'), findsOneWidget);
    expect(find.text('Физика'), findsNothing);
    await tester.pump(const Duration(milliseconds: 199));
    expect(opacity(), lessThan(1));
    await tester.pump(const Duration(milliseconds: 1));
    expect(opacity(), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'updates programme, disciplines and semester with reduced motion',
    (tester) async {
      await _pumpPlan(tester, disableAnimations: true);
      final programme = find.text('Информатика');
      final math = find.byKey(const Key('curriculum-math-3'));
      final lectures = find.text('Лекции');
      final year = find.text('Учебный год · 2026-2027');
      final next = find.byKey(const Key('curriculum-next-semester'));
      final semester = find.byKey(const Key('curriculum-semester'));

      await tester.tap(programme);
      await tester.pump();
      expect(year, findsOneWidget);
      await tester.tap(math);
      await tester.pump();
      expect(lectures, findsOneWidget);
      final arrows = find.ancestor(
        of: find.byIcon(Icons.keyboard_arrow_down_rounded),
        matching: find.byType(RotatedBox),
      );
      expect(
        tester
            .widgetList<RotatedBox>(arrows)
            .where((arrow) => arrow.quarterTurns == 2),
        hasLength(2),
      );
      expect(find.byType(AnimatedRotation), findsNothing);

      await tester.tap(math);
      await tester.pump();
      expect(lectures, findsNothing);
      await tester.tap(programme);
      await tester.pump();
      expect(year, findsNothing);
      await tester.tap(next);
      await tester.pump();
      expect(find.text('Физика'), findsOneWidget);
      expect(find.text('Математика'), findsNothing);
      expect(
        find.descendant(of: semester, matching: find.byType(AnimatedSwitcher)),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final (code, language) in [
    ('6В01507-1', null),
    ('another-programme', 'Kazakh'),
  ]) {
    testWidgets('keeps the suffix with profile $code / $language', (
      tester,
    ) async {
      await _pumpPlan(
        tester,
        profileProgrammeCode: code,
        languageOfInstruction: language,
      );
      final programme = find.text('Информатика (Kazakh)');
      expect(programme, findsOneWidget);
      await _tap(tester, programme);
      expect(find.textContaining('Язык обучения'), findsNothing);
    });
  }

  for (final (language, fullTitle, shortTitle) in [
    ('ru', 'Индивидуальный учебный план', 'ИУП'),
    ('kk', 'Жеке оқу жоспары', 'ЖОЖ'),
    ('en', 'Individual Study Plan', 'ISP'),
  ]) {
    for (final (brightness, size) in [
      (Brightness.light, const Size(320, 720)),
      (Brightness.dark, const Size(320, 720)),
      (Brightness.light, const Size(568, 320)),
      (Brightness.dark, const Size(568, 320)),
    ]) {
      testWidgets('fits $language at 200% in $size with ${brightness.name}', (
        tester,
      ) async {
        await _pumpPlan(
          tester,
          size: size,
          locale: Locale(language),
          brightness: brightness,
          textScale: 2,
        );
        final title = find.text(fullTitle);
        final back = find.byKey(const Key('universal-header-back'));
        final bell = find.byKey(const Key('notification-bell'));
        expect(back.hitTestable(), findsOneWidget);
        expect(bell.hitTestable(), findsOneWidget);
        expect(tester.getRect(title).overlaps(tester.getRect(back)), isFalse);
        expect(tester.getRect(title).overlaps(tester.getRect(bell)), isFalse);
        expect(
          tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
          isFalse,
        );
        final l10n = AppLocalizations.of(tester.element(title))!;
        expect(l10n.studentUiCurriculumShort, shortTitle);

        await _tap(tester, find.text('Информатика'));
        final math = find.byKey(const Key('curriculum-math-3'));
        await tester.scrollUntilVisible(math, 100);
        await _tap(tester, math);
        if (size.width == 320) {
          final lectures = find.text(l10n.studentUiHourLectures);
          final independent = find.text(l10n.studentUiHourSro);
          expect(
            tester.getTopLeft(independent).dy,
            greaterThan(tester.getTopLeft(lectures).dy),
          );
        }
        final action = find.text(l10n.studentUiOpenCurriculumSyllabus);
        await tester.scrollUntilVisible(action, 70);
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);

        final algorithms = find.byKey(const Key('curriculum-cs-3'));
        await tester.scrollUntilVisible(algorithms, 70);
        await _tap(tester, algorithms);
        final subject = find.text('Алгоритмы и структуры данных');
        expect(tester.widget<Text>(subject).maxLines, isNull);
        expect(
          tester.renderObject<RenderParagraph>(subject).didExceedMaxLines,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
