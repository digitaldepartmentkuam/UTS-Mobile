import 'person_card.dart';

/// Поля редактирования анкеты; транспортные имена определяет Data.
enum CardField {
  lastNameLatin,
  firstNameLatin,
  middleNameLatin,
  prevLastName,
  prevFirstName,
  prevMiddleName,
  birthDate,
  sex,
  nationality,
  citizenship,
  maritalStatus,
  isLocal,
  cameFromCountry,
  cameFromRegion,
  birthPlace,
  bornAbroad,
  regPlace,
  regAddress,
  number,
  clearNumber,
  iin,
  clearIin,
  kind,
  series,
  issuedOn,
  validUntil,
  issuer,
  issuerText,
  email,
  email2,
  phone2,
  homePhone,
  resPlace,
  resAddress,
  relatives,
  phone,
  vk,
  facebook,
  instagram,
  telegram,
}

typedef CardChanges = Map<CardField, Object?>;

/// Снимок секции и изменённые значения. Сервер заменяет секцию целиком.
class CardUpdate<T> {
  const CardUpdate(this.current, this.changes);
  final T current;
  final CardChanges changes;
}

abstract interface class PersonCardRepository {
  Future<PersonCard> getMine();
  Future<PersonCard> saveContacts(CardUpdate<CardContacts> update);
  Future<PersonCard> savePersonal(CardUpdate<CardPersonal> update);
  Future<PersonCard> saveDocument(CardUpdate<CardDocument> update);
  Future<PersonCard> saveDormitory(String? dormitoryNeed);
  Future<PersonCard> writeNote(String text);
  Future<String> reveal(String field);
  Future<List<RefItem>> lists(List<String> kinds);
}
