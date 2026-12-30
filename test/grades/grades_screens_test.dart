import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/student/attestation/application/grades_providers.dart';
import 'package:flutter_application_1/features/student/attestation/data/grades_dto.dart';
import 'package:flutter_application_1/features/student/attestation/domain/attestation_models.dart';
import 'package:flutter_application_1/features/student/attestation/domain/grades_failure.dart';
import 'package:flutter_application_1/features/student/attestation/domain/grades_repository.dart';
import 'package:flutter_application_1/features/student/attestation/presentation/attestation_screen.dart';
import 'package:flutter_application_1/features/student/grade_journal/domain/grade_journal_models.dart';
import 'package:flutter_application_1/features/student/grade_journal/presentation/grade_journal_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/localized_app.dart';
import 'grades_fixture.dart';

const _current = 'Qq5Rr6Ss7Tt8Uu9Vv0Ww1w==';
const _previous = 'Prev+term/1==';

class _Repo implements GradesRepository {
  _Repo({this.subjects, this.classes, this.makeupsUnavailable = false});

  List<Map<String, Object?>>? subjects;
  List<Map<String, Object?>>? classes;
  bool makeupsUnavailable;
  GradesFailure? gradesFailure;
  GradesFailure? previousFailure;
  GradesFailure? journalFailure;
  final requestedTerms = <String?>[];

  @override
  Future<AttestationOverview> fetchAttestation({String? termIdEnc}) async {
    requestedTerms.add(termIdEnc);
    if (gradesFailure case final failure?) throw failure;
    if (termIdEnc == _previous) {
      if (previousFailure case final failure?) throw failure;
      return parseAttestation(
        gradesData(
          termIdEnc: _previous,
          subjects: [gradesSubject(name: 'Информатика')],
        ),
      );
    }
    return parseAttestation(gradesData(subjects: subjects));
  }

