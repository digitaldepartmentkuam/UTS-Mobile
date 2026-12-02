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
}

class CardRelative {
  const CardRelative({
    required this.kind,
    required this.fullName,
    this.contact,
  });

  /// Mother | Father | Guardian | Spouse | Relative | Other.
  final String kind;
  final String fullName;
  final String? contact;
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

  final String kind;
  final String code;
  final String nameRu;
  final String? nameKz;
  final String? nameEn;
  final bool isActive;
}
