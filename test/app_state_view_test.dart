// These widget tests use the same Material API as the app.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('compact state shows just the supplied icon and title', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppStateView(icon: Icons.inbox_outlined, title: 'Empty'),
        ),
      ),
    );
    expect(find.text('Empty'), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
  });

  testWidgets('action has a touch target and is disabled while busy', (
    tester,
  ) async {
    var calls = 0;
    Widget app(bool busy) => MaterialApp(
      home: Scaffold(
        body: AppStateView(
          icon: Icons.cloud_off_outlined,
          title: 'Connection',
          actionLabel: 'Retry',
          actionIcon: Icons.refresh,
          onAction: () => calls++,
          busy: busy,
        ),
      ),
    );
    await tester.pumpWidget(app(false));
    final button = find.byType(FilledButton);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    await tester.tap(button);
    expect(calls, 1);
    await tester.pumpWidget(app(true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(calls, 1);
  });

  for (final (locale, dark, size) in [
    ('ru', false, const Size(320, 600)),
    ('kk', true, const Size(640, 250)),
    ('en', true, const Size(320, 370)),
  ]) {
    testWidgets('full state scrolls in $locale with 200% text at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context)!;
                return AppStateView(
                  compact: false,
                  icon: Icons.lock_outline,
                  title: l10n.teacherRatingUnavailable,
                  description: l10n.teacherRatingGateway,
                  actionLabel: l10n.studentUiRetrySessionCheck,
                  onAction: () => calls++,
                  details: const Text('Details'),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final target = find.byType(FilledButton);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      expect(calls, 1);
      expect(find.text('Details'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
