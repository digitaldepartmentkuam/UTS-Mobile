import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/applicant_applications_content.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/personal_card_editor.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'draft_fixture.dart';

Future<void> showDraft(
  WidgetTester tester,
  MemoryAdmissionsDraftRepository repo, {
  String locale = 'ru',
  double scale = 1,
  bool programsError = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        admissionsDraftRepositoryProvider.overrideWithValue(repo),
        admissionsDraftProgramsProvider(1).overrideWith((ref) async {
          if (programsError) throw StateError('Catalog unavailable');
          return draftCatalogPage(total: 2);
        }),
        admissionsDraftProgramsProvider(2).overrideWith(
          (ref) async => draftCatalogPage(id: 'two', page: 2, total: 2),
        ),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(
          body: SafeArea(child: ApplicantApplicationsContent()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

ProviderContainer draftScope(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(ApplicantApplicationsContent)),
);

ApplicantPersonalCard currentCard(WidgetTester tester) =>
    draftScope(tester).read(admissionsDraftProvider).requireValue.card;

Future<void> tapVisible(WidgetTester tester, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

AppLocalizations labels(WidgetTester tester) => AppLocalizations.of(
  tester.element(
    find.byType(ApplicantApplicationsContent, skipOffstage: false),
  ),
)!;

void main() {
  testWidgets(
    'three document actions, real paginated choices and honest submission state',
    (tester) async {
      final repo = MemoryAdmissionsDraftRepository();
      await showDraft(tester, repo);
      for (final key in [
        'admission-contract-card',
        'admission-personal-card',
        'admission-send-card',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget);
      }
      await tapVisible(tester, 'admission-program-card');
      await tapVisible(tester, 'admission-draft-more-programs');
      await tester.tap(
        find.textContaining('Образовательная программа two').last,
      );
      await tester.pumpAndSettle();
      expect(repo.draft.program!.id, 'two');
      final card = find.byKey(const Key('admission-program-card'));
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining('Образовательная программа two'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.check_circle_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(repo.writes, 1);
      await tapVisible(tester, 'admission-send-card');
      expect(
        find.text(labels(tester).admissionDraftSendingPending),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('admission-draft-send-disabled')),
            )
            .onPressed,
        isNull,
      );
      expect(repo.writes, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapVisible(tester, 'admission-contract-card');
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.textContaining('Образец · № 000'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      final save = find.widgetWithText(
        FilledButton,
        labels(tester).profileSave,
      );
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save.hitTestable());
      await tester.pumpAndSettle();
      expect(repo.draft.contractReviewed, isTrue);
      expect(
        find.descendant(
          of: find.byKey(const Key('admission-contract-card')),
          matching: find.byIcon(Icons.check_circle_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'partial card survives editor navigation but disappears on cold start',
    (tester) async {
      final repo = MemoryAdmissionsDraftRepository();
      await showDraft(tester, repo, programsError: true);
      await tapVisible(tester, 'admission-personal-card');
      await tester.enterText(
        find.byKey(const Key('personal-card-lastName')),
        'Тестовая',
      );
      await tester.enterText(
        find.byKey(const Key('personal-card-firstName')),
        'Анкета',
      );
      await tapVisible(tester, 'personal-card-save-draft');
      expect(find.byType(ApplicantPersonalCardEditor), findsNothing);
      expect(repo.writes, 0);
      expect(currentCard(tester).completedCount, 2);
      expect(
        find.text(labels(tester).admissionDraftSessionNotice),
        findsOneWidget,
      );
      await tapVisible(tester, 'admission-personal-card');
      expect(find.text('Тестовая'), findsOneWidget);
      expect(find.text('Анкета'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await showDraft(tester, repo, programsError: true);
      expect(currentCard(tester).values, isEmpty);
      await tapVisible(tester, 'admission-personal-card');
      expect(find.text('Тестовая'), findsNothing);
      expect(repo.reads, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('wizard validates fields and saves all 16 groups', (
    tester,
  ) async {
    final repo = MemoryAdmissionsDraftRepository(
      initial: AdmissionsDraft(
        card: completePersonalCard(changes: {PersonalCardField.lastName: ''}),
      ),
    );
    await showDraft(tester, repo);
    await tapVisible(tester, 'admission-personal-card');
    await tapVisible(tester, 'personal-card-next');
    expect(find.text(labels(tester).admissionDraftRequired), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('personal-card-lastName')));
    await tester.enterText(
      find.byKey(const Key('personal-card-lastName')),
      'Новая',
    );
    await tapVisible(tester, 'personal-card-next');
    expect(find.byKey(const Key('personal-card-iin')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('personal-card-iin')));
    await tester.enterText(find.byKey(const Key('personal-card-iin')), '123');
    await tapVisible(tester, 'personal-card-next');
    expect(find.text(labels(tester).admissionDraftInvalidIin), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('personal-card-iin')));
    await tester.enterText(
      find.byKey(const Key('personal-card-iin')),
      '123456789012',
    );
    await tapVisible(tester, 'personal-card-next');
    await tapVisible(tester, 'personal-card-next');
    expect(
      find.byKey(const Key('personal-card-father-unknown')),
      findsOneWidget,
    );
    await tapVisible(tester, 'personal-card-next');
    await tapVisible(tester, 'personal-card-social-orphan');
    await tapVisible(tester, 'personal-card-next');
    expect(find.byType(ApplicantPersonalCardEditor), findsNothing);
    expect(currentCard(tester).isComplete, isTrue);
    expect(currentCard(tester).completedCount, 16);
    expect(currentCard(tester).value(PersonalCardField.lastName), 'Новая');
    expect(currentCard(tester).socialStatuses, {ApplicantSocialStatus.orphan});
    expect(repo.writes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back confirms unsaved changes and discard never writes', (
    tester,
  ) async {
    final repo = MemoryAdmissionsDraftRepository();
    await showDraft(tester, repo);
    await tapVisible(tester, 'admission-personal-card');
    await tester.enterText(
      find.byKey(const Key('personal-card-lastName')),
      'Не сохранять',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.text(labels(tester).admissionDraftDiscardTitle),
      findsOneWidget,
    );
    await tester.tap(find.text(labels(tester).admissionDraftContinueEditing));
    await tester.pumpAndSettle();
    expect(find.text('Не сохранять'), findsOneWidget);
    final back = find.byTooltip(
      MaterialLocalizations.of(
        tester.element(find.byType(ApplicantPersonalCardEditor)),
      ).backButtonTooltip,
    );
    await tester.tap(back.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text(labels(tester).admissionDraftDiscard).last);
    await tester.pumpAndSettle();
    expect(find.byType(ApplicantPersonalCardEditor), findsNothing);
    expect(repo.writes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a session change clears the in-memory card and keeps guest preferences',
    (tester) async {
      final repo = MemoryAdmissionsDraftRepository(
        initial: AdmissionsDraft(contractReviewed: true),
      );
      await showDraft(tester, repo);
      await tapVisible(tester, 'admission-personal-card');
      await tester.enterText(
        find.byKey(const Key('personal-card-lastName')),
        'Сохранить позже',
      );
      await tapVisible(tester, 'personal-card-save-draft');
      expect(
        currentCard(tester).value(PersonalCardField.lastName),
        'Сохранить позже',
      );
      final scope = draftScope(tester);
      final sessions = scope.read(sessionCoordinatorProvider);
      sessions.advance(sessions.generation);
      await tester.pumpAndSettle();
      expect(currentCard(tester).values, isEmpty);
      expect(
        scope.read(admissionsDraftProvider).requireValue.contractReviewed,
        isTrue,
      );
      expect(repo.writes, 0);
    },
  );

  testWidgets('load failure retries without clearing the existing draft', (
    tester,
  ) async {
    final repo = MemoryAdmissionsDraftRepository(
      initial: AdmissionsDraft(card: completePersonalCard()),
    )..readError = true;
    await showDraft(tester, repo);
    expect(find.text(labels(tester).admissionDraftLoadError), findsOneWidget);
    repo.readError = false;
    await tester.tap(find.text(labels(tester).retry));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admission-personal-card')), findsOneWidget);
    expect(find.text(labels(tester).admissionDraftReady), findsNothing);
    expect(repo.draft.card.isComplete, isTrue);
    expect(repo.clears, 0);
  });

  for (final locale in ['ru', 'kk', 'en']) {
    testWidgets('local draft fits 320px, large text and keyboard ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = MemoryAdmissionsDraftRepository();
      await showDraft(tester, repo, locale: locale, scale: 2);
      await tapVisible(tester, 'admission-personal-card');
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('personal-card-lastName')),
        'Test',
      );
      await tapVisible(tester, 'personal-card-save-draft');
      expect(currentCard(tester).value(PersonalCardField.lastName), 'Test');
      expect(find.byType(ApplicantPersonalCardEditor), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
