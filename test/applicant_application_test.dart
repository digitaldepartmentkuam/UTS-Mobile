import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/features/admissions/documents/application/document_checklist_provider.dart';
import 'package:flutter_application_1/features/admissions/documents/presentation/documents_screen.dart';
import 'package:flutter_application_1/features/admissions/documents/presentation/admission_document_catalog.dart';
import 'package:flutter_application_1/features/admissions/documents/domain/admission_document.dart';
import 'package:flutter_application_1/features/admissions/application/data/mock_application_repository.dart';
import 'package:flutter_application_1/features/admissions/application/domain/applicant_application.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_study_options.dart';
import 'package:flutter_application_1/features/admissions/application/application/application_providers.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_details_screen.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_form_screen.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/applications_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

ApplicantApplication _draft() => ApplicantApplication(
  number: '',
  accessCode: '',
  educationLevel: EducationLevel.bachelor,
  programName: 'Demo program',
  lastName: 'Demo',
  firstName: 'Applicant',
  phone: '+000000000',
  address: 'Demo address',
  studyMode: ApplicationStudyMode.fullTime,
  fundingType: ApplicationFundingType.paid,
  documents: const [ApplicationDocument(documentId: 'identity')],
  status: ApplicationStatus.draft,
  history: const [],
);

Widget _app({
  required MockApplicationRepository repository,
  Locale locale = const Locale('ru'),
  Size size = const Size(430, 900),
}) => ProviderScope(
  overrides: [applicationRepositoryProvider.overrideWithValue(repository)],
  child: MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('ru'), Locale('kk'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const ApplicationsScreen(),
    ),
  ),
);

