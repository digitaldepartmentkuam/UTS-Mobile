import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/features/student/home/presentation/editable_dashboard_services.dart';

void main() {
  testWidgets('remove, replace and restore a dashboard slot', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var opened = 0;
    Widget app() => MaterialApp(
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
