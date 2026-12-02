import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_detail_screens.dart';

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    AuthUser(userType: 'STUDENT', username: 'student'),
  );
}

class _Card extends PersonCardController {
  _Card(this.json);

  final Map<String, Object?> json;

  @override
  Future<PersonCard> build() async => PersonCard.fromJson(json);
}

Future<void> _pump(WidgetTester tester, Map<String, Object?> json) async {
  final container = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith(_Auth.new),
      personCardProvider.overrideWith(() => _Card(json)),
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
        home: ProfilePersonalDataScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('approval gaps follow the server missing list', (tester) async {
    await _pump(tester, {
      'state': 'Incomplete',
      'can': {'editPersonal': true},
      'missing': ['personal.birthDate', 'document.number'],
      'personal': {'firstNameLatin': 'Ali'},
    });

    expect(
      find.textContaining('Сейчас не хватает: дата рождения'),
      findsOneWidget,
    );
    expect(find.textContaining('Сейчас не хватает: фамилия'), findsNothing);
    expect(find.textContaining('номер документа'), findsNothing);
  });

  testWidgets('student fills personal data until it waits for approval', (
    tester,
  ) async {
    await _pump(tester, {
      'state': 'Incomplete',
      'can': {'editPersonal': true, 'writeNote': true},
      'personal': {'firstNameLatin': 'Ali'},
    });

    expect(find.textContaining('Сейчас не хватает:'), findsOneWidget);
    expect(find.textContaining('personal.birthDate'), findsNothing);
    expect(find.textContaining('фамилия латиницей'), findsOneWidget);
    expect(find.text('Заполнить личные данные'), findsNothing);

    await tester.tap(find.byKey(const Key('personal-field-last-name')));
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
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Дата рождения'),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester, {
      'state': 'Waiting',
      'can': {'editPersonal': true, 'writeNote': true},
      'personal': {
        'lastNameLatin': 'Aliyev',
        'firstNameLatin': 'Ali',
        'hasIin': true,
        'birthDate': '2005-01-02',
        'sex': 'Male',
        'nationality': 'kazakh',
        'citizenship': 'KZ',
      },
    });

    expect(find.byKey(const Key('personal-field-last-name')), findsOneWidget);
    expect(
      find.textContaining('ждёт утверждения учебным отделом'),
      findsWidgets,
    );
    expect(find.text('Заполнить личные данные'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester, {
      'state': 'Verified',
      'can': {'editPersonal': false, 'writeNote': true},
      'personal': {
        'lastNameLatin': 'Aliyev',
        'verifiedAt': '2026-09-01T10:00:00Z',
      },
    });

    expect(find.byKey(const Key('personal-field-last-name')), findsNothing);
    expect(find.text('Заполнить личные данные'), findsNothing);
    expect(find.textContaining('утвердил эти данные'), findsOneWidget);
    expect(find.text('Сообщить об ошибке'), findsOneWidget);

    await tester.tap(find.text('Сообщить об ошибке'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Отправить'), findsOneWidget);
  });

  testWidgets('each document field opens its own dialog', (tester) async {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(_Auth.new),
        personCardProvider.overrideWith(
          () => _Card({
            'state': 'Incomplete',
            'can': {'editPersonal': true, 'writeNote': true},
            'document': {'kind': 'Passport', 'series': 'AB'},
          }),
        ),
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
          home: ProfileDocumentScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Изменить документ'), findsNothing);
    expect(find.text('Сообщить об ошибке'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('document-field-series')),
      300,
    );
    await tester.tap(find.byKey(const Key('document-field-series')));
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
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Дата выдачи'),
      ),
      findsNothing,
    );
  });
}
