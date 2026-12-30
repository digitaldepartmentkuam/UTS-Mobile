import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/features/student/home/presentation/editable_dashboard_services.dart';

void main() {
  testWidgets(
    'appended services preserve saved indices and exclude selected modules',
    (tester) async {
      const storageKey = 'dashboard-service-slots-v1';
      const saved = ['4', '1', '-1', '0', '3'];
      SharedPreferences.setMockInitialValues({storageKey: saved});
      var opened = -1;
      Widget app() => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: EditableDashboardServices(
            modules: List.generate(
              7,
              (i) => DashboardModule(
                'Module $i',
                Icons.school_outlined,
                () => opened = i,
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(storageKey), saved);
      final first = find.byKey(const Key('dashboard-schedule-service'));
      await tester.tap(
        find.descendant(of: first, matching: find.byType(InkWell)).first,
      );
      expect(opened, 4);
      final empty = find.byKey(const Key('dashboard-syllabus-service'));
      await tester.tap(
        find.descendant(of: empty, matching: find.byType(InkWell)).first,
      );
      await tester.pumpAndSettle();
      for (final i in [0, 1, 3, 4]) {
        expect(find.widgetWithText(ListTile, 'Module $i'), findsNothing);
      }
      for (final i in [2, 5, 6]) {
        expect(find.widgetWithText(ListTile, 'Module $i'), findsOneWidget);
      }
      await tester.tap(find.widgetWithText(ListTile, 'Module 5'));
      await tester.pumpAndSettle();
      expect(prefs.getStringList(storageKey), ['4', '1', '5', '0', '3']);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: empty, matching: find.byType(InkWell)).first,
      );
      expect(opened, 5);
    },
  );

  testWidgets('remove, replace and restore a dashboard slot', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var opened = 0;
    Widget app() => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: EditableDashboardServices(
          modules: List.generate(
            5,
            (i) => DashboardModule(
              'Module $i',
              Icons.school_outlined,
              () => opened++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final slot = find.byKey(const Key('dashboard-schedule-service'));
    await tester.longPress(
      find.descendant(of: slot, matching: find.byType(InkWell)).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(
      find.descendant(of: slot, matching: find.byIcon(Icons.close)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(of: slot, matching: find.byIcon(Icons.add)),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: slot, matching: find.byType(InkWell)).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    // Only the removed module is offered; already installed modules stay out.
    expect(find.widgetWithText(ListTile, 'Module 3'), findsNothing);
    await tester.ensureVisible(find.widgetWithText(ListTile, 'Module 0'));
    await tester.tap(find.widgetWithText(ListTile, 'Module 0'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: slot, matching: find.byType(InkWell)).first,
    );
    expect(opened, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: slot, matching: find.text('Module 0')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
