import 'package:intl/intl.dart';

/// Анкета студента — ответ admin-api `GET /api/auth/card` (`PersonCardDTO`).
///
/// Сервер отдаёт только сохранённые значения: пустое поле — `null`. Здесь не
/// подставляются нули и заглушки, отображение решает UI.
///
/// Сервер перезаписывает часть целиком: поле, которое не передано, очищается.
/// Поэтому каждая часть умеет вернуть себя в виде тела запроса
/// ([CardPersonal.toRequestJson] и т.д.), а форма меняет только свои поля.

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

class PersonCard {
  const PersonCard({
    required this.studentIdEnc,
    required this.fullName,
    required this.personalDataAvailable,
    required this.state,
    required this.can,
    required this.personal,
    required this.document,
    required this.contacts,
    required this.study,
    required this.notes,
    required this.requiredFields,
    required this.missingFields,
  });

  factory PersonCard.fromJson(Map<String, dynamic> json) => PersonCard(
    studentIdEnc: _text(json['studentID_Enc']) ?? '',
    fullName: _text(json['fullName']) ?? '',
    personalDataAvailable: json['personalDataAvailable'] != false,
    state: _text(json['state']) ?? 'Empty',
    can: PersonCardAbilities.fromJson(_map(json['can'])),
    personal: CardPersonal.fromJson(_map(json['personal'])),
    document: CardDocument.fromJson(_map(json['document'])),
    contacts: CardContacts.fromJson(_map(json['contacts'])),
    study: CardStudy.fromJson(_map(json['study'])),
    notes: _maps(json['notes']).map(CardNote.fromJson).toList(),
    requiredFields: _strings(json['required']),
    missingFields: _strings(json['missing']),
  );

  final String studentIdEnc;
  final String fullName;

  /// false, когда на установке нет ключа данных: личные значения не показаны.
  final bool personalDataAvailable;

  /// Empty | Incomplete | Waiting | Verified.
  final String state;
  final PersonCardAbilities can;
  final CardPersonal personal;
  final CardDocument document;
  final CardContacts contacts;
  final CardStudy study;
  final List<CardNote> notes;
  final List<String> requiredFields;
  final List<String> missingFields;
}

/// Что владелец карточки может сделать сейчас (`can` в ответе).
class PersonCardAbilities {
  const PersonCardAbilities({
    this.editPersonal = false,
    this.editContacts = false,
    this.setDormitory = false,
    this.revealIds = false,
    this.writeNote = false,
  });

  factory PersonCardAbilities.fromJson(Map<String, dynamic> json) =>
      PersonCardAbilities(
        editPersonal: _flag(json['editPersonal']),
        editContacts: _flag(json['editContacts']),
        setDormitory: _flag(json['setDormitory']),
        revealIds: _flag(json['revealIds']),
        writeNote: _flag(json['writeNote']),
      );

  final bool editPersonal;
  final bool editContacts;
  final bool setDormitory;
  final bool revealIds;
  final bool writeNote;
}

class CardPersonal {
  const CardPersonal({
    this.lastNameLatin,
    this.firstNameLatin,
    this.middleNameLatin,
    this.prevLastName,
    this.prevFirstName,
    this.prevMiddleName,
    this.hasIin = false,
    this.iinMasked,
    this.birthDate,
    this.sex,
    this.nationality,
    this.citizenship,
    this.maritalStatus,
    this.isLocal,
    this.cameFromCountry,
    this.cameFromRegion,
    this.birthPlace,
    this.bornAbroad,
    this.regPlace,
    this.regAddress,
    this.verifiedAt,
    this.verifiedByName,
    this.updatedAt,
  });

