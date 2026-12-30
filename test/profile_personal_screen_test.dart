import 'package:flutter_application_1/features/student/profile/presentation/profile_labels.dart';
import 'package:flutter_application_1/features/student/profile/data/person_card_dto.dart';

import 'dart:async';

import 'helpers/localized_app.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_failure.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_repository.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_detail_screens.dart';

class _OfflineRepository implements PersonCardRepository {
  bool offline = true;

  @override
  Future<PersonCard> getMine() async {
    if (offline) {
      throw const PersonCardFailure(PersonCardFailureType.connection);
    }
    return PersonCardDto.fromJson({
      'state': 'Incomplete',
      'can': {'editPersonal': true},
    });
  }

  @override
  Future<List<RefItem>> lists(List<String> kinds) async {
    if (offline) {
      throw const PersonCardFailure(PersonCardFailureType.connection);
    }
    return const [
      RefItem(kind: 'nationality', code: '1', nameRu: 'Казах', isActive: true),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    AuthUser(userType: 'STUDENT', username: 'student'),
  );
}

class _Card extends PersonCardController {
  _Card(this.json, {this.onReveal});

  final Map<String, Object?> json;
  final Future<String> Function(String)? onReveal;

  @override
  Future<PersonCard> build() async => PersonCardDto.fromJson(json);

  @override
  Future<String> reveal(String field) =>
      onReveal?.call(field) ?? super.reveal(field);
}

Future<void> _pump(
  WidgetTester tester,
  Map<String, Object?> json, {
  Future<Map<String, List<RefItem>>>? references,
  Future<String> Function(String)? onReveal,
  Widget screen = const ProfilePersonalDataScreen(),
}) async {
  final container = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith(_Auth.new),
      cardListsProvider.overrideWith(
        (ref) async => references == null ? {} : await references,
      ),
      personCardProvider.overrideWith(() => _Card(json, onReveal: onReveal)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    localizedTestApp(
      container: container,
      locale: const Locale('ru'),
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('offline card and dictionaries fail fast and can be repeated', (
    tester,
  ) async {
    final repository = _OfflineRepository();
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(_Auth.new),
        personCardRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      localizedTestApp(
        container: container,
        locale: const Locale('ru'),
        home: const ProfilePersonalDataScreen(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final retry = find.text('Повторить');
    expect(retry, findsOneWidget);

    repository.offline = false;
    await tester.tap(retry);
    await tester.pump();
    repository.offline = true;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final field = find.byKey(const Key('personal-field-nationality'));
    await tester.scrollUntilVisible(field, 250);
    await Scrollable.ensureVisible(tester.element(field), alignment: .5);
    await tester.pump();

    await tester.tap(field);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Не удалось загрузить справочник.'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);

    repository.offline = false;
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
  });

  for (final (field, masked, revealed, screen) in [
    ('iin', '********0123', '123456780123', const ProfilePersonalDataScreen()),
    ('documentNumber', '*****321', 'TEST-54321', const ProfileDocumentScreen()),
  ]) {
    testWidgets('masks $field on return and ignores a late reveal', (
      tester,
    ) async {
      final lifecycle = tester.binding;
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final delayedReveal = Completer<String>();
      var reveals = 0;
      await _pump(
        tester,
        {
          'state': 'Verified',
          'can': {'revealIds': true},
          if (field == 'iin')
            'personal': {'hasIin': true, 'iinMasked': masked}
          else
            'document': {'hasNumber': true, 'numberMasked': masked},
        },
        screen: screen,
        onReveal: (requestedField) {
          expect(requestedField, field);
          return ++reveals == 2 ? delayedReveal.future : Future.value(revealed);
        },
      );
      final show = find.byIcon(Icons.visibility_outlined);
      await tester.scrollUntilVisible(show, 200);
      await tester.ensureVisible(show);
      await tester.pumpAndSettle();
      final element = tester.element(find.byType(screen.runtimeType));

      Future<void> backgroundAndReturn() async {
        lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
      }

      await tester.tap(show);
      await tester.pumpAndSettle();
      expect(find.text(revealed), findsOneWidget);
      await backgroundAndReturn();
      expect(tester.element(find.byType(screen.runtimeType)), same(element));
      expect(find.text(masked), findsOneWidget);
      expect(find.text(revealed), findsNothing);

      await tester.tap(show);
      await tester.pump();
      await backgroundAndReturn();
      delayedReveal.complete(revealed);
      await tester.pumpAndSettle();
      expect(find.text(revealed), findsNothing);
      await tester.tap(show);
      await tester.pumpAndSettle();
      expect(find.text(revealed), findsOneWidget);
    });
  }

  for (final fails in [false, true]) {
    testWidgets(
      'reference response after screen disposal is safe (failure=$fails)',
      (tester) async {
        final pending = Completer<Map<String, List<RefItem>>>();
        await _pump(tester, {
          'state': 'Incomplete',
          'can': {'editPersonal': true},
        }, references: pending.future);
        final field = find.byKey(const Key('personal-field-nationality'));
        await tester.scrollUntilVisible(field, 250);
        await Scrollable.ensureVisible(tester.element(field), alignment: .5);
        await tester.pumpAndSettle();
        expect(field.hitTestable(), findsOneWidget);
        expect(tester.widget<IconButton>(field).onPressed, isNotNull);
        await tester.tap(field);
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());
        if (fails) {
          pending.completeError(StateError('reference request failed'));
        } else {
          pending.complete({});
        }
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('student reference names use RU/KK/EN with the existing fallback', () {
    const item = RefItem(
      kind: 'country',
      code: 'KZ',
      nameRu: 'Казахстан',
      nameKz: 'Қазақстан',
      nameEn: 'Kazakhstan',
    );
    expect(item.localizedName('ru'), 'Казахстан');
    expect(item.localizedName('kk'), 'Қазақстан');
    expect(item.localizedName('en'), 'Kazakhstan');
    const missing = RefItem(kind: 'country', code: 'KZ', nameRu: 'Казахстан');
    expect(missing.localizedName('kk'), 'Казахстан');
    expect(missing.localizedName('en'), 'Казахстан');
  });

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
        cardListsProvider.overrideWith((ref) async => {}),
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
      localizedTestApp(
        container: container,
        locale: const Locale('ru'),
        home: const ProfileDocumentScreen(),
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