void main() {
  test('catalog keeps distinct official lists for all levels', () {
    const catalog = AdmissionDocumentCatalog();
    expect(
      catalog.documents(
        EducationLevel.bachelor,
        lookupAppLocalizations(const Locale('ru')),
      ),
      hasLength(6),
    );
    expect(
      catalog.documents(
        EducationLevel.master,
        lookupAppLocalizations(const Locale('ru')),
      ),
      hasLength(8),
    );
    expect(
      catalog.documents(
        EducationLevel.doctorate,
        lookupAppLocalizations(const Locale('ru')),
      ),
      hasLength(8),
    );
    expect(
      catalog
          .documents(
            EducationLevel.bachelor,
            lookupAppLocalizations(const Locale('ru')),
          )
          .map((e) => e.id),
      isNot(contains('doctorate_kaztest')),
    );
  });

  test('checklist persists stable IDs per education level', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ProviderContainer();
    await first.read(documentChecklistProvider.future);
    await first
        .read(documentChecklistProvider.notifier)
        .toggle('bachelor_ent', true);
    first.dispose();

    final second = ProviderContainer();
    expect(
      await second.read(documentChecklistProvider.future),
      contains('bachelor_ent'),
    );
    second.dispose();
  });

  test('mock creation generates number, code and history', () async {
    final repository = MockApplicationRepository();
    final created = await repository.create(_draft());
    expect(created.number, matches(RegExp(r'^APP-\d{4}-\d{6}$')));
    expect(created.accessCode, startsWith('DEMO-'));
    expect(created.status, ApplicationStatus.submitted);
    expect(created.history, hasLength(1));
  });

  test('application access requires matching number and code', () async {
    final repository = MockApplicationRepository();
    final created = await repository.create(_draft());
    expect(await repository.access(created.number, 'WRONG'), isNull);
    expect(
      await repository.access(created.number, created.accessCode),
      isNotNull,
    );
  });

  test('attachments cannot change in an inappropriate status', () async {
    final repository = MockApplicationRepository();
    final created = await repository.create(_draft());
    expect(
      () => repository.replaceDemoAttachment(
        created.number,
        'identity',
        'demo.pdf',
      ),
      throwsStateError,
    );
  });

  test('marked document can be replaced and resubmitted', () async {
    final repository = MockApplicationRepository();
    var application = await repository.create(_draft());
    application = await repository.changeStatus(
      application.number,
      ApplicationStatus.revisionRequired,
      note: 'Demo correction',
      revisionDocumentIds: {'identity'},
    );
    application = await repository.replaceDemoAttachment(
      application.number,
      'identity',
      'corrected_identity.pdf',
    );
    expect(application.documents.single.demoFileName, contains('corrected'));
    application = await repository.resubmit(application.number);
    expect(application.status, ApplicationStatus.submitted);
    expect(application.history, hasLength(3));
  });

  test('recent applications keep no access codes and can be cleared', () async {
    final repository = MockApplicationRepository();
    final created = await repository.create(_draft());
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(recentApplicationsProvider.notifier).grant(created);
    expect(container.read(recentApplicationsProvider), hasLength(1));
    expect(
      container.read(recentApplicationsProvider).single.accessCode,
      isEmpty,
    );
    final recent = container.read(recentApplicationsProvider).single;
    expect(recent.address, created.address);
    expect(recent.studyMode, created.studyMode);
    expect(recent.fundingType, created.fundingType);

    container.read(recentApplicationsProvider.notifier).clear();
    expect(container.read(recentApplicationsProvider), isEmpty);
  });

  testWidgets('unified screen validates fields and opens existing form', (
    tester,
  ) async {
    await tester.pumpWidget(_app(repository: MockApplicationRepository()));

    expect(find.text('Предварительная проверка документов'), findsOneWidget);
    expect(find.text('Подать документы'), findsOneWidget);
    expect(find.text('Проверить заявление'), findsAtLeastNWidgets(2));
    await tester.scrollUntilVisible(
      find.text('Недавно открытые заявления'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Недавно открытые заявления'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('application-check-button')),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    await tester.tap(find.byKey(const Key('application-check-button')));
    await tester.pump();
    expect(find.text('Заполните обязательное поле'), findsNWidgets(2));

    await tester.scrollUntilVisible(
      find.byKey(const Key('application-create-button')),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.byKey(const Key('application-create-button')));
    await tester.pumpAndSettle();
    expect(find.byType(ApplicationFormScreen), findsOneWidget);
  });

  testWidgets('required documents block opens the existing documents screen', (
    tester,
  ) async {
    await tester.pumpWidget(_app(repository: MockApplicationRepository()));
    await tester.scrollUntilVisible(
      find.byKey(const Key('open-required-documents-button')),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    expect(find.text('Необходимые документы'), findsOneWidget);
    expect(
      find.text('Бакалавриат, магистратура, докторантура'),
      findsOneWidget,
    );
    final openDocuments = find.byKey(
      const Key('open-required-documents-button'),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(openDocuments);
    await tester.pumpAndSettle();
    expect(openDocuments.hitTestable(), findsOneWidget);
    await tester.tap(openDocuments);
    await tester.pumpAndSettle();

    expect(find.byType(DocumentsScreen), findsOneWidget);
  });

  testWidgets('invalid access is rejected without adding a recent item', (
    tester,
  ) async {
    final repository = MockApplicationRepository();
    final created = await repository.create(_draft());
    await tester.pumpWidget(_app(repository: repository));

    await tester.enterText(
      find.byKey(const Key('application-number-field')),
      created.number,
    );
    await tester.enterText(
      find.byKey(const Key('application-code-field')),
      'WRONG',
    );
    await tester.tap(find.byKey(const Key('application-check-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('application-access-error')), findsOneWidget);
    expect(find.byKey(ValueKey('recent-${created.number}')), findsNothing);
  });

  testWidgets('successful access opens details and grants session access', (
    tester,
  ) async {
    final repository = MockApplicationRepository();
    final created = await repository.create(_draft());
    await tester.pumpWidget(_app(repository: repository));

    await tester.enterText(
      find.byKey(const Key('application-number-field')),
      created.number,
    );
    await tester.enterText(
      find.byKey(const Key('application-code-field')),
      created.accessCode,
    );
    await tester.tap(find.byKey(const Key('application-check-button')));
    await tester.pumpAndSettle();
    expect(find.byType(ApplicationDetailsScreen), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(ValueKey('recent-${created.number}')),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(ValueKey('recent-${created.number}')), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('recent-${created.number}')));
    await tester.pumpAndSettle();
    expect(find.byType(ApplicationDetailsScreen), findsOneWidget);
  });

  for (final locale in const [Locale('ru'), Locale('kk'), Locale('en')]) {
    testWidgets('unified screen supports ${locale.languageCode}', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(repository: MockApplicationRepository(), locale: locale),
      );
      expect(find.byType(ApplicationsScreen), findsOneWidget);
      expect(
        find.byKey(const Key('application-create-button')),
        findsOneWidget,
      );
    });
  }

  testWidgets('unified screen lays out in landscape without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(repository: MockApplicationRepository(), size: const Size(900, 430)),
    );
    expect(tester.takeException(), isNull);
  });
}
