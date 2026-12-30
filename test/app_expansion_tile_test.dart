import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/app_expansion_tile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('nested sections restore expansion and keyed scroll separately', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AppExpansionTile(
              key: PageStorageKey('outer'),
              initiallyExpanded: true,
              title: Text('Outer'),
              children: [
                AppExpansionTile(
                  key: PageStorageKey('inner'),
                  title: Text('Inner'),
                  children: [
                    SelectableText('Selectable'),
                    SizedBox(
                      height: 100,
                      child: SingleChildScrollView(
                        key: PageStorageKey('offset'),
                        primary: false,
                        child: SizedBox(height: 500, child: Text('Scrollable')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Inner'));
    await tester.pumpAndSettle();
    final scroll = find.descendant(
      of: find.byKey(const PageStorageKey('offset')),
      matching: find.byType(Scrollable),
    );
    await tester.drag(scroll, const Offset(0, -80));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scroll).position.pixels;
    expect(offset, greaterThan(0));

    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('Inner'));
      await tester.pumpAndSettle();
      expect(find.text('Selectable'), findsNothing);
      await tester.tap(find.text('Inner'));
      await tester.pumpAndSettle();
      expect(tester.state<ScrollableState>(scroll).position.pixels, offset);
      expect(tester.takeException(), isNull);
    }
    // The outer tile's bool must not overwrite the inner tile's stored bool.
    await tester.tap(find.text('Outer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outer'));
    await tester.pumpAndSettle();
    expect(find.text('Selectable'), findsOneWidget);
    expect(tester.takeException(), isNull);
    for (final tile in tester.widgetList<ExpansionTile>(
      find.byType(ExpansionTile),
    )) {
      expect(tile.shape, const Border());
      expect(tile.collapsedShape, const Border());
      expect(tile.maintainState, isFalse);
    }
  });
}
