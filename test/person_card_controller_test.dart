import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/data/person_card_dto.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_failure.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_repository.dart';

class _Repository implements PersonCardRepository {
  _Repository({int relatives = 0})
    : card = PersonCardDto.fromJson({
        'personal': {
          'isLocal': true,
          'cameFromCountry': 'country',
          'hasIin': true,
        },
        'contacts': {
          'phone': 'old-phone',
          'email': 'existing@example.test',
          'relatives': [
            for (var i = 0; i < relatives; i++)
              {'kind': 'Other', 'fullName': 'Person $i'},
          ],
        },
      });
  final PersonCard card;
  CardUpdate<CardPersonal>? personal;
  CardUpdate<CardContacts>? contacts;
  PersonCardFailure? failure;

  @override
  Future<PersonCard> getMine() async => card;
  @override
  Future<PersonCard> savePersonal(CardUpdate<CardPersonal> update) async {
    personal = update;
    if (failure case final error?) throw error;
    return card;
  }

  @override
  Future<PersonCard> saveContacts(CardUpdate<CardContacts> update) async {
    contacts = update;
    return card;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Refusing implements PersonCardRepository {
  _Refusing(this.type);
  final PersonCardFailureType type;
  int cardCalls = 0;
  int listCalls = 0;

  @override
  Future<PersonCard> getMine() async {
    cardCalls++;
    throw PersonCardFailure(type);
  }

  @override
  Future<List<RefItem>> lists(List<String> kinds) async {
    listCalls++;
    throw PersonCardFailure(type);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Repository repository;
  late ProviderContainer container;
  setUp(() {
    repository = _Repository();
    container = ProviderContainer.test(
      overrides: [personCardRepositoryProvider.overrideWithValue(repository)],
    );
  });

  for (final (type, calls) in [
    (PersonCardFailureType.forbidden, 1),
    (PersonCardFailureType.notFound, 1),
    (PersonCardFailureType.timeout, 1),
    (PersonCardFailureType.connection, 3),
  ]) {
    test('a ${type.name} failure is reported after $calls requests', () async {
      final refusing = _Refusing(type);
      final container = ProviderContainer.test(
        overrides: [personCardRepositoryProvider.overrideWithValue(refusing)],
      );
      container.listen(personCardProvider, (_, _) {});
      container.listen(cardListsProvider, (_, _) {});
      final failure = throwsA(isA<PersonCardFailure>());
      await Future.wait([
        expectLater(container.read(personCardProvider.future), failure),
        expectLater(container.read(cardListsProvider.future), failure),
      ]).timeout(const Duration(seconds: 3));
      expect(refusing.cardCalls, calls);
      expect(refusing.listCalls, calls);
      expect(container.read(personCardProvider).isLoading, isFalse);
    });
  }

  test('personal edit keeps the snapshot and normalizes arrival fields in Application', () async {
    await container.read(personCardProvider.future);
    final controller = container.read(personCardProvider.notifier);
    await controller.savePersonal({CardField.cameFromCountry: 'new-country'});
    expect(repository.personal!.current, same(repository.card.personal));
    expect(repository.personal!.changes[CardField.isLocal], false);
    await controller.savePersonal({CardField.isLocal: true});
    final body = cardRequest(
      repository.personal!.current.toRequestJson(),
      repository.personal!.changes,
    );
    expect(body['cameFromCountry'], isNull);
    expect(body['cameFromRegion'], isNull);
    expect(body['clearIin'], false);
    expect(repository.card.personal.cameFromCountry, 'country');
  });

  test('relative edit preserves contacts and current account phone at the Data boundary', () async {
    await container.read(personCardProvider.future);
    await container
        .read(personCardProvider.notifier)
        .saveRelative(
          relative: const CardRelative(kind: 'Other', fullName: 'Contact'),
          accountPhone: '+77011234567',
        );
    final update = repository.contacts!;
    final body = cardRequest(update.current.toRequestJson(), update.changes);
    expect(body['phone'], '77011234567');
    expect(body['email'], 'existing@example.test');
    expect(body['relatives'], [
      {'kind': 'Other', 'fullName': 'Contact', 'contact': null},
    ]);
  });

  test(
    'relative limit and stale index are typed failures without a mutation',
    () async {
      final full = _Repository(relatives: 8);
      final scope = ProviderContainer.test(
        overrides: [personCardRepositoryProvider.overrideWithValue(full)],
      );
      await scope.read(personCardProvider.future);
      final controller = scope.read(personCardProvider.notifier);
      const relative = CardRelative(kind: 'Other', fullName: 'Contact');
      expect(
        (await controller.saveRelative(relative: relative))!.type,
        PersonCardFailureType.tooManyRelatives,
      );
      expect(
        (await controller.saveRelative(index: 9, relative: relative))!.type,
        PersonCardFailureType.relativeChanged,
      );
      expect(await controller.saveRelative(index: 9), isNull);
      expect(full.contacts, isNull);
    },
  );

  test('repository failure keeps the last loaded card', () async {
    final before = await container.read(personCardProvider.future);
    repository.failure = const PersonCardFailure(PersonCardFailureType.locked);
    final error = await container
        .read(personCardProvider.notifier)
        .savePersonal({CardField.firstNameLatin: 'Changed'});
    expect(error!.type, PersonCardFailureType.locked);
    expect(container.read(personCardProvider).requireValue, same(before));
  });
}
