import '../domain/person_card_failure.dart';
import '../domain/person_card_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_person_card_repository.dart';
import '../domain/person_card.dart';

final personCardRepositoryProvider = Provider<PersonCardRepository>((ref) {
  return ApiPersonCardRepository(ref.watch(apiHandlerProvider));
});

/// Списки, по которым сервер хранит коды: национальности, страны, регионы, органы выдачи, степени.
const cardListKinds = [
  'nationality',
  'country',
  'region',
  'doc_issuer',
  'degree',
];

/// Дважды быстро повторяет короткие сбои. Пока идут повторы, экран ждёт ответа,
/// поэтому дальше ошибку показываем сразу. Отказ сервера (нет прав, нет анкеты)
/// повтор не изменит, а таймаут уже заставил ждать.
Duration? _retryTemporary(int retryCount, Object error) => switch (error) {
  PersonCardFailure(
    type: PersonCardFailureType.connection || PersonCardFailureType.server,
  )
      when retryCount < 2 =>
    ProviderContainer.defaultRetry(retryCount, error),
  _ => null,
};

/// Справочники анкеты по видам. Одни и те же для всех — читаются один раз.
final cardListsProvider = FutureProvider<Map<String, List<RefItem>>>((
  ref,
) async {
  final items = await ref
      .watch(personCardRepositoryProvider)
      .lists(cardListKinds);
  final byKind = <String, List<RefItem>>{};
  for (final item in items) {
    byKind.putIfAbsent(item.kind, () => []).add(item);
  }
  return byKind;
}, retry: _retryTemporary);

/// Анкета текущего студента. Каждое сохранение заменяет состояние ответом сервера.
///
/// Методы сохранения возвращают [PersonCardFailure] вместо исключения: форма
/// сама решает, что показать (поля, ИИН, «уже проверено»).
final personCardProvider =
    AsyncNotifierProvider<PersonCardController, PersonCard>(
      PersonCardController.new,
      retry: _retryTemporary,
    );

class PersonCardController extends AsyncNotifier<PersonCard> {
  @override
  Future<PersonCard> build() =>
      ref.watch(personCardRepositoryProvider).getMine();

  Future<PersonCardFailure?> saveContacts(
    CardChanges changes, {
    String? accountPhone,
  }) {
    final card = state.value;
    if (card == null) {
      return Future.value(
        const PersonCardFailure(PersonCardFailureType.notFound),
      );
    }
    final values = {...changes};
    final phone = accountPhoneForCard(accountPhone);
    if (phone != null) values[CardField.phone] = phone;
    return _apply(
      (repo) => repo.saveContacts(CardUpdate(card.contacts, values)),
    );
  }

  Future<PersonCardFailure?> savePersonal(CardChanges changes) {
    final card = state.value;
    if (card == null) {
      return Future.value(
        const PersonCardFailure(PersonCardFailureType.notFound),
      );
    }
    return _apply(
      (repo) => repo.savePersonal(
        CardUpdate(card.personal, _personalChanges(card.personal, changes)),
      ),
    );
  }

  Future<PersonCardFailure?> saveDocument(CardChanges changes) {
    final card = state.value;
    if (card == null) {
      return Future.value(
        const PersonCardFailure(PersonCardFailureType.notFound),
      );
    }
    return _apply(
      (repo) => repo.saveDocument(CardUpdate(card.document, changes)),
    );
  }

  Future<PersonCardFailure?> saveRelative({
    int? index,
    CardRelative? relative,
    String? accountPhone,
  }) {
    final relatives = [...?state.value?.contacts.relatives];
    if (index == null) {
      if (relatives.length >= 8) {
        return Future.value(
          const PersonCardFailure(PersonCardFailureType.tooManyRelatives),
        );
      }
      if (relative != null) {
        relatives.add(relative);
      }
    } else if (index >= relatives.length) {
      return Future.value(
        relative == null
            ? null
            : const PersonCardFailure(PersonCardFailureType.relativeChanged),
      );
    } else if (relative == null) {
      relatives.removeAt(index);
    } else {
      relatives[index] = relative;
    }
    return saveContacts({
      CardField.relatives: relatives,
    }, accountPhone: accountPhone);
  }

  Future<PersonCardFailure?> saveDormitory(String? dormitoryNeed) =>
      _apply((repo) => repo.saveDormitory(dormitoryNeed));

  Future<PersonCardFailure?> writeNote(String text) =>
      _apply((repo) => repo.writeNote(text));

  /// Полный ИИН или номер документа. Значение не попадает в состояние карточки.
  Future<String> reveal(String field) =>
      ref.read(personCardRepositoryProvider).reveal(field);

  Future<PersonCardFailure?> _apply(
    Future<PersonCard> Function(PersonCardRepository repo) call,
  ) async {
    try {
      final card = await call(ref.read(personCardRepositoryProvider));
      if (ref.mounted) state = AsyncData(card);
      return null;
    } on PersonCardFailure catch (failure) {
      return failure;
    }
  }
}

/// Номер для тела анкеты. Сервер хранит цифры без «+» и записывает их в аккаунт.
String? accountPhoneForCard(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) return null;
  return phone.startsWith('+') ? phone.substring(1) : phone;
}

CardChanges _personalChanges(CardPersonal current, CardChanges changes) {
  final result = {...changes};
  if (result[CardField.isLocal] == true) {
    result[CardField.cameFromCountry] = null;
    result[CardField.cameFromRegion] = null;
  } else if ((result[CardField.cameFromCountry] != null ||
          result[CardField.cameFromRegion] != null) &&
      current.isLocal == true) {
    result[CardField.isLocal] = false;
  }
  return result;
}
