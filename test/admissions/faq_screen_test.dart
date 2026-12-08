import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/faq/application/faq_providers.dart';
import 'package:flutter_application_1/features/admissions/faq/domain/faq_item.dart';
import 'package:flutter_application_1/features/admissions/faq/presentation/faq_screen.dart';

void main() {
  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(844, 390),
    const Size(768, 1024),
    const Size(1440, 900),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('FAQ empty search fits $size text $scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              faqProvider.overrideWith(
                (ref) async => const [
                  FaqItem(
                    id: 'one',
                    category: FaqCategory.admission,
                    question:
                        'Long question about admission and required documents',
                    answer: 'Answer with multiple lines.\\nSecond line.',
                  ),
                ],
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('ru')],
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const FaqScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'no match');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final empty = find.text('По вашему запросу ничего не найдено');
        await tester.ensureVisible(empty);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = const FakeViewPadding(bottom: 200);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets('FAQ can expand collapse filter and rebuild answers', (
    tester,
  ) async {
    const items = [
      FaqItem(
        id: 'tuition',
        category: FaqCategory.tuition,
        question: 'Tuition question',
        answer: 'Tuition answer',
      ),
      FaqItem(
        id: 'documents',
        category: FaqCategory.documents,
        question: 'Documents question',
        answer: 'Documents answer',
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [faqProvider.overrideWith((ref) async => items)],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ru')],
          home: const FaqScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.text('Tuition question'));
      await tester.tap(find.text('Tuition question'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.enterText(find.byType(TextField), 'Documents');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Documents question'));
    await tester.tap(find.text('Documents question'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
