import 'package:flutter_application_1/features/auth/data/auth_dto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_edit_forms.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

class _AuthRepo implements AuthRepository {
  AuthUser user = const AuthUser(
    userType: 'STUDENT',
    username: 'student.test',
    phoneNumber: '77001234567',
  );
  int updateCalls = 0;
  int meCalls = 0;
  AuthFailure? meFailure;
  AuthProfileUpdate? lastUpdate;

  @override
  Future<void> clearLocalSession() async {}
  @override
  Future<AuthUser> getCurrentUser() async {
    meCalls++;
    if (meFailure case final failure?) throw failure;
    return user;
  }

  @override
  Future<AuthUser?> restoreSession() async => user;
  @override
  Future<AuthUser> login(String username, String password) async => user;
  @override
  Future<void> logout() async {}
  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {
    updateCalls++;
    lastUpdate = update;
  }

  @override
  Future<List<MobileSession>> getMobileSessions() async => const [];
  @override
  Future<void> revokeMobileSession(String sessionIdEnc) async {}
  @override
  Future<void> logoutAll(String currentPassword) async {}
  @override
  Future<void> logoutOthers(String currentPassword) async {}
}

Future<(ProviderContainer, _AuthRepo)> _pumpDetails(WidgetTester tester) async {
  final repository = _AuthRepo();
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
  await container.read(authStateProvider.notifier).checkSession();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ProfileDetailsSheet(user: repository.user)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, repository);
}

Future<(ProviderContainer, _AuthRepo)> _pumpPassword(
  WidgetTester tester,
) async {
  final repository = _AuthRepo();
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
  await container.read(authStateProvider.notifier).checkSession();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ChangePasswordSheet()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, repository);
}

void main() {
  test('validates usernames and Kazakhstan phone format', () {
    expect(isValidProfileUsername('abc'), isFalse);
    expect(isValidProfileUsername('student.test_1-ok'), isTrue);
    expect(isValidProfileUsername('студент'), isFalse);
    expect(isValidProfilePhone('+77001234567'), isTrue);
    expect(isValidProfilePhone('77001234567'), isFalse);
    expect(isValidProfilePhone('+7800123'), isFalse);
    expect(phoneForApi('+77001234567'), '77001234567');
  });

  testWidgets('rejects invalid username and phone without PATCH', (
    tester,
  ) async {
    final (container, repository) = await _pumpDetails(tester);
    addTearDown(container.dispose);
    await tester.enterText(
      find.byKey(const Key('profile-username-field')),
      'абв',
    );
    await tester.enterText(
      find.byKey(const Key('profile-phone-field')),
      '+712',
    );
    await tester.tap(find.byKey(const Key('profile-data-save')));
    await tester.pump();
    expect(repository.updateCalls, 0);
    expect(find.textContaining('four'), findsOneWidget);
    expect(find.textContaining('+7XXXXXXXXXX'), findsOneWidget);
  });

  testWidgets('does not PATCH when profile fields are unchanged', (
    tester,
  ) async {
    final (container, repository) = await _pumpDetails(tester);
    addTearDown(container.dispose);
    await tester.tap(find.byKey(const Key('profile-data-save')));
    await tester.pumpAndSettle();
    expect(repository.updateCalls, 0);
    expect(find.text('No changes'), findsOneWidget);
  });

  testWidgets('sends only a changed phone without plus', (tester) async {
    final (container, repository) = await _pumpDetails(tester);
    addTearDown(container.dispose);
    repository.user = const AuthUser(
      userType: 'STUDENT',
      username: 'student.test',
      phoneNumber: '77007654321',
    );
    await tester.enterText(
      find.byKey(const Key('profile-phone-field')),
      '+77007654321',
    );
    await tester.tap(find.byKey(const Key('profile-data-save')));
    await tester.pumpAndSettle();
    expect(repository.updateCalls, 1);
    expect(repository.lastUpdate?.toJson(), {'phoneNumber': '77007654321'});
  });

  testWidgets('requires matching passwords and never sends confirmation', (
    tester,
  ) async {
    final (container, repository) = await _pumpPassword(tester);
    addTearDown(container.dispose);
    await tester.enterText(
      find.byKey(const Key('profile-current-password')),
      'current-secret',
    );
    await tester.enterText(
      find.byKey(const Key('profile-new-password')),
      'new-secret',
    );
    await tester.enterText(
      find.byKey(const Key('profile-confirm-password')),
      'different',
    );
    await tester.tap(find.byKey(const Key('profile-password-save')));
    await tester.pump();
    expect(repository.updateCalls, 0);
    expect(find.text('Passwords do not match'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('profile-confirm-password')),
      'new-secret',
    );
    await tester.tap(find.byKey(const Key('profile-password-save')));
    await tester.pumpAndSettle();
    expect(repository.updateCalls, 1);
    expect(repository.lastUpdate?.toJson(), {
      'currentPassword': 'current-secret',
      'newPassword': 'new-secret',
    });
    expect(repository.lastUpdate?.toJson(), isNot(contains('confirmPassword')));
  });

  testWidgets(
    'clears passwords and ends session without profile synchronization',
    (tester) async {
      final (container, repository) = await _pumpPassword(tester);
      addTearDown(container.dispose);
      repository
        ..meCalls = 0
        ..meFailure = const AuthFailure(AuthFailureType.timeout);

      final passwordControllers =
          [
                'profile-current-password',
                'profile-new-password',
                'profile-confirm-password',
              ]
              .map(
                (key) => tester
                    .widget<TextFormField>(
                      find.descendant(
                        of: find.byKey(Key(key)),
                        matching: find.byType(TextFormField),
                      ),
                    )
                    .controller!,
              )
              .toList();

      await tester.enterText(
        find.byKey(const Key('profile-current-password')),
        'current-secret',
      );
      await tester.enterText(
        find.byKey(const Key('profile-new-password')),
        'new-secret',
      );
      await tester.enterText(
        find.byKey(const Key('profile-confirm-password')),
        'new-secret',
      );
      await tester.tap(find.byKey(const Key('profile-password-save')));
      await tester.pumpAndSettle();

      expect(repository.updateCalls, 1);
      expect(repository.meCalls, 0);
      expect(
        container.read(authStateProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(
        find.byKey(const Key('profile-password-sync-pending')),
        findsNothing,
      );
      for (final controller in passwordControllers) {
        expect(controller.text, isEmpty);
      }

      expect(repository.updateCalls, 1);
      expect(repository.meCalls, 0);
    },
  );
}
