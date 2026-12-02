import 'package:flutter_application_1/features/student/profile/data/person_card_dto.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_repository.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_detail_screens.dart';

class _PhoneAuth extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    AuthUser(
      userType: 'STUDENT',
      username: 'student',
      phoneNumber: '+77011234567',
    ),
  );
}

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    AuthUser(
      userType: 'STUDENT',
      username: 'student',
      phoneNumber: '77011234567',
    ),
  );
}

class _RecordingCard implements PersonCardRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  Map<String, Object?>? saved;

  @override
  Future<PersonCard> getMine() async => PersonCardDto.fromJson({
    'state': 'Incomplete',
    'can': {'editContacts': true},
    'contacts': {'email': 'ali@example.test'},
  });

  @override
  Future<PersonCard> saveContacts(CardUpdate<CardContacts> update) async {
    saved = cardRequest(update.current.toRequestJson(), update.changes);
    return getMine();
  }
}

class _Card extends PersonCardController {
  @override
  Future<PersonCard> build() async => PersonCardDto.fromJson({
    'fullName': 'Test Student',
    'state': 'Incomplete',
    'can': {'editContacts': true},
    'contacts': {
      'email': 'ali@example.test',
      'phone': '77011234567',
      'vk': 'ali',
      'relatives': [
        {'kind': 'Mother', 'fullName': 'Алия', 'contact': '+77010000000'},
      ],
    },
  });
}

void main() {
  testWidgets('each contact field opens its own dialog', (tester) async {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(_Auth.new),
        personCardProvider.overrideWith(_Card.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: ProfileContactsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Изменить контакты'), findsNothing);
    expect(find.text('Электронная почта'), findsOneWidget);

    await tester.tap(find.byKey(const Key('contact-field-email')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(Dialog), matching: find.text('VK')),
      findsNothing,
    );

    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('contact-relative-0')),
      300,
    );
    expect(find.text('Алия · +77010000000'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Добавить контактное лицо'), 300);
    await tester.tap(find.text('Добавить контактное лицо'));
    await tester.pumpAndSettle();
    expect(find.text('Новое контактное лицо'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      ),
      findsNWidgets(2),
    );
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Дополнительная почта'),
      ),
      findsNothing,
    );
  });

  testWidgets('saving a contact keeps the account phone', (tester) async {
    final card = _RecordingCard();
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(_PhoneAuth.new),
        personCardRepositoryProvider.overrideWithValue(card),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: ProfileContactsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('contact-field-email')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(card.saved?['phone'], '77011234567');
    expect(card.saved?['email'], 'ali@example.test');
  });
}
