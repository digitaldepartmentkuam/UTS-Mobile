import 'package:flutter/material.dart';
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

Widget _app(AuthController Function() auth) => ProviderScope(
  overrides: [
    authStateProvider.overrideWith(auth),
    notificationsRepositoryProvider.overrideWithValue(
      FakeNotificationsRepository()..unreadOverride = 7,
    ),
  ],
  child: const MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(appBar: UniversalAppBar(title: Text('Page'))),
  ),
);

void main() {
  testWidgets('guests do not see header notifications', (tester) async {
    await tester.pumpWidget(_app(_GuestAuth.new));
    expect(find.byKey(const Key('notification-bell')), findsNothing);
  });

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

    await tester.tap(find.byKey(const Key('universal-header-back')));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.byKey(const Key('universal-header-back')), findsNothing);
  });
}