  factory CardPersonal.fromJson(Map<String, dynamic> json) => CardPersonal(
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

  final String? lastNameLatin;
  final String? firstNameLatin;
  final String? middleNameLatin;
  final String? prevLastName;
  final String? prevFirstName;
  final String? prevMiddleName;
  final bool hasIin;

  /// ИИН с закрытыми цифрами. Полный номер — только через reveal.
  final String? iinMasked;
  final DateTime? birthDate;

  /// Male | Female.
  final String? sex;

  /// Код списка `nationality`.
  final String? nationality;

  /// Код списка `country`.
  final String? citizenship;

  /// Single | Married | Divorced | Widowed.
  final String? maritalStatus;

  /// true — местный, false — приехал, null — не указано.
  final bool? isLocal;

  /// Коды списков `country` и `region`.
  final String? cameFromCountry;
  final String? cameFromRegion;
  final String? birthPlace;
  final bool? bornAbroad;
  final String? regPlace;
  final String? regAddress;

  /// Когда учебный отдел отметил личные данные проверенными; null — не проверено.
  final DateTime? verifiedAt;
  final String? verifiedByName;
  final DateTime? updatedAt;

  /// Тело `PUT /api/auth/card/personal`. ИИН не передаётся (оставляется как есть).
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

class CardDocument {
  const CardDocument({
    this.kind,
    this.hasNumber = false,
    this.numberMasked,
    this.series,
    this.issuedOn,
    this.validUntil,
    this.issuer,
    this.issuerText,
    this.updatedAt,
  });

  factory CardDocument.fromJson(Map<String, dynamic> json) => CardDocument(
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

  /// IdentityCard | Passport | ResidencePermit | BirthCertificate | Other.
  final String? kind;
  final bool hasNumber;

  /// Номер с закрытыми символами. Полный номер — только через reveal.
  final String? numberMasked;
  final String? series;
  final DateTime? issuedOn;
  final DateTime? validUntil;

  /// Код списка `doc_issuer`.
  final String? issuer;
  final String? issuerText;
  final DateTime? updatedAt;

  /// Тело `PUT /api/auth/card/document`. Номер не передаётся, пока не меняется.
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

class CardContacts {
  const CardContacts({
    this.phone,
    this.phone2,
    this.homePhone,
    this.email,
    this.email2,
    this.vk,
    this.facebook,
    this.instagram,
    this.telegram,
    this.resPlace,
    this.resAddress,
    this.relatives = const [],
    this.updatedAt,
  });

  factory CardContacts.fromJson(Map<String, dynamic> json) => CardContacts(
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
    relatives: _maps(json['relatives']).map(CardRelative.fromJson).toList(),
    updatedAt: _timestamp(json['updatedAt']),
  );

  /// Основной телефон — номер самого аккаунта. Отправляется обратно без изменений.
  final String? phone;
  final String? phone2;
  final String? homePhone;
  final String? email;
  final String? email2;
  final String? vk;
  final String? facebook;
  final String? instagram;
  final String? telegram;
  final String? resPlace;
  final String? resAddress;
  final List<CardRelative> relatives;
  final DateTime? updatedAt;

  /// Тело `PUT /api/auth/card/contacts`. Телефон уходит прежним: без него номер аккаунта очистится.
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

class CardRelative {
  const CardRelative({
    required this.kind,
    required this.fullName,
    this.contact,
  });

  factory CardRelative.fromJson(Map<String, dynamic> json) => CardRelative(
    kind: _text(json['kind']) ?? 'Other',
    fullName: _text(json['fullName']) ?? '',
    contact: _text(json['contact']),
  );

  /// Mother | Father | Guardian | Spouse | Relative | Other.
  final String kind;
  final String fullName;
  final String? contact;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'fullName': fullName,
    'contact': contact,
  };
}

class CardStudy {
  const CardStudy({
    this.programme,
    this.officialCode,
    this.programmeGroupCode,
    this.programmeGroupName,
    this.academicDegree,
    this.groupName,
    this.courseYear,
    this.language,
    this.studyForm,
    this.hasGrant = false,
    this.grantType,
    this.admissionDate,
    this.enrollmentYear,
    this.dormitoryNeed,
  });

  factory CardStudy.fromJson(Map<String, dynamic> json) => CardStudy(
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

  final String? programme;
  final String? officialCode;
  final String? programmeGroupCode;
  final String? programmeGroupName;

  /// Код списка `degree`. Назначает учебный отдел.
  final String? academicDegree;
  final String? groupName;
  final int? courseYear;

  /// Kazakh | Russian.
  final String? language;
  final String? studyForm;
  final bool hasGrant;
  final String? grantType;
  final DateTime? admissionDate;
  final String? enrollmentYear;

  /// NotNeeded | Needed | Provided. Provided выставляет учебный отдел.
  final String? dormitoryNeed;
}

class CardNote {
  const CardNote({
    required this.id,
    required this.text,
    this.createdAt,
    this.closedAt,
    this.reply,
  });

  factory CardNote.fromJson(Map<String, dynamic> json) => CardNote(
    id: _text(json['noteID_Enc']) ?? '',
    text: _text(json['text']) ?? '',
    createdAt: _timestamp(json['createdAt']),
    closedAt: _timestamp(json['closedAt']),
    reply: _text(json['reply']),
  );

  final String id;
  final String text;
  final DateTime? createdAt;

  /// null — учебный отдел ещё не ответил.
  final DateTime? closedAt;
  final String? reply;
}

/// Значение справочника (`GET /api/auth/card/lists`).
class RefItem {
  const RefItem({
    required this.kind,
    required this.code,
    required this.nameRu,
    this.nameKz,
    this.nameEn,
    this.isActive = true,
  });

  factory RefItem.fromJson(Map<String, dynamic> json) => RefItem(
    kind: _text(json['kind']) ?? '',
    code: _text(json['code']) ?? '',
    nameRu: _text(json['nameRu']) ?? _text(json['code']) ?? '',
    nameKz: _text(json['nameKz']),
    nameEn: _text(json['nameEn']),
    isActive: json['isActive'] != false,
  );

  final String kind;
  final String code;
  final String nameRu;
  final String? nameKz;
  final String? nameEn;
  final bool isActive;

  /// Название на языке интерфейса; если перевода нет — русское.
  String localizedName(String languageCode) => switch (languageCode) {
    'kk' => _text(nameKz) ?? nameRu,
    'en' => _text(nameEn) ?? nameRu,
    _ => nameRu,
  };
}

// ── подписи фиксированных значений ──

const sexLabels = {'Male': 'Мужской', 'Female': 'Женский'};

const maritalLabels = {
  'Single': 'Не женат / не замужем',
  'Married': 'Женат / замужем',
  'Divorced': 'Разведён / разведена',
  'Widowed': 'Вдовец / вдова',
};

const documentKindLabels = {
  'IdentityCard': 'Удостоверение личности',
  'Passport': 'Паспорт',
  'ResidencePermit': 'Вид на жительство',
  'BirthCertificate': 'Свидетельство о рождении',
  'Other': 'Другой документ',
};

const relativeKindLabels = {
  'Mother': 'Мама',
  'Father': 'Папа',
  'Guardian': 'Опекун',
  'Spouse': 'Супруг(а)',
  'Relative': 'Родственник',
  'Other': 'Другое',
};

const dormitoryLabels = {
  'NotNeeded': 'Не нуждаюсь',
  'Needed': 'Нуждаюсь',
  'Provided': 'Место предоставлено',
};

const languageLabels = {'Kazakh': 'Казахский', 'Russian': 'Русский'};

const cardStateLabels = {
  'Empty': 'Не заполнено',
  'Incomplete': 'Заполнено частично',
  'Waiting': 'Ждёт утверждения учебным отделом',
  'Verified': 'Проверено учебным отделом',
};

/// Подпись значения из словаря; неизвестный код показываем как есть.
String? labelOf(Map<String, String> labels, String? key) =>
    key == null ? null : (labels[key] ?? key);

/// Подписи полей, которые сервер называет в `fields` ответа `card_invalid`.
const cardFieldLabels = {
  'lastNameLatin': 'фамилия латиницей',
  'firstNameLatin': 'имя латиницей',
  'middleNameLatin': 'отчество латиницей',
  'prevLastName': 'прежняя фамилия',
  'prevFirstName': 'прежнее имя',
  'prevMiddleName': 'прежнее отчество',
  'birthDate': 'дата рождения',
  'sex': 'пол',
  'nationality': 'национальность',
  'citizenship': 'гражданство',
  'maritalStatus': 'семейное положение',
  'cameFromCountry': 'страна приезда',
  'cameFromRegion': 'регион приезда',
  'birthPlace': 'место рождения',
  'regPlace': 'населённый пункт прописки',
  'regAddress': 'адрес прописки',
  'kind': 'вид документа',
  'number': 'номер документа',
  'series': 'серия',
  'issuedOn': 'дата выдачи',
  'validUntil': 'срок действия',
  'issuer': 'кем выдан',
  'issuerText': 'кем выдан',
  'email': 'электронная почта',
  'email2': 'доп. почта',
  'phone2': 'доп. телефон',
  'homePhone': 'домашний телефон',
  'vk': 'VK',
  'facebook': 'Facebook',
  'instagram': 'Instagram',
  'telegram': 'Telegram',
  'resPlace': 'населённый пункт проживания',
  'resAddress': 'адрес проживания',
  'relatives': 'контактные лица',
  'dormitoryNeed': 'общежитие',
};
