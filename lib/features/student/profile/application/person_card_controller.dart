import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_person_card_repository.dart';
import '../domain/person_card.dart';

final personCardRepositoryProvider = Provider<ApiPersonCardRepository>((ref) {
  return ApiPersonCardRepository(ref.watch(apiHandlerProvider));
});

/// Списки, по которым сервер хранит коды: национальности, страны, регионы, органы выдачи, степени.
const cardListKinds = ['nationality', 'country', 'region', 'doc_issuer', 'degree'];

/// Справочники анкеты по видам. Одни и те же для всех — читаются один раз.
final cardListsProvider = FutureProvider<Map<String, List<RefItem>>>((ref) async {
  final items = await ref
      .watch(personCardRepositoryProvider)
      .lists(cardListKinds);
  final byKind = <String, List<RefItem>>{};
  for (final item in items) {
    byKind.putIfAbsent(item.kind, () => []).add(item);
  }
  return byKind;
});

/// Анкета текущего студента. Каждое сохранение заменяет состояние ответом сервера.
///
/// Методы сохранения возвращают [PersonCardFailure] вместо исключения: форма
/// сама решает, что показать (поля, ИИН, «уже проверено»).
final personCardProvider =
    AsyncNotifierProvider<PersonCardController, PersonCard>(
      PersonCardController.new,
    );

class PersonCardController extends AsyncNotifier<PersonCard> {
  @override
  Future<PersonCard> build() =>
      ref.watch(personCardRepositoryProvider).getMine();

  Future<PersonCardFailure?> saveContacts(Map<String, Object?> body) =>
      _apply((repo) => repo.saveContacts(body));

  Future<PersonCardFailure?> savePersonal(Map<String, Object?> body) =>
      _apply((repo) => repo.savePersonal(body));

  Future<PersonCardFailure?> saveDocument(Map<String, Object?> body) =>
      _apply((repo) => repo.saveDocument(body));

  Future<PersonCardFailure?> saveDormitory(String? dormitoryNeed) =>
      _apply((repo) => repo.saveDormitory(dormitoryNeed));

  Future<PersonCardFailure?> writeNote(String text) =>
      _apply((repo) => repo.writeNote(text));

  /// Полный ИИН или номер документа. Значение не попадает в состояние карточки.
  Future<String> reveal(String field) =>
      ref.read(personCardRepositoryProvider).reveal(field);

  Future<PersonCardFailure?> _apply(
    Future<PersonCard> Function(ApiPersonCardRepository repo) call,
  ) async {
    try {
      final card = await call(ref.read(personCardRepositoryProvider));
      state = AsyncData(card);
      return null;
    } on PersonCardFailure catch (failure) {
      return failure;
    }
  }
}
