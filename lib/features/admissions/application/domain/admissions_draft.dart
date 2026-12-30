import 'dart:convert';

import '../../programs/domain/education_program.dart';

enum PersonalCardField {
  lastName,
  firstName,
  middleName,
  gender,
  birthDate,
  nationality,
  citizenship,
  identityNumber,
  identityIssuer,
  identityIssuedOn,
  iin,
  institution,
  graduationYear,
  studyLanguage,
  registeredAddress,
  phones,
  fatherName,
  fatherWork,
  fatherAddress,
  motherName,
  motherWork,
  motherAddress,
}

enum ApplicantSocialStatus {
  none,
  orphan,
  childhoodDisability,
  disabilityGroup1,
  disabilityGroup2,
  largeFamily,
}

enum CardFieldIssue { required, iin, iinChecksum, date, year, phone }

/// Control digit of a Kazakhstan IIN (the server rejects a wrong one with
/// `iin_invalid`). Expects exactly 12 digits.
bool iinChecksumValid(String iin) {
  final digits = iin.codeUnits.map((c) => c - 48).toList();
  int control(List<int> weights) {
    var sum = 0;
    for (var i = 0; i < 11; i++) {
      sum += digits[i] * weights[i];
    }
    return sum % 11;
  }

  var result = control(const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
  if (result == 10) {
    result = control(const [3, 4, 5, 6, 7, 8, 9, 10, 11, 1, 2]);
  }
  return result != 10 && result == digits[11];
}

DateTime? cardDate(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return null;
  final parts = value.split('-').map(int.parse).toList();
  final result = DateTime(parts[0], parts[1], parts[2]);
  return result.year == parts[0] &&
          result.month == parts[1] &&
          result.day == parts[2]
      ? result
      : null;
}

class ApplicantPersonalCard {
  ApplicantPersonalCard({
    Map<PersonalCardField, String> values = const {},
    Set<ApplicantSocialStatus> socialStatuses = const {},
    this.noMiddleName = false,
    this.fatherUnknown = false,
    this.motherUnknown = false,
  }) : values = Map.unmodifiable(values),
       socialStatuses = Set.unmodifiable(socialStatuses);

  final Map<PersonalCardField, String> values;
  final Set<ApplicantSocialStatus> socialStatuses;
  final bool noMiddleName, fatherUnknown, motherUnknown;
  String value(PersonalCardField field) => values[field]?.trim() ?? '';
  String get fullName => [
    value(PersonalCardField.lastName),
    value(PersonalCardField.firstName),
    if (!noMiddleName) value(PersonalCardField.middleName),
  ].where((s) => s.isNotEmpty).join(' ');

  CardFieldIssue? issue(PersonalCardField field, {DateTime? today}) {
    final text = value(field);
    if (field == PersonalCardField.middleName && noMiddleName) return null;
    if (field.name.startsWith('father') && fatherUnknown) return null;
    if (field.name.startsWith('mother') && motherUnknown) return null;
    if (text.length > 2000 || text.isEmpty) return CardFieldIssue.required;
    final now = today ?? DateTime.now();
    final dateOnly = DateTime(now.year, now.month, now.day);
    if (field == PersonalCardField.iin) {
      if (!RegExp(r'^\d{12}$').hasMatch(text)) return CardFieldIssue.iin;
      if (!iinChecksumValid(text)) return CardFieldIssue.iinChecksum;
    }
    if (field == PersonalCardField.gender &&
        !{'male', 'female'}.contains(text)) {
      return CardFieldIssue.required;
    }
    if (field == PersonalCardField.studyLanguage &&
        !{'kk', 'ru', 'en'}.contains(text)) {
      return CardFieldIssue.required;
    }
    if (field == PersonalCardField.birthDate ||
        field == PersonalCardField.identityIssuedOn) {
      final date = cardDate(text);
      if (date == null || date.year < 1900 || date.isAfter(dateOnly)) {
        return CardFieldIssue.date;
      }
      final birth = cardDate(value(PersonalCardField.birthDate));
      if (field == PersonalCardField.identityIssuedOn &&
          birth != null &&
          date.isBefore(birth)) {
        return CardFieldIssue.date;
      }
    }
    if (field == PersonalCardField.graduationYear) {
      final year = int.tryParse(text);
      if (!RegExp(r'^\d{4}$').hasMatch(text) ||
          year == null ||
          year < 1900 ||
          year > now.year) {
        return CardFieldIssue.year;
      }
    }
    if (field == PersonalCardField.phones) {
      final numbers = text.split(RegExp(r'[,;\n]+'));
      if (numbers.any((number) {
        final digits = number.replaceAll(RegExp(r'\D'), '');
        return digits.length < 7 || digits.length > 15;
      })) {
        return CardFieldIssue.phone;
      }
    }
    return null;
  }

  List<bool> get completedGroups {
    bool valid(List<PersonalCardField> fields) =>
        fields.every((field) => issue(field) == null);
    return [
      valid([PersonalCardField.lastName]),
      valid([PersonalCardField.firstName]),
      valid([PersonalCardField.middleName]),
      valid([PersonalCardField.gender]),
      valid([PersonalCardField.birthDate]),
      valid([PersonalCardField.nationality]),
      valid([PersonalCardField.citizenship]),
      valid([
        PersonalCardField.identityNumber,
        PersonalCardField.identityIssuer,
        PersonalCardField.identityIssuedOn,
      ]),
      valid([PersonalCardField.iin]),
      valid([PersonalCardField.institution, PersonalCardField.graduationYear]),
      valid([PersonalCardField.studyLanguage]),
      valid([PersonalCardField.registeredAddress]),
      valid([PersonalCardField.phones]),
      valid([
        PersonalCardField.fatherName,
        PersonalCardField.fatherWork,
        PersonalCardField.fatherAddress,
      ]),
      valid([
        PersonalCardField.motherName,
        PersonalCardField.motherWork,
        PersonalCardField.motherAddress,
      ]),
      socialStatuses.isNotEmpty &&
          !(socialStatuses.contains(ApplicantSocialStatus.none) &&
              socialStatuses.length > 1) &&
          !(socialStatuses.contains(ApplicantSocialStatus.disabilityGroup1) &&
              socialStatuses.contains(ApplicantSocialStatus.disabilityGroup2)),
    ];
  }

  int get completedCount => completedGroups.where((done) => done).length;
  int get remainingCount => completedGroups.length - completedCount;
  double get completionProgress {
    final groups = completedGroups;
    return groups.where((done) => done).length / groups.length;
  }

  bool get isComplete => completedGroups.every((done) => done);

  Map<String, Object?> toJson() => {
    'values': {for (final entry in values.entries) entry.key.name: entry.value},
    'socialStatuses': socialStatuses.map((s) => s.name).toList(),
    'noMiddleName': noMiddleName,
    'fatherUnknown': fatherUnknown,
    'motherUnknown': motherUnknown,
  };

  /// Wire payload: required fields, plus patronymic and parents only when known.
  Map<String, Object?> toSubmissionJson() {
    const required = [
      PersonalCardField.lastName,
      PersonalCardField.firstName,
      PersonalCardField.gender,
      PersonalCardField.birthDate,
      PersonalCardField.nationality,
      PersonalCardField.citizenship,
      PersonalCardField.identityNumber,
      PersonalCardField.identityIssuer,
      PersonalCardField.identityIssuedOn,
      PersonalCardField.iin,
      PersonalCardField.institution,
      PersonalCardField.graduationYear,
      PersonalCardField.studyLanguage,
      PersonalCardField.registeredAddress,
      PersonalCardField.phones,
    ];
    final payload = <String, String>{
      for (final field in required) field.name: value(field),
    };
    if (!noMiddleName) {
      payload[PersonalCardField.middleName.name] = value(
        PersonalCardField.middleName,
      );
    }
    if (!fatherUnknown) {
      for (final field in [
        PersonalCardField.fatherName,
        PersonalCardField.fatherWork,
        PersonalCardField.fatherAddress,
      ]) {
        payload[field.name] = value(field);
      }
    }
    if (!motherUnknown) {
      for (final field in [
        PersonalCardField.motherName,
        PersonalCardField.motherWork,
        PersonalCardField.motherAddress,
      ]) {
        payload[field.name] = value(field);
      }
    }
    return {
      'values': payload,
      'referenceCodes': {
        for (final key in ['nationality', 'citizenship', 'identityIssuer'])
          key: payload[key]!,
      },
      'socialStatuses': socialStatuses.map((status) => status.name).toList(),
      'noMiddleName': noMiddleName,
      'fatherUnknown': fatherUnknown,
      'motherUnknown': motherUnknown,
    };
  }

  factory ApplicantPersonalCard.fromJson(Object? raw) {
    if (raw is! Map ||
        raw['values'] is! Map ||
        raw['socialStatuses'] is! List ||
        raw['noMiddleName'] is! bool ||
        raw['fatherUnknown'] is! bool ||
        raw['motherUnknown'] is! bool) {
      throw const FormatException('Invalid personal card');
    }
    final values = <PersonalCardField, String>{};
    for (final entry in (raw['values'] as Map).entries) {
      final field = PersonalCardField.values
          .where((f) => f.name == entry.key)
          .firstOrNull;
      if (field == null || entry.value is! String) {
        throw const FormatException('Invalid card field');
      }
      values[field] = entry.value as String;
    }
    final statuses = <ApplicantSocialStatus>{};
    for (final value in raw['socialStatuses'] as List) {
      final status = ApplicantSocialStatus.values
          .where((s) => s.name == value)
          .firstOrNull;
      if (status == null) throw const FormatException('Invalid social status');
      statuses.add(status);
    }
    return ApplicantPersonalCard(
      values: values,
      socialStatuses: statuses,
      noMiddleName: raw['noMiddleName'] as bool,
      fatherUnknown: raw['fatherUnknown'] as bool,
      motherUnknown: raw['motherUnknown'] as bool,
    );
  }
}

class DraftProgram {
  const DraftProgram({
    required this.id,
    required this.courseId,
    required this.yearId,
    required this.name,
    required this.code,
    this.languageTrack,
    this.admissionId,
  });
  factory DraftProgram.fromProgram(EducationProgram value) => DraftProgram(
    admissionId: value.admissionId,
    id: value.id,
    courseId: value.courseId,
    yearId: value.academicYearId,
    name: value.name,
    code: value.code,
    languageTrack: value.languageTrack,
  );

  final String id, courseId, yearId, name, code;
  final String? languageTrack, admissionId;
  String get key => jsonEncode([yearId, courseId, id, languageTrack]);
  String get label => [
    if (code.isNotEmpty) code,
    name,
    if (languageTrack?.isNotEmpty == true) languageTrack!,
  ].join(' · ');
  Map<String, Object?> toJson() => {
    'id': id,
    'courseId': courseId,
    'yearId': yearId,
    'name': name,
    'code': code,
    'languageTrack': languageTrack,
    'admissionId': admissionId,
  };
  factory DraftProgram.fromJson(Object? raw) {
    if (raw is! Map) throw const FormatException('Invalid program');
    for (final field in ['id', 'courseId', 'yearId', 'name', 'code']) {
      if (raw[field] is! String) {
        throw const FormatException('Invalid program field');
      }
    }
    if ((raw['id'] as String).isEmpty ||
        (raw['courseId'] as String).isEmpty ||
        (raw['yearId'] as String).isEmpty ||
        (raw['languageTrack'] != null && raw['languageTrack'] is! String)) {
      throw const FormatException('Invalid program identity');
    }
    return DraftProgram(
      admissionId: _text(raw['admissionId']),
      id: raw['id'] as String,
      courseId: raw['courseId'] as String,
      yearId: raw['yearId'] as String,
      name: raw['name'] as String,
      code: raw['code'] as String,
      languageTrack: raw['languageTrack'] as String?,
    );
  }
}

class ServerApplication {
  factory ServerApplication(
    String secret,
    Map<String, dynamic> data, {
    String? applicationToken,
    DateTime? expiresAt,
  }) {
    final entry = ServerApplication._(
      secret,
      _summary(data),
      applicationToken: applicationToken,
      expiresAt: expiresAt,
    );
    if (entry.program.isEmpty ||
        entry.status.isEmpty ||
        entry.submittedAt == null ||
        data['contractReviewed'] != true) {
      throw const FormatException('Invalid application');
    }
    return entry;
  }

  ServerApplication._(
    this.secret,
    this.data, {
    this.applicationToken,
    this.expiresAt,
    this.isActivated = false,
  });

  static Map<String, dynamic> _summary(Map data) {
    final application = data['application'];
    if (application is! Map ||
        _text(application['number'])?.trim().isNotEmpty != true) {
      throw const FormatException('Invalid application number');
    }
    return Map.unmodifiable({
      'application': Map<String, String>.unmodifiable({
        for (final key in [
          'number',
          'programmeName',
          'status',
          'submittedAt',
          'updatedAt',
        ])
          key: ?_text(application[key]),
      }),
    });
  }

  final String secret;
  final String? applicationToken;
  final DateTime? expiresAt;
  final bool isActivated;
  bool get canActivate =>
      {'accepted', 'awaiting_contact', 'enrolled'}.contains(status);
  final Map<String, dynamic> data;
  Map get application => data['application'] as Map;
  String get number => application['number'] as String;
  String get program => _text(application['programmeName']) ?? '';
  String get status => _text(application['status']) ?? '';
  DateTime? get submittedAt => _date(application['submittedAt']);
  DateTime? get updatedAt => _date(application['updatedAt']);

  ServerApplication withActivation({
    String? token,
    DateTime? expiresAt,
    required bool activated,
  }) => ServerApplication._(
    secret,
    data,
    applicationToken: activated ? null : token,
    expiresAt: activated ? null : expiresAt,
    isActivated: activated,
  );

  Map<String, dynamic> toJson() => {
    'secret': secret,
    'data': data,
    'applicationToken': applicationToken,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
    'activated': isActivated,
  };
  factory ServerApplication.fromJson(Object? json) {
    if (json is! Map || json['data'] is! Map) {
      throw const FormatException('Invalid stored application');
    }
    final activated =
        json['activated'] == true ||
        _text(json['activatedLogin'])?.trim().isNotEmpty == true;
    return ServerApplication._(
      _text(json['secret']) ?? '',
      _summary(json['data'] as Map),
      applicationToken: activated ? null : _text(json['applicationToken']),
      expiresAt: activated ? null : _date(json['expiresAt']),
      isActivated: activated,
    );
  }
}

String? _text(Object? value) => value is String ? value : null;

DateTime? _date(Object? value) => DateTime.tryParse(_text(value) ?? '');

class AdmissionsDraft {
  AdmissionsDraft({
    ApplicantPersonalCard? card,
    this.program,
    this.savedAt,
    this.contractReviewed = false,
    this.history = const [],
    this.pending,
    this.legacy = false,
    this.reapplying = false,
    this.activationAttempts = const [],
    this.pushSubscription,
    this.pushHandedOff = false,
  }) : card = card ?? ApplicantPersonalCard();
  final ApplicantPersonalCard card;
  final DraftProgram? program;
  final DateTime? savedAt;
  final bool contractReviewed, legacy, reapplying;
  final List<ServerApplication> history;
  final Map<String, dynamic>? pending;
  final List<String> activationAttempts;
  final Map<String, dynamic>? pushSubscription;
  final bool pushHandedOff;
  bool get editable =>
      pending == null &&
      (history.isEmpty || (history.first.status == 'rejected' && reapplying));
  bool get hasSubmittedApplication =>
      history.isNotEmpty && history.first.status != 'rejected';
  bool get canSubmit =>
      pending != null ||
      (editable &&
          program?.admissionId != null &&
          card.isComplete &&
          contractReviewed);
  bool get hasDraftData =>
      card.values.values.any((value) => value.trim().isNotEmpty) ||
      card.socialStatuses.isNotEmpty ||
      card.noMiddleName ||
      card.fatherUnknown ||
      card.motherUnknown ||
      program != null ||
      contractReviewed;
  bool get canResetDraft => editable && hasDraftData;
  bool get showDraftForm => editable || pending != null;

  AdmissionsDraft resetDraft() {
    if (!editable) {
      throw StateError('Submission locked');
    }

    return AdmissionsDraft(
      history: history,
      legacy: legacy,
      reapplying: reapplying,
      activationAttempts: activationAttempts,
      pushSubscription: pushSubscription,
      pushHandedOff: pushHandedOff,
    );
  }

  AdmissionsDraft copy({
    ApplicantPersonalCard? card,
    DraftProgram? program,
    bool? contractReviewed,
    DateTime? savedAt,
    List<ServerApplication>? history,
    Map<String, dynamic>? pending,
    bool clearPending = false,
    bool? legacy,
    bool? reapplying,
    List<String>? activationAttempts,
    Map<String, dynamic>? pushSubscription,
    bool clearPush = false,
    bool? pushHandedOff,
  }) => AdmissionsDraft(
    card: card ?? this.card,
    program: program ?? this.program,
    savedAt: savedAt ?? this.savedAt,
    contractReviewed: contractReviewed ?? this.contractReviewed,
    history: history ?? this.history,
    pending: clearPending ? null : pending ?? this.pending,
    legacy: legacy ?? this.legacy,
    reapplying: reapplying ?? this.reapplying,
    activationAttempts: activationAttempts ?? this.activationAttempts,
    pushSubscription: clearPush
        ? null
        : pushSubscription ?? this.pushSubscription,
    pushHandedOff: pushHandedOff ?? this.pushHandedOff,
  );

  Map<String, Object?> toJson() => {
    'version': 3,
    'program': program?.toJson(),
    'history': history.map((entry) => entry.toJson()).toList(),
    'pending': pending,
    'activationAttempts': activationAttempts,
    'pushSubscription': _pushJson(pushSubscription),
    'pushHandedOff': pushHandedOff,
    'legacy': legacy,
    'reapplying': reapplying,
    'contractReviewed': contractReviewed,
    'savedAt': savedAt?.toUtc().toIso8601String(),
  };

  static Map<String, dynamic>? _pushJson(Object? value) {
    if (value is! Map) return null;
    return {
      for (final key in [
        'number',
        'token',
        'deviceKey',
        'remove',
        'fcmToken',
        'platform',
        'locale',
        'version',
        'acknowledged',
      ])
        if (value[key] case final String field)
          key: field
        else if (value[key] case final bool field)
          key: field
        else if (value[key] case final int field)
          key: field,
    };
  }

  factory AdmissionsDraft.fromJson(Object? raw) {
    if (raw is! Map || !{1, 2, 3}.contains(raw['version'])) {
      throw const FormatException('Invalid draft');
    }
    final pending = raw['pending'];
    if (pending != null && pending is! Map<String, dynamic>) {
      throw const FormatException('Invalid pending submission');
    }
    final entries = raw['history'];
    final history = <ServerApplication>[];
    if (entries is List) {
      for (final entry in entries) {
        try {
          history.add(ServerApplication.fromJson(entry));
        } on FormatException {
          // A damaged entry must not prevent recovery of other submissions.
        }
      }
    }
    DraftProgram? program;
    try {
      if (raw['program'] != null) {
        program = DraftProgram.fromJson(raw['program']);
      }
    } on FormatException {
      // A user can select the program again without replacing a pending request.
    }
    final attempts = raw['activationAttempts'];
    return AdmissionsDraft(
      program: program,
      history: history,
      legacy:
          raw['legacy'] == true ||
          (raw['version'] == 1 &&
              entries is List &&
              entries.length != history.length),
      reapplying: raw['reapplying'] == true,
      pending: pending as Map<String, dynamic>?,
      activationAttempts: attempts is List
          ? attempts.whereType<String>().toList()
          : const [],
      pushSubscription: _pushJson(raw['pushSubscription']),
      pushHandedOff: raw['pushHandedOff'] == true,
      contractReviewed: raw['contractReviewed'] == true,
      savedAt: _date(raw['savedAt']),
    );
  }
}

abstract interface class AdmissionsDraftRepository {
  Future<AdmissionsDraft> read();
  Future<void> write(AdmissionsDraft draft);
  Future<void> clear();
}
