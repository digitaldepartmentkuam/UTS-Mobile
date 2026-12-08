import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';

void main() {
  for (final size in [
    const Size(320, 640),
    const Size(844, 390),
    const Size(768, 1024),
    const Size(1440, 900),
  ]) {
    testWidgets('shared cards and dock at $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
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
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StudentGlassCard(
                  key: Key('short'),
                  child: Padding(padding: EdgeInsets.all(16), child: Text('—')),
                ),
                const StudentGlassCard(
                  key: Key('long'),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('A longer description that should wrap'),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: FloatingGlassDock(
                    tabs: [
                      for (final name in ['Главная', 'Учёба', 'Профиль'])
                        GlassDockTab(
                          label: name,
                          icon: (color, _) =>
                              Icon(Icons.home_outlined, color: color),
                        ),
                    ],
                    selectedIndex: 0,
                    onSelected: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('short'))).width,
        tester.getSize(find.byKey(const Key('long'))).width,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