  @override
  Future<GradeJournal> fetchJournal({
    required String subjectIdEnc,
    String? termIdEnc,
  }) async {
    if (journalFailure case final failure?) throw failure;
    return parseJournal(
      journalData(classes: classes, makeupsUnavailable: makeupsUnavailable),
    );
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget home,
  _Repo repository, {
  Locale locale = const Locale('ru'),
}) async {
  final container = ProviderContainer(
    overrides: [gradesRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    localizedTestApp(container: container, locale: locale, home: home),
  );
  await tester.pumpAndSettle();
}

Widget _journal([Map<String, Object?>? subject]) => GradeJournalScreen(
  subject: parseAttestation(gradesData(subjects: [subject ?? gradesSubject()]))
      .subjects
      .single,
  termIdEnc: _current,
  termKey: null,
);

Finder _inSubject(String id, Finder matching) => find.descendant(
  of: find.byKey(ValueKey('grades-subject-$id')),
  matching: matching,
);

void main() {
  testWidgets('subject cards show one headline and what matters now', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 1400);
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      const AttestationScreen(),
      _Repo(
        subjects: [
          {
            ...gradesSubject(
              id: 'empty',
              first: null,
              second: null,
              rating: null,
              admitted: null,
              exam: null,
              finalMark: null,
              isClosed: false,
            ),
            'examFrom': null,
          },
          gradesSubject(
            id: 'unavailable',
            unavailable: true,
            first: 0,
            rating: 0,
            exam: null,
            finalMark: null,
            isClosed: false,
          ),
          gradesSubject(
            id: 'failed',
            rating: 44.75,
            admitted: false,
            exam: null,
            finalMark: null,
            isClosed: false,
          ),
          gradesSubject(
            id: 'admitted',
            exam: null,
            finalMark: null,
            isClosed: false,
          ),
          gradesSubject(id: 'closed'),
        ],
      ),
    );
    expect(find.text('2 семестр'), findsOneWidget);
    expect(find.text('сент. – дек. 2026'), findsOneWidget);
    expect(find.text('Порог допуска к экзамену: 50'), findsOneWidget);

    // Открыта одна группа, сначала та, что требует внимания.
    expect(_inSubject('failed', find.text('44,75')), findsOneWidget);
    expect(
      _inSubject('failed', find.text('Рейтинг 44,75, нужно 50')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('grades-subject-empty')), findsNothing);
    await tester.tap(find.text('Без итоговой оценки'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('grades-subject-failed')), findsNothing);

    // Ни прочерка, ни нуля: словами у РК1, РК2 и экзамена.
    expect(_inSubject('empty', find.text('нет оценки')), findsNWidgets(3));
    expect(_inSubject('empty', find.text('0')), findsNothing);
    expect(_inSubject('empty', find.textContaining('опущен')), findsNothing);
    expect(_inSubject('empty', find.text('РК1 до 18 окт.')), findsOneWidget);

    expect(
      _inSubject('unavailable', find.text('Данные сейчас недоступны')),
      findsOneWidget,
    );
    expect(
      _inSubject('unavailable', find.textContaining('РК', findRichText: true)),
      findsNothing,
    );
    expect(_inSubject('unavailable', find.text('0')), findsNothing);

    expect(
      _inSubject('admitted', find.text('Допущен · Экзамен 21 дек., тест')),
      findsOneWidget,
    );
    await tester.tap(find.text('Завершены'));
    await tester.pumpAndSettle();
    expect(_inSubject('closed', find.text('Итог')), findsOneWidget);
    expect(_inSubject('closed', find.textContaining('опущен')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the term switcher survives a failure and leads back', (
    tester,
  ) async {
    final repository = _Repo()
      ..previousFailure = const GradesFailure(GradesFailureKind.network);
    await _pump(tester, const AttestationScreen(), repository);
    await tester.tap(find.byKey(const Key('grades-previous-term')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('grades-error')), findsOneWidget);
    expect(find.text('1 семестр'), findsOneWidget);

    repository.previousFailure = null;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Информатика'), findsOneWidget);

    await tester.tap(find.byKey(const Key('grades-current-term')));
    await tester.pumpAndSettle();
    expect(find.text('Базы данных'), findsOneWidget);
    expect(find.byKey(const Key('grades-current-term')), findsNothing);
    expect(repository.requestedTerms, [null, _previous, _previous, null]);
  });

  testWidgets('a closed sheet without admission is named in words', (
    tester,
  ) async {
    await _pump(
      tester,
      const AttestationScreen(),
      _Repo(
        subjects: [
          gradesSubject(
            id: 'closed',
            rating: 39,
            admitted: false,
            exam: null,
            finalMark: null,
          ),
        ],
      ),
    );
    expect(_inSubject('closed', find.text('Не допущен')), findsOneWidget);
  });

  testWidgets('an empty term says so', (tester) async {
    await _pump(tester, const AttestationScreen(), _Repo(subjects: const []));
    expect(find.byKey(const Key('grades-empty')), findsOneWidget);
  });

  testWidgets('journal hides upcoming classes and folds quiet ones', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 1600);
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      _journal(),
      _Repo(
        makeupsUnavailable: true,
        classes: [
          journalClass(title: 'Оценено', value: 87.0, counts: 87),
          journalClass(title: 'Тихое 1'),
          journalClass(title: 'Тихое 2'),
          journalClass(
            title: 'Пропуск',
            presence: 'absent',
            counts: 0,
            control: 2,
          ),
          journalClass(
            title: 'Отработано',
            presence: 'absent',
            makeup: 95,
            counts: 50,
            control: 2,
          ),
          journalClass(title: 'Будущее', control: 2, upcoming: true),
          journalClass(title: 'Неизвестное', kind: 77, presence: 'zzz'),
        ],
      ),
    );
    expect(find.text('Отработки сейчас не видны'), findsOneWidget);
    expect(find.text('Будущее'), findsNothing);
    // Открыт последний РК, предыдущий свёрнут.
    expect(find.text('Неизвестное'), findsNothing);
    expect(find.text('н'), findsOneWidget);
    expect(find.textContaining('0 баллов'), findsOneWidget);
    expect(find.textContaining('· отработано'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fold-group-rk-1')));
    await tester.pumpAndSettle();
    expect(find.text('Неизвестное'), findsOneWidget);
    expect(find.text('87'), findsOneWidget);

    expect(find.text('Тихое 1'), findsNothing);
    await tester.tap(find.text('Ещё 2 занятия без оценок'));
    await tester.pumpAndSettle();
    expect(find.text('Тихое 1'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fold-group-rk-2')));
    await tester.pumpAndSettle();

    // The sheet explains why a make-up of 95 gives 50.
    await tester.tap(find.text('Отработано'));
    await tester.pumpAndSettle();
    expect(find.text('Идёт в РК'), findsOneWidget);
    expect(find.text('95'), findsOneWidget);
    expect(find.text('Ахметов А.А.'), findsNWidgets(2));
    // Окно стоит по центру экрана.
    final info = find.descendant(
      of: find.byKey(const Key('grades-class-info')),
      matching: find.byType(SingleChildScrollView),
    );
    expect(tester.getCenter(info).dy, closeTo(800, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long journal scrolls inside its group and can be filtered', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      _journal(),
      _Repo(
        classes: [
          for (var i = 1; i <= 30; i++)
            journalClass(title: 'Оценено $i', value: 60 + i, counts: 60 + i),
          journalClass(title: 'Тихое'),
          journalClass(
            title: 'Пропуск',
            kind: 1,
            presence: 'absent',
            counts: 0,
          ),
          journalClass(title: 'Будущее', upcoming: true),
        ],
      ),
    );
    final group = find.byKey(const ValueKey('fold-group-rk-1'));
    expect(tester.getSize(group).height, lessThan(914 * .55));

    // Группу свернули, но отобранное всё равно должно быть видно.
    await tester.tap(find.descendant(of: group, matching: find.text('РК1')));
    await tester.pumpAndSettle();
    expect(find.text('Пропуск'), findsNothing);
    await tester.ensureVisible(
      find.byKey(const ValueKey('grades-filter-missed')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grades-filter-missed')));
    await tester.pumpAndSettle();
    expect(find.text('Пропуск'), findsOneWidget);
    expect(find.text('Оценено 1'), findsNothing);

    // Попросили занятия без оценки: сворачивать их уже незачем.
    await tester.ensureVisible(
      find.byKey(const ValueKey('grades-filter-unmarked')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grades-filter-unmarked')));
    await tester.pumpAndSettle();
    expect(find.text('Тихое'), findsOneWidget);
    expect(find.text('Будущее'), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('grades-kind-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('grades-kind-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Практика').last);
    await tester.pumpAndSettle();
    expect(find.text('Ничего не найдено'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a journal explains a refusal and shows the mark of each RK', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 1600);
    addTearDown(tester.view.reset);
    final subject = gradesSubject(
      first: 78,
      second: 0,
      rating: 39,
      admitted: false,
      exam: null,
      finalMark: null,
      isClosed: false,
    );
    final repository = _Repo(
      subjects: [subject],
      classes: [
        journalClass(title: 'Тихое'),
        journalClass(
          title: 'Пропуск',
          presence: 'absent',
          counts: 0,
          control: 2,
        ),
      ],
    );
    await _pump(tester, _journal(subject), repository);
    expect(find.text('Не допущен'), findsOneWidget);
    expect(find.text('Рейтинг 39, нужно 50'), findsOneWidget);
    // Без допуска дата экзамена сбивала бы.
    expect(find.textContaining('21 дек.'), findsNothing);
    Finder inGroup(int control, String text) => find.descendant(
      of: find.byKey(ValueKey('fold-group-rk-$control')),
      matching: find.text(text),
    );
    expect(inGroup(1, '78'), findsOneWidget);
    expect(inGroup(2, '0'), findsOneWidget);
    await _pump(
      tester,
      const AttestationScreen(),
      _Repo(
        subjects: [
          {
            ...subject,
            'subjectID_Enc': 'none',
            'first': null,
            'second': null,
            'rating': null,
          },
          {
            ...subject,
            'subjectID_Enc': 'half',
            'subjectName': 'Производственный травматизм, профессиональные заболевания и средства',
            'first': null,
            'second': 72,
            'rating': null,
          },
          {...subject, 'subjectID_Enc': 'full'},
        ],
      ),
    );
    // Сначала дисциплины с оценками, без оценок — в конце.
    final tops = [
      for (final id in ['full', 'half', 'none'])
        tester.getTopLeft(find.byKey(ValueKey('grades-subject-$id'))).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(_inSubject('half', find.text('Экзамен')), findsNothing);
    expect(
      _inSubject('half', find.text('Рейтинга нет без оценки за РК1')),
      findsOneWidget,
    );
  });

  testWidgets('a failed journal keeps the summary of the subject', (
    tester,
  ) async {
    final repository = _Repo()
      ..journalFailure = const GradesFailure(
        GradesFailureKind.temporarilyUnavailable,
      );
    await _pump(tester, _journal(), repository);
    expect(find.byKey(const Key('grades-summary')), findsOneWidget);
    expect(find.text('Оценки временно недоступны'), findsOneWidget);
    repository.journalFailure = null;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('grades-error')), findsNothing);
  });

  testWidgets('not_for_app has no pointless retry', (tester) async {
    await _pump(
      tester,
      const AttestationScreen(),
      _Repo()..gradesFailure = const GradesFailure(GradesFailureKind.notForApp),
    );
    expect(find.text('Раздел пока недоступен'), findsOneWidget);
    expect(find.text('Повторить'), findsNothing);
  });

  for (final language in ['ru', 'kk', 'en']) {
    testWidgets('large text fits a 320 px screen in $language', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 700);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(
        tester,
        const AttestationScreen(),
        _Repo(),
        locale: Locale(language),
      );
      expect(tester.takeException(), isNull);
      await _pump(tester, _journal(), _Repo(), locale: Locale(language));
      expect(tester.takeException(), isNull);
    });
  }
}
