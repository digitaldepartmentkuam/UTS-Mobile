import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/auth/presentation/auth_error_localization.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

class PausedAuth extends AuthController {
  PausedAuth({this.profileSync = false});
  final bool profileSync;
  int calls = 0;
  @override
  AuthState build() {
    final until = DateTime.now().toUtc().add(const Duration(seconds: 1));
    return profileSync
        ? AuthState.profileSyncFailed(AuthMessage.rateLimited, retryAt: until)
        : AuthState.error(AuthMessage.rateLimited, retryAt: until);
  }

  @override
  Future<AuthUser?> retryLoginProfileSync() async {
    calls++;
    return null;
  }

  @override
  Future<AuthUser?> login(String username, String password) async {
    calls++;
    return null;
  }
}

void main() {
  for (final profileSync in [false, true]) {
    for (final locale in ['ru', 'kk', 'en']) {
      testWidgets(
        'cooldown expires without automatic retry ($locale, profile=$profileSync)',
        (tester) async {
          final auth = PausedAuth(profileSync: profileSync);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [authStateProvider.overrideWith(() => auth)],
              child: MaterialApp(
                locale: Locale(locale),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const LoginScreen(restoreSession: false),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final button = find.byKey(
            Key(profileSync ? 'auth-profile-sync-retry' : 'auth-login-button'),
          );
          expect(tester.widget<FilledButton>(button).onPressed, isNull);
          final notice = find.byType(AuthRetryNotice);
          final context = tester.element(notice);
          expect(
            find.text(AppLocalizations.of(context)!.authRetryAfter(1)),
            findsOneWidget,
          );
          if (!profileSync) {
            await tester.enterText(
              find.byKey(const Key('auth-username-field')),
              'test-student',
            );
            await tester.enterText(
              find.byKey(const Key('auth-password-field')),
              'test-password',
            );
            await tester.testTextInput.receiveAction(TextInputAction.done);
          }
          expect(auth.calls, 0);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 1100)),
          );
          await tester.pump(const Duration(seconds: 1));
          expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
          expect(auth.calls, 0);
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pump();
          expect(auth.calls, 1);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
