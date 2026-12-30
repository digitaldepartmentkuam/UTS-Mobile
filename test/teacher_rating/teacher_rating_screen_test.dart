import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/student/teacher_rating/application/teacher_rating_repository_provider.dart';
import 'package:flutter_application_1/features/student/teacher_rating/data/teacher_ratings_dto.dart';
import 'package:flutter_application_1/features/student/teacher_rating/domain/teacher_rating_repository.dart';
import 'package:flutter_application_1/features/student/teacher_rating/domain/teacher_ratings.dart';
import 'package:flutter_application_1/features/student/teacher_rating/presentation/teacher_rating_form.dart';
import 'package:flutter_application_1/features/student/teacher_rating/presentation/teacher_rating_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rating_fixture.dart';

class _Repository implements TeacherRatingRepository {
  TeacherRatings page = ratings();
  TeacherRatings? updated;
  RatingFailure? loadFailure;
  RatingFailure? saveFailure;
  Future<TeacherRatings>? pendingSave;
  final submissions = <RatingSubmission>[];
  int loads = 0;

  @override
  Future<TeacherRatings> load() async {
    loads++;
    if (loadFailure case final failure?) throw failure;
    return page;
  }

  @override
  Future<TeacherRatings> save(RatingSubmission submission) async {
    submissions.add(submission);
    if (saveFailure case final failure?) throw failure;
    return pendingSave ?? updated ?? page;
  }
}

