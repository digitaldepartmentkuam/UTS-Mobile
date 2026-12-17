// Match the Material dialog and buttons used by the application.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/core/platform/mobile_host_channel.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/app_exit_scope.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'each confirmation removes the Android task after resume and restart',
    (tester) async {
      final exits = <MethodCall>[];
      final systemCalls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        mobileHostChannel,
        (call) async {
          exits.add(call);
          return null;
        },
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          systemCalls.add(call);
          return null;
        },
      );
      const app = MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppExitScope(canPop: true, child: Scaffold()),
      );
      final dialog = find.byKey(const Key('app-exit-dialog'));

      Future<void> confirmExit(int expectedExits) async {
        expect(dialog, findsNothing);
        expect(exits, hasLength(expectedExits - 1));
        expect(await tester.binding.handlePopRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(dialog, findsOneWidget);
        expect(exits, hasLength(expectedExits - 1));
        await tester.tap(
          find.descendant(of: dialog, matching: find.text('Close')),
        );
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
        expect(exits, hasLength(expectedExits));
        expect(exits.last.method, 'finishAndRemoveTask');
        expect(exits.last.arguments, isNull);
        expect(
          systemCalls.where((call) => call.method == 'SystemNavigator.pop'),
          isEmpty,
        );
      }

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      await confirmExit(1);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      await confirmExit(2);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      await confirmExit(3);
    },
  );

  for (final language in ['ru', 'kk', 'en']) {
    for (final brightness in Brightness.values) {
      testWidgets('exit confirmation fits $language in $brightness at 200%', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final locale = Locale(language);
        final l10n = lookupAppLocalizations(locale);
        final theme = ThemeData(brightness: brightness);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: const AppExitScope(canPop: true, child: Scaffold()),
          ),
        );
        await tester.pumpAndSettle();
        await Future.wait([
          tester.binding.handlePopRoute(),
          tester.binding.handlePopRoute(),
        ]);
        await tester.pumpAndSettle();

        final dialog = find.byKey(const Key('app-exit-dialog'));
        expect(dialog, findsOneWidget);
        final glass = find.descendant(
          of: dialog,
          matching: find.byType(StudentGlassCard),
        );
        expect(glass, findsOneWidget);
        expect(
          tester.widget<StudentGlassCard>(glass).color,
          brightness == Brightness.dark
              ? theme.colorScheme.surfaceContainerHigh
              : Color.alphaBlend(AppColors.glassSurface, AppColors.background),
        );
        expect(find.byIcon(Icons.power_settings_new_rounded), findsOneWidget);
        expect(find.text(l10n.appExitTitle), findsOneWidget);
        expect(find.text(l10n.appExitDescription), findsOneWidget);
        final confirm = find.widgetWithText(FilledButton, l10n.studentUiClose);
        expect(
          tester
              .widget<FilledButton>(confirm)
              .style!
              .backgroundColor!
              .resolve({}),
          AppColors.primary,
        );
        expect(
          find.widgetWithText(TextButton, l10n.studentUiCancel).hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        expect(await tester.binding.handlePopRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
      });
    }
  }
}
