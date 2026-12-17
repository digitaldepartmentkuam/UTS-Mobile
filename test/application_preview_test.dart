import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_preview_builder.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_preview_data.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_form_screen.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_preview_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

ApplicationPreviewData _previewData({String suffix = ''}) =>
    ApplicationPreviewData(
      university: 'Демонстрационный университет$suffix',
      rectorFullName: 'ФИО ректора уточняется',
      fullName: 'Тестовый Заявитель$suffix',
      phone: '+0 000 000 00 00',
      email: 'demo@example.test$suffix',
      educationLevel: 'Бакалавриат',
      programName: 'Демонстрационная образовательная программа$suffix',
      programCode: 'DEMO-001',
      studyMode: 'Очная',
      fundingType: 'Платное обучение',
      applicationDate: DateTime(2026, 3, 7),
      address: 'Демонстрационный адрес$suffix',
    );

Widget _previewApp(ApplicationPreviewData data) => ProviderScope(
  child: MaterialApp(
    locale: const Locale('ru'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: ApplicationPreviewScreen(data: data),
  ),
);

Widget _formApp() => const ProviderScope(
  child: MaterialApp(
    locale: Locale('ru'),
    supportedLocales: [Locale('ru'), Locale('kk'), Locale('en')],
    localizationsDelegates: [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    home: ApplicationFormScreen(),
  ),
);

void main() {
  test('builder substitutes values and formats the Russian document', () {
    final data = _previewData();
    final l10n = lookupAppLocalizations(const Locale('ru'));
    final document = ApplicationPreviewBuilder.buildDocument(data, l10n);

    expect(document.formattedDate, '07.03.2026');
    expect(document.title, 'ЗАЯВЛЕНИЕ');
    expect(document.plainText, contains(data.university));
    expect(document.plainText, contains(data.fullName));
    expect(document.plainText, contains(data.address));
    expect(document.plainText, contains(data.programCode));
    expect(document.plainText, contains(data.programName));
    expect(document.plainText, contains('Форма обучения: Очная.'));
    expect(ApplicationPreviewBuilder.build(data, l10n), document.plainText);
  });

  test('preview translates document labels while keeping applicant data', () {
    final data = _previewData();
    for (final (language, title) in [('kk', 'ӨТІНІШ'), ('en', 'APPLICATION')]) {
      final l10n = lookupAppLocalizations(Locale(language));
      final document = ApplicationPreviewBuilder.buildDocument(data, l10n);
      expect(document.title, title);
      expect(document.plainText, contains(data.fullName));
      expect(document.plainText, contains(data.programCode));
    }
  });

  testWidgets('preview renders an A4 page fitted to the viewport', (
    tester,
  ) async {
    await tester.pumpWidget(_previewApp(_previewData()));
    await tester.pump();

    final size = tester.getSize(find.byKey(const Key('application-a4-page-1')));
    expect(size.width / size.height, closeTo(210 / 297, 0.002));
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('ЗАЯВЛЕНИЕ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zoom buttons update and reset scale', (tester) async {
    await tester.pumpWidget(_previewApp(_previewData()));

    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('preview-zoom-in')));
    await tester.pump();
    expect(find.text('125%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('preview-zoom-reset')));
    await tester.pump();
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('long values use a continuation page without overflow', (
    tester,
  ) async {
    final longValue = ' — очень длинное демонстрационное значение' * 8;
    await tester.pumpWidget(_previewApp(_previewData(suffix: longValue)));
    await tester.pump();

    expect(find.byKey(const Key('application-a4-page-2')), findsOneWidget);
    expect(find.text('ПРОДОЛЖЕНИЕ К ЗАЯВЛЕНИЮ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('form blocks incomplete steps', (tester) async {
    await tester.pumpWidget(_formApp());

    await tester.tap(find.text('Далее').hitTestable());
    await tester.pump();

    expect(find.text('Заполните обязательное поле'), findsWidgets);
    expect(
      find.byKey(const Key('application-preview-button')).hitTestable(),
      findsNothing,
    );
  });

  testWidgets('completed form opens preview and preserves data on return', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_formApp());

    await tester.tap(find.byKey(const Key('application-program-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Демо: программа бакалавриата').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Далее').hitTestable());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('application-last-name-field')),
      'Тестовая',
    );
    await tester.enterText(
      find.byKey(const Key('application-first-name-field')),
      'Анкета',
    );
    await tester.enterText(
      find.byKey(const Key('application-phone-field')),
      '+0 000 000',
    );
    await tester.enterText(
      find.byKey(const Key('application-email-field')),
      'form@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('application-address-field')),
      'Демонстрационный адрес',
    );

    await tester.ensureVisible(
      find.byKey(const Key('application-study-mode-field')),
    );
    await tester.tap(find.byKey(const Key('application-study-mode-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Очная').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('application-funding-type-field')),
    );
    await tester.tap(find.byKey(const Key('application-funding-type-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Платное обучение').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Далее').hitTestable());
    await tester.tap(find.text('Далее').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Далее').hitTestable());
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('application-preview-button')),
    );
    await tester.tap(find.byKey(const Key('application-preview-button')));
    await tester.pumpAndSettle();
    expect(find.byType(ApplicationPreviewScreen), findsOneWidget);
    expect(find.textContaining('Тестовая Анкета'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('application-first-name-field')),
          )
          .controller
          ?.text,
      'Анкета',
    );
  });
}
