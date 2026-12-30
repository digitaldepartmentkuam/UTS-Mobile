import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/widgets/remote_course_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final disabled in [false, true]) {
    testWidgets('section lifecycle, disabled animations: $disabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: disabled),
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    RemoteSection(
                      title: 'Section',
                      icon: Icons.description_outlined,
                      expanded: true,
                      children: const [SelectableText('Content'), TextField()],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 12; i++) {
        await tester.tap(find.text('Section'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Content'), i.isOdd ? findsOneWidget : findsNothing);
      }
      for (var i = 0; i < 24; i++) {
        await tester.tap(find.text('Section'));
        await tester.pump(const Duration(milliseconds: 25));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
      expect(find.text('Content'), findsOneWidget);
      // Also dispose the route while a reverse animation is still running.
      await tester.tap(find.text('Section'));
      await tester.pump(const Duration(milliseconds: 25));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
