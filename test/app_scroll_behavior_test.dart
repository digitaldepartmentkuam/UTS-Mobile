import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/app_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Android overscroll has no stretch and still refreshes', (
    tester,
  ) async {
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        scrollBehavior: const AppScrollBehavior(),
        home: Scaffold(
          body: RefreshIndicator(
            onRefresh: () async => refreshes++,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [Text('short')],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);

    await tester.fling(find.text('short'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });
}