Future<void> _show(
  WidgetTester tester,
  _Repository repository, {
  String language = 'en',
  Brightness brightness = Brightness.light,
  Size size = const Size(414, 850),
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        teacherRatingRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const TeacherRatingScreen(),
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

Finder _score(int value, [String criterion = 'question']) =>
    find.byKey(ValueKey((criterion, value)));

bool? _scoreSelected(WidgetTester tester, Finder score) {
  final semantics = tester.widget<Semantics>(
    find.ancestor(of: score, matching: find.byType(Semantics)).first,
  );
  return semantics.properties.selected;
}

void main() {
  testWidgets('distinguishes an empty list from unavailable pairs', (
    tester,
  ) async {
    final repository = _Repository()
      ..page = decodeTeacherRatings({...ratingJson(), 'pairs': [], 'total': 0});
    await _show(tester, repository);
    expect(
      find.text('There are no teachers to rate in this period.'),
      findsOneWidget,
    );
    final json = ratingJson();
    repository.page = decodeTeacherRatings({
      ...json,
      'pairs': [(json['pairs'] as List).last],
      'total': 0,
    });
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 450),
      1000,
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No teacher and subject pairs are available to rate'),
      findsOneWidget,
    );
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Rate teacher'), findsNothing);
  });

  testWidgets(
    'lists distinct pairs and filters by server eligibility and mine',
    (tester) async {
      await _show(tester, _Repository());
      expect(find.text('Alex Smith'), findsNWidgets(2));
      expect(find.text('Rated 0 of 1'), findsOneWidget);
      expect(find.text('Rating is unavailable.'), findsOneWidget);
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Unrated'));
      expect(find.text('Math'), findsOneWidget);
      expect(find.text('Physics'), findsNothing);
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Rated'));
      expect(find.text('No results match this filter.'), findsOneWidget);
    },
  );

  testWidgets(
    'validates scores and comments, saves once, then updates progress',
    (tester) async {
      final pending = Completer<TeacherRatings>();
      final repository = _Repository()..pendingSave = pending.future;
      await _show(tester, repository);
      await _tap(tester, find.text('Rate teacher'));
      expect(_scoreSelected(tester, _score(5)), isFalse);
      await _tap(tester, find.text('Save'));
      expect(find.text('Select a score for every criterion.'), findsOneWidget);
      expect(repository.submissions, isEmpty);
      await _tap(tester, _score(2));
      await _tap(tester, find.text('Save'));
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration!.errorText,
        'Add a comment for the low score.',
      );
      await tester.enterText(find.byType(TextField), 'Needs more examples');
      await _tap(tester, find.text('Save'));
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Saving…'))
            .onPressed,
        isNull,
      );
      expect(repository.submissions.single.comment, 'Needs more examples');
      expect(repository.submissions.single.scores, {'question': 2});
      expect(repository.submissions.single.pairId.teacher, 'teacher-1');
      pending.complete(ratings(rated: true));
      await tester.pumpAndSettle();
      expect(find.text('Rating saved.'), findsOneWidget);
      expect(find.text('Rated 1 of 1'), findsOneWidget);
      expect(
        find.text('All available ratings have been submitted'),
        findsOneWidget,
      );
      expect(find.text('Edit rating'), findsOneWidget);
      expect(repository.loads, 1);
    },
  );

  testWidgets('edits mine and preserves input when a network error occurs', (
    tester,
  ) async {
    final repository = _Repository()
      ..page = ratings(rated: true)
      ..updated = ratings(rated: true)
      ..saveFailure = const RatingFailure(RatingFailureKind.network);
    await _show(tester, repository);
    await _tap(tester, find.text('Edit rating'));
    expect(_scoreSelected(tester, _score(4)), isTrue);
    expect(find.text('Existing draft'), findsOneWidget);
    await _tap(tester, _score(3));
    await tester.enterText(find.byType(TextField), 'New comment');
    await _tap(tester, find.text('Save'));
    expect(_scoreSelected(tester, _score(3)), isTrue);
    expect(find.text('New comment'), findsOneWidget);
    expect(find.text('Could not connect to the UTS server'), findsOneWidget);
    expect(repository.loads, 1);
    repository.saveFailure = null;
    await _tap(tester, find.text('Save'));
    expect(repository.submissions.last.scores, {'question': 3});
    expect(repository.submissions.last.comment, 'New comment');
  });

  testWidgets('keeps scores when the server requests a comment', (
    tester,
  ) async {
    final repository = _Repository()
      ..saveFailure = const RatingFailure(RatingFailureKind.commentNeeded);
    await _show(tester, repository);
    await _tap(tester, find.text('Rate teacher'));
    await _tap(tester, _score(3));
    await _tap(tester, find.text('Save'));
    expect(_scoreSelected(tester, _score(3)), isTrue);
    expect(
      tester.widget<TextField>(find.byType(TextField)).decoration!.errorText,
      'Add a comment for the low score.',
    );
    expect(repository.loads, 1);
  });

  testWidgets('refreshes changed criteria and a round closed during editing', (
    tester,
  ) async {
    final repository = _Repository()
      ..saveFailure = const RatingFailure(RatingFailureKind.badScores);
    await _show(tester, repository);
    await _tap(tester, find.text('Rate teacher'));
    await _tap(tester, _score(3));
    await tester.enterText(find.byType(TextField), 'Keep this');
    repository.page = decodeTeacherRatings(
      ratingJson(criterion: 'new-question'),
    );
    await _tap(tester, find.text('Save'));
    expect(repository.loads, 2);
    expect(_score(3), findsNothing);
    expect(_scoreSelected(tester, _score(3, 'new-question')), isFalse);
    expect(find.text('Keep this'), findsOneWidget);
    await _tap(tester, _score(4, 'new-question'));
    repository
      ..page = decodeTeacherRatings(ratingJson(open: false))
      ..saveFailure = const RatingFailure(RatingFailureKind.roundClosed);
    await _tap(tester, find.text('Save'));
    expect(repository.loads, 3);
    expect(
      find.text('The rating period has ended or is no longer available.'),
      findsOneWidget,
    );
    expect(find.text('Save'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('January round'), findsOneWidget);
  });

  testWidgets(
    'Gateway denial and offline retry are visible, with no open round',
    (tester) async {
      final repository = _Repository()
        ..loadFailure = const RatingFailure(RatingFailureKind.gateway);
      await _show(tester, repository);
      expect(
        find.text(
          'Access to teacher ratings in the mobile app is currently restricted',
        ),
        findsOneWidget,
      );
      repository.loadFailure = const RatingFailure(RatingFailureKind.network);
      await _tap(tester, find.text('Retry'));
      expect(find.text('Could not connect to the UTS server'), findsOneWidget);
      repository
        ..loadFailure = null
        ..page = decodeTeacherRatings(ratingJson(open: false, withNext: false));
      await _tap(tester, find.text('Retry'));
      expect(find.text('There is no active rating period.'), findsOneWidget);
      expect(find.text('January round'), findsNothing);
    },
  );

  for (final (language, title, brightness, size) in [
    ('ru', 'Оценивание преподавателей', Brightness.light, const Size(320, 800)),
    ('kk', 'Оқытушыларды бағалау', Brightness.dark, const Size(320, 800)),
    ('en', 'Teacher ratings', Brightness.dark, const Size(700, 320)),
  ]) {
    testWidgets('supports $language, $brightness and $size at 200%', (
      tester,
    ) async {
      await _show(
        tester,
        _Repository(),
        language: language,
        brightness: brightness,
        size: size,
        scale: 2,
      );
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
      final context = tester.element(find.byType(TeacherRatingScreen));
      final l10n = AppLocalizations.of(context)!;
      final rate = find.widgetWithText(TextButton, l10n.teacherRatingAction);
      await tester.scrollUntilVisible(rate, 180);
      await Scrollable.ensureVisible(tester.element(rate), alignment: .30);
      await tester.pumpAndSettle();
      expect(rate.hitTestable(), findsOneWidget);
      await tester.tap(rate.hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(TeacherRatingForm), findsOneWidget);
      await tester.scrollUntilVisible(
        _score(1),
        100,
        scrollable: find
            .descendant(
              of: find.byType(TeacherRatingForm),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await _tap(tester, _score(1));
      expect(_scoreSelected(tester, _score(1)), isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
