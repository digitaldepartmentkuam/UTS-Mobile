import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/features/admissions/account/application/applicant_self_provider.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/applicant_profile_content.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/authenticated_applicant_shell.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/applicant_applications_content.dart';
import 'package:flutter_application_1/features/admissions/faq/application/faq_providers.dart';
import 'package:flutter_application_1/features/admissions/faq/presentation/faq_screen.dart';
import 'package:flutter_application_1/features/admissions/presentation/admissions_home_screen.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';
import 'package:flutter_application_1/features/support/presentation/support_hub_screen.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'admissions/mobile_lifecycle_test.dart' as lifecycle;
import 'helpers/localized_app.dart';
import 'support/notifications_fakes.dart';
import 'support/support_fakes.dart';

int _selected(WidgetTester tester) => tester
    .widget<FloatingGlassDock>(find.byType(FloatingGlassDock))
    .selectedIndex;

Future<void> _swipe(WidgetTester tester, double dx) async {
  await tester.dragFrom(const Offset(400, 300), Offset(dx, 0));
  await tester.pumpAndSettle();
}

/// Part of a swipe to the next tab takes the highlight of the dock along, and the header
/// stays: only its title changes, past the middle.
Future<void> _highlightFollows(
  WidgetTester tester,
  Key from,
  Key to, {
  required String title,
  required String next,
}) async {
  double x(Finder finder) => tester.getCenter(finder).dx;
  final highlight = find.descendant(
    of: find.byType(FloatingGlassDock),
    matching: find.byType(AnimatedPositioned),
  );
  final start = x(find.byKey(from)), end = x(find.byKey(to));
  final finger = await tester.startGesture(const Offset(600, 300));
  await finger.moveBy(const Offset(-40, 0));
  await finger.moveBy(const Offset(-200, 0));
  await tester.pump();
  expect(x(highlight), greaterThan(start + (end - start) * 0.2));
  expect(x(highlight), lessThan(end));
  final header = find.byType(UniversalAppBar);
  Finder titled(String text) =>
      find.descendant(of: header, matching: find.text(text));
  expect(tester.getTopLeft(header).dx, 0);
  expect(titled(title), findsOneWidget);
  expect(titled(next), findsNothing);
  await finger.moveBy(const Offset(-250, 0));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  expect(tester.getTopLeft(header).dx, 0);
  expect(titled(next), findsOneWidget);
  await finger.moveBy(const Offset(250, 0));
  await tester.pump(const Duration(milliseconds: 200));
  await finger.cancel();
  await tester.pumpAndSettle();
  expect(x(highlight), closeTo(start, 0.5));
  expect(titled(title), findsOneWidget);
  expect(titled(next), findsNothing);
}

/// Android reports a swipe from the edge of the screen.
Future<void> _systemSwipe(
  WidgetTester tester,
  String method, [
  double? progress,
]) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
  SystemChannels.backGesture.name,
  SystemChannels.backGesture.codec.encodeMethodCall(
    MethodCall(
      method,
      progress == null
          ? null
          : {
              'touchOffset': [5.0, 300.0],
              'progress': progress,
              'swipeEdge': 0,
            },
    ),
  ),
  (_) {},
);

/// [page] follows the finger and leaves.
Future<void> _swipesBack(WidgetTester tester, Finder page) async {
  await _systemSwipe(tester, 'startBackGesture', 0);
  await _systemSwipe(tester, 'updateBackGestureProgress', 0.25);
  await tester.pump();
  expect(
    tester.getTopLeft(page).dx,
    closeTo(tester.getSize(page).width / 4, 1),
  );
  await _systemSwipe(tester, 'commitBackGesture');
  await tester.pumpAndSettle();
  expect(page, findsNothing);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('applicant: tabs by a swipe, pages back by a swipe', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(lifecycle.ApplicantAuth()),
        applicantSelfProvider.overrideWith((ref) async => []),
        supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
        pushGatewayProvider.overrideWithValue(
          FakePushGateway(available: false),
        ),
        notificationsRepositoryProvider.overrideWithValue(
          FakeNotificationsRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(authStateProvider.notifier)
        .login('applicant', 'password');
    await tester.pumpWidget(
      localizedTestApp(
        container: container,
        locale: const Locale('ru'),
        home: const AuthenticatedApplicantShell(),
      ),
    );
    await tester.pumpAndSettle();
    // What has not been in sight is not built.
    expect(
      find.byType(ApplicantProfileContent, skipOffstage: false),
      findsNothing,
    );

    await _highlightFollows(
      tester,
      const ValueKey('applicant-tab-0'),
      const ValueKey('applicant-tab-1'),
      title: 'Главная',
      next: 'Заявки',
    );
    await _swipe(tester, 380);
    expect(_selected(tester), 0);
    await _swipe(tester, -380);
    expect(_selected(tester), 1);
    await _swipe(tester, -380);
    expect(_selected(tester), 2);
    expect(find.byType(ApplicantProfileContent), findsOneWidget);
    await _swipe(tester, -380);
    expect(_selected(tester), 2);

    await tester.tap(find.byKey(const Key('support-entry')));
    await tester.pumpAndSettle();
    await _swipesBack(tester, find.byType(SupportHubScreen));
    expect(_selected(tester), 2);
  });

  testWidgets('guest: tabs by a swipe, pages back by a swipe', (tester) async {
    final container = ProviderContainer(
      overrides: [faqProvider.overrideWith((ref) async => [])],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      localizedTestApp(
        container: container,
        locale: const Locale('ru'),
        home: const AdmissionsHomeScreen(),
      ),
    );
    await tester.pumpAndSettle();
    final faq = find.text('Частые вопросы');
    await tester.drag(
      find.byKey(const PageStorageKey('admissions-home-scroll')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    await tester.tap(faq);
    await tester.pumpAndSettle();
    await _swipesBack(tester, find.byType(FaqScreen));

    expect(find.byType(ApplicantApplicationsContent), findsNothing);
    await _highlightFollows(
      tester,
      const Key('admissions-tab-home'),
      const Key('admissions-tab-applications'),
      title: 'Абитуриент',
      next: 'Заявки',
    );
    await _swipe(tester, -380);
    expect(_selected(tester), 1);
    expect(find.byType(ApplicantApplicationsContent), findsOneWidget);
    await _swipe(tester, 380);
    expect(_selected(tester), 0);
    expect(find.byType(ApplicantApplicationsContent), findsNothing);
  });
}
