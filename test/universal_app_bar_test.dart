import 'package:flutter_application_1/app/app_header_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/notifications_fakes.dart';

class _GuestAuth extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();
}

class _StudentAuth extends AuthController {
  @override
  AuthState build() =>
      const AuthState.authenticated(AuthUser(userType: 'STUDENT'));
}

Widget _app(
  AuthController Function() auth, {
  bool showNotifications = true,
  bool showSupport = true,
}) => ProviderScope(
  overrides: [
    authStateProvider.overrideWith(auth),
    notificationsRepositoryProvider.overrideWithValue(
      FakeNotificationsRepository()..unreadOverride = 7,
    ),
  ],
  child: MaterialApp(
    builder: (_, child) => AppHeaderActions(child: child!),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      appBar: UniversalAppBar(
        title: const Text('Page'),
        showNotifications: showNotifications,
        showSupport: showSupport,
      ),
    ),
  ),
);

void main() {
  testWidgets('guests do not see header notifications', (tester) async {
    await tester.pumpWidget(_app(_GuestAuth.new));
    expect(find.byKey(const Key('notification-bell')), findsNothing);
  });

  for (final (notifications, support) in [
    (true, false),
    (false, true),
    (false, false),
  ]) {
    testWidgets(
      'header honors notifications=$notifications and support=$support independently',
      (tester) async {
        await tester.pumpWidget(
          _app(
            _StudentAuth.new,
            showNotifications: notifications,
            showSupport: support,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('notification-bell')).hitTestable(),
          findsNWidgets(notifications ? 1 : 0),
        );
        expect(
          find.byKey(const Key('support-entry')).hitTestable(),
          findsNWidgets(support ? 1 : 0),
        );
      },
    );
  }

  testWidgets('students see the unread count and can open the inbox', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_StudentAuth.new));
    await tester.pumpAndSettle();
    final bell = find.byKey(const Key('notification-bell'));
    expect(bell, findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(tester.getSize(bell), const Size.square(48));
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
  });

  testWidgets('the iOS back swipe returns from the inbox to its source', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_StudentAuth.new));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notification-bell')));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.text('Page'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('back is shown only when the page can close', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authStateProvider.overrideWith(_GuestAuth.new)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(
                        appBar: UniversalAppBar(title: Text('Inner')),
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('universal-header-back')), findsNothing);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('universal-header-back')), findsOneWidget);
    final back = find.byKey(const Key('universal-header-back'));
    expect(tester.getSize(back), const Size.square(48));
    final chevron = find.descendant(
      of: back,
      matching: find.byIcon(Icons.chevron_left_rounded),
    );
    expect(chevron, findsOneWidget);
    expect(tester.widget<Icon>(chevron).size, 24);
    expect(find.byType(BackButton), findsNothing);

    await tester.tap(find.byKey(const Key('universal-header-back')));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.byKey(const Key('universal-header-back')), findsNothing);
  });

  testWidgets('explicit back and custom actions work on a root page', (
    tester,
  ) async {
    var backs = 0;
    var searches = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            appBar: UniversalAppBar(
              title: const Text('Module'),
              showNotifications: false,
              onBack: () => backs++,
              actions: [
                IconButton(
                  onPressed: () => searches++,
                  icon: const Icon(Icons.search),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final back = find.byKey(const Key('universal-header-back'));
    expect(back, findsOneWidget);
    await tester.tap(back);
    await tester.tap(find.byIcon(Icons.search));
    expect(backs, 1);
    expect(searches, 1);
  });
}
