import 'package:flutter_application_1/app/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final sheet in [false, true]) {
    testWidgets('the backdrop is 54% black (sheet=$sheet)', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Builder(
            builder: (value) {
              context = value;
              return const Scaffold();
            },
          ),
        ),
      );
      if (sheet) {
        showModalBottomSheet<void>(
          context: context,
          builder: (_) => const SizedBox(height: 100),
        );
      } else {
        showDialog<void>(context: context, builder: (_) => const AlertDialog());
      }
      await tester.pumpAndSettle();
      final barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, Colors.black54);
    });
  }
}
