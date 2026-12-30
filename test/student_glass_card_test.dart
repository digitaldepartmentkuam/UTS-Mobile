import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a card keeps its colour while the list is stretched', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: const [StudentGlassCard(child: SizedBox(height: 120))],
            ),
          ),
        ),
      ),
    );

    Future<Color> cardColour() async {
      late ByteData pixels;
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage();
        pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        image.dispose();
      });
      const offset = (80 * 400 + 200) * 4;
      return Color.fromARGB(
        pixels.getUint8(offset + 3),
        pixels.getUint8(offset),
        pixels.getUint8(offset + 1),
        pixels.getUint8(offset + 2),
      );
    }

    final resting = await cardColour();
    final cardHeight = tester.getRect(find.byType(StudentGlassCard)).height;
    final gesture = await tester.startGesture(const Offset(200, 300));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 200));
    await tester.pump(const Duration(milliseconds: 100));

    // The native stretch stays; only the colour change is gone.
    expect(
      tester.getRect(find.byType(StudentGlassCard)).height,
      greaterThan(cardHeight),
    );
    expect(await cardColour(), resting);
    await gesture.up();
    await tester.pumpAndSettle();
  });
}
