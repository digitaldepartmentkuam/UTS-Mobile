import 'package:intl/intl.dart';

import '../domain/person_card.dart';
import '../domain/person_card_repository.dart';

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

bool _flag(Object? value) => value == true;

bool? _nullableFlag(Object? value) => value is bool ? value : null;

int? _int(Object? value) => value is int ? value : null;

final _calendarDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})');

/// Дата без времени. `yyyy-MM-dd` в Dart — полночь UTC, и `toLocal()`
/// западнее UTC сдвигает её на предыдущий день. Берём цифры из строки.
DateTime? _calendarDateOf(Object? value) {
  final text = _text(value);
  if (text == null) return null;
  final match = _calendarDate.firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

/// Момент времени для показа. В запрос даты он не возвращается.
DateTime? _timestamp(Object? value) {
  final text = _text(value);
  return text == null ? null : DateTime.tryParse(text)?.toLocal();
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? value.whereType<Map>().map(Map<String, dynamic>.from).toList()
    : const [];

List<String> _strings(Object? value) => value is List
    ? value.whereType<String>().toList(growable: false)
    : const [];

/// Дата в формате запроса: `yyyy-MM-dd`.
String isoDate(DateTime value) => DateFormat('yyyy-MM-dd').format(value);

abstract final class PersonCardDto {
  static PersonCard fromJson(Map<String, dynamic> json) => PersonCard(
    studentIdEnc: _text(json['studentID_Enc']) ?? '',
    fullName: _text(json['fullName']) ?? '',
    personalDataAvailable: json['personalDataAvailable'] != false,
    state: _text(json['state']) ?? 'Empty',
    can: PersonCardAbilitiesDto.fromJson(_map(json['can'])),
    personal: CardPersonalDto.fromJson(_map(json['personal'])),
    document: CardDocumentDto.fromJson(_map(json['document'])),
    contacts: CardContactsDto.fromJson(_map(json['contacts'])),
    study: CardStudyDto.fromJson(_map(json['study'])),
    notes: _maps(json['notes']).map(CardNoteDto.fromJson).toList(),
    requiredFields: _strings(json['required']),
    missingFields: _strings(json['missing']),
  );
}

abstract final class PersonCardAbilitiesDto {
  static PersonCardAbilities fromJson(Map<String, dynamic> json) =>
      PersonCardAbilities(
        editPersonal: _flag(json['editPersonal']),
        editContacts: _flag(json['editContacts']),
        setDormitory: _flag(json['setDormitory']),
        revealIds: _flag(json['revealIds']),
        writeNote: _flag(json['writeNote']),
      );
}

abstract final class CardPersonalDto {
  static CardPersonal fromJson(Map<String, dynamic> json) => CardPersonal(
    lastNameLatin: _text(json['lastNameLatin']),
    firstNameLatin: _text(json['firstNameLatin']),
    middleNameLatin: _text(json['middleNameLatin']),
    prevLastName: _text(json['prevLastName']),
    prevFirstName: _text(json['prevFirstName']),
    prevMiddleName: _text(json['prevMiddleName']),
    hasIin: _flag(json['hasIin']),
    iinMasked: _text(json['iinMasked']),
    birthDate: _calendarDateOf(json['birthDate']),
    sex: _text(json['sex']),
    nationality: _text(json['nationality']),
    citizenship: _text(json['citizenship']),
    maritalStatus: _text(json['maritalStatus']),
    isLocal: _nullableFlag(json['isLocal']),
    cameFromCountry: _text(json['cameFromCountry']),
    cameFromRegion: _text(json['cameFromRegion']),
    birthPlace: _text(json['birthPlace']),
    bornAbroad: _nullableFlag(json['bornAbroad']),
    regPlace: _text(json['regPlace']),
    regAddress: _text(json['regAddress']),
    verifiedAt: _timestamp(json['verifiedAt']),
    verifiedByName: _text(json['verifiedByName']),
    updatedAt: _timestamp(json['updatedAt']),
  );
}

abstract final class CardDocumentDto {
  static CardDocument fromJson(Map<String, dynamic> json) => CardDocument(
    kind: _text(json['kind']),
    hasNumber: _flag(json['hasNumber']),
    numberMasked: _text(json['numberMasked']),
    series: _text(json['series']),
    issuedOn: _calendarDateOf(json['issuedOn']),
    validUntil: _calendarDateOf(json['validUntil']),
    issuer: _text(json['issuer']),
    issuerText: _text(json['issuerText']),
    updatedAt: _timestamp(json['updatedAt']),
  );
}

abstract final class CardContactsDto {
  static CardContacts fromJson(Map<String, dynamic> json) => CardContacts(
    phone: _text(json['phone']),
    phone2: _text(json['phone2']),
    homePhone: _text(json['homePhone']),
    email: _text(json['email']),
    email2: _text(json['email2']),
    vk: _text(json['vk']),
    facebook: _text(json['facebook']),
    instagram: _text(json['instagram']),
    telegram: _text(json['telegram']),
    resPlace: _text(json['resPlace']),
    resAddress: _text(json['resAddress']),
    relatives: _maps(json['relatives']).map(CardRelativeDto.fromJson).toList(),
    updatedAt: _timestamp(json['updatedAt']),
  );
}

abstract final class CardRelativeDto {
  static CardRelative fromJson(Map<String, dynamic> json) => CardRelative(
    kind: _text(json['kind']) ?? 'Other',
    fullName: _text(json['fullName']) ?? '',
    contact: _text(json['contact']),
  );
}

abstract final class CardStudyDto {
  static CardStudy fromJson(Map<String, dynamic> json) => CardStudy(
    programme: _text(json['programme']),
    officialCode: _text(json['officialCode']),
    programmeGroupCode: _text(json['programmeGroupCode']),
    programmeGroupName: _text(json['programmeGroupName']),
    academicDegree: _text(json['academicDegree']),
    groupName: _text(json['groupName']),
    courseYear: _int(json['courseYear']),
    language: _text(json['language']),
    studyForm: _text(json['studyForm']),
    hasGrant: _flag(json['hasGrant']),
    grantType: _text(json['grantType']),
    admissionDate: _calendarDateOf(json['admissionDate']),
    enrollmentYear: _text(json['enrollmentYear']),
    dormitoryNeed: _text(json['dormitoryNeed']),
  );
}

abstract final class CardNoteDto {
  static CardNote fromJson(Map<String, dynamic> json) => CardNote(
    id: _text(json['noteID_Enc']) ?? '',
    text: _text(json['text']) ?? '',
    createdAt: _timestamp(json['createdAt']),
    closedAt: _timestamp(json['closedAt']),
    reply: _text(json['reply']),
  );
}

abstract final class RefItemDto {
  static RefItem fromJson(Map<String, dynamic> json) => RefItem(
    kind: _text(json['kind']) ?? '',
    code: _text(json['code']) ?? '',
    nameRu: _text(json['nameRu']) ?? _text(json['code']) ?? '',
    nameKz: _text(json['nameKz']),
    nameEn: _text(json['nameEn']),
    isActive: json['isActive'] != false,
  );
}

extension CardPersonalJson on CardPersonal {
  Map<String, Object?> toRequestJson() => {
    'lastNameLatin': lastNameLatin,
    'firstNameLatin': firstNameLatin,
    'middleNameLatin': middleNameLatin,
    'prevLastName': prevLastName,
    'prevFirstName': prevFirstName,
    'prevMiddleName': prevMiddleName,
    'iin': null,
    'clearIin': false,
    'birthDate': birthDate == null ? null : isoDate(birthDate!),
    'sex': sex,
    'nationality': nationality,
    'citizenship': citizenship,
    'maritalStatus': maritalStatus,
    'isLocal': isLocal,
    'cameFromCountry': cameFromCountry,
    'cameFromRegion': cameFromRegion,
    'birthPlace': birthPlace,
    'bornAbroad': bornAbroad,
    'regPlace': regPlace,
    'regAddress': regAddress,
  };
}

extension CardDocumentJson on CardDocument {
  Map<String, Object?> toRequestJson() => {
    'kind': kind,
    'number': null,
    'clearNumber': false,
    'series': series,
    'issuedOn': issuedOn == null ? null : isoDate(issuedOn!),
    'validUntil': validUntil == null ? null : isoDate(validUntil!),
    'issuer': issuer,
    'issuerText': issuerText,
  };
}

extension CardContactsJson on CardContacts {
  Map<String, Object?> toRequestJson() => {
    'phone': phone,
    'phone2': phone2,
    'homePhone': homePhone,
    'email': email,
    'email2': email2,
    'vk': vk,
    'facebook': facebook,
    'instagram': instagram,
    'telegram': telegram,
    'resPlace': resPlace,
    'resAddress': resAddress,
    'relatives': relatives.map((r) => r.toJson()).toList(),
  };
}

extension CardRelativeJson on CardRelative {
  Map<String, Object?> toJson() => {
    'kind': kind,
    'fullName': fullName,
    'contact': contact,
  };
}

Object? _encodeChange(Object? value) => switch (value) {
  DateTime date => isoDate(date),
  List<CardRelative> items => items.map((item) => item.toJson()).toList(),
  _ => value,
};

Map<String, Object?> cardRequest(
  Map<String, Object?> current,
  CardChanges changes,
) => {
  ...current,
  for (final entry in changes.entries)
    entry.key.name: _encodeChange(entry.value),
};
