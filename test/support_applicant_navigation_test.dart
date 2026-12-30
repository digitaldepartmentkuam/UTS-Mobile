import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/features/admissions/account/application/applicant_self_provider.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/authenticated_applicant_shell.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';
import 'package:flutter_application_1/features/support/presentation/support_hub_screen.dart';

import 'admissions/mobile_lifecycle_test.dart' as lifecycle;
import 'helpers/localized_app.dart';
import 'support/notifications_fakes.dart';
import 'support/support_fakes.dart';

class _Auth extends lifecycle.ApplicantAuth {
  Completer<AuthUser>? profile;
  @override
  Future<AuthUser> getCurrentUser() =>
      profile?.future ?? super.getCurrentUser();
}

void main() {
  testWidgets(
    'guest support login opens the target once inside the applicant shell',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = _Auth();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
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
      await container.read(authStateProvider.notifier).checkSession();
      await tester.pumpWidget(
        localizedTestApp(container: container, home: const SupportHubScreen()),
      );

      await tester.tap(find.byKey(const Key('support-hub-chat')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('auth-username-field')),
        'applicant',
      );
      await tester.enterText(
        find.byKey(const Key('auth-password-field')),
        'password',
      );
      final submit = find.byKey(const Key('auth-login-button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(auth.logins, ['applicant']);
      expect(find.byType(AuthenticatedApplicantShell), findsOneWidget);
      expect(find.byType(SupportHubScreen), findsOneWidget);
      expect(container.read(notificationNavigationProvider), isNull);
      final support = tester.element(find.byType(SupportHubScreen));
      expect(
        Navigator.of(support),
        isNot(same(Navigator.of(support, rootNavigator: true))),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsNothing);
      expect(find.byType(AuthenticatedApplicantShell), findsOneWidget);
    },
  );

  testWidgets(
    'Applicant support entry, profile, badge and session-checked Push share Student routes',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = _Auth();
      final gateway = FakePushGateway(currentToken: null);
      final support = FakeSupportRepository(
        conversation: supportConversation(unread: 2),
      );
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          applicantSelfProvider.overrideWith((ref) async => []),
          supportRepositoryProvider.overrideWithValue(support),
          pushGatewayProvider.overrideWithValue(gateway),
          notificationsRepositoryProvider.overrideWithValue(
            FakeNotificationsRepository(),
          ),
        ],
      );
      addTearDown(c.dispose);
      await c.read(authStateProvider.notifier).login('applicant', 'password');
      await tester.pumpWidget(
        localizedTestApp(
          container: c,
          home: const AuthenticatedApplicantShell(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('support-entry')), findsOneWidget);
      expect(find.text('2'), findsWidgets);
      await tester.tap(find.byKey(const Key('support-entry')));
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(SupportHubScreen))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('applicant-tab-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-support')), findsOneWidget);

      final before = support.stateCalls;
      gateway.foreground.add(
        const PushMessage(title: 'Reply', body: 'New', link: '/home/support'),
      );
      await tester.pumpAndSettle();
      expect(support.stateCalls, greaterThan(before));
      auth.profile = Completer<AuthUser>();
      gateway.opened.add(
        const PushMessage(title: 'Reply', body: 'New', link: '/home/support'),
      );
      await tester.pump();
      expect(find.byType(SupportHubScreen), findsNothing);
      auth.profile!.complete(
        const AuthUser(userType: 'APPLICANT', username: 'applicant'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsOneWidget);
      gateway.opened.add(
        const PushMessage(title: 'Reply', body: 'New', link: '/home/support'),
      );
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(SupportHubScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsNothing);

      auth.profile = Completer<AuthUser>();
      gateway.opened.add(
        const PushMessage(title: 'Reply', body: 'New', link: '/home/support'),
      );
      await tester.pump();
      auth.profile!.completeError(
        const AuthFailure(AuthFailureType.sessionExpired),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SupportHubScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );
}
