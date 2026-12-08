import 'package:flutter_application_1/features/student/profile/domain/person_card_failure.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_repository.dart';
import 'package:flutter_application_1/features/student/profile/data/person_card_dto.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_labels.dart';
import 'package:flutter/widgets.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/student/profile/data/api_person_card_repository.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ApiPersonCardRepository _repo(_Adapter adapter) => ApiPersonCardRepository(
  ApiHandler(
    Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter,
  ),
);

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object?> _cardJson() => {
  'studentID_Enc': 'enc-1',
  'fullName': 'Test Student',
  'personalDataAvailable': true,
  'state': 'Verified',
  'can': {
    'editPersonal': false,
    'editContacts': true,
    'setDormitory': true,
    'revealIds': true,
    'writeNote': true,
  },
  'personal': {
    'lastNameLatin': 'Aliyev',
    'firstNameLatin': 'Ali',
    'hasIin': true,
    'iinMasked': '0501********',
    'birthDate': '2005-01-02',
    'sex': 'Male',
    'isLocal': false,
    'cameFromCountry': 'KZ',
    'verifiedAt': '2026-09-01T10:00:00Z',
  },
  'document': {
    'kind': 'IdentityCard',
    'hasNumber': true,
    'numberMasked': '**** 123',
  },
  'contacts': {
    'phone': '77011234567',
    'email': 'ali@example.test',
    'relatives': [
      {'kind': 'Mother', 'fullName': 'Aliyeva A.', 'contact': '+77010000000'},
    ],
  },
  'study': {'dormitoryNeed': 'Needed', 'courseYear': 2, 'hasGrant': true},
  'notes': [
    {'noteID_Enc': 'n1', 'text': 'Wrong patronymic', 'reply': null},
  ],
  'required': ['lastNameLatin'],
  'missing': [],
};

void main() {
  test('parses the card and keeps unknown values as null', () {
    final card = PersonCardDto.fromJson(_cardJson());

    expect(card.state, 'Verified');
    expect(card.can.setDormitory, isTrue);
    expect(card.can.editPersonal, isFalse);
    expect(card.personal.iinMasked, '0501********');
    expect(card.personal.birthDate, DateTime(2005, 1, 2));
    expect(card.personal.verifiedAt, isNotNull);
    expect(card.personal.bornAbroad, isNull);
    expect(card.document.numberMasked, '**** 123');
    expect(card.contacts.vk, isNull);
    expect(card.contacts.relatives.single.fullName, 'Aliyeva A.');
    expect(card.study.courseYear, 2);
    expect(card.study.dormitoryNeed, 'Needed');
    expect(card.notes.single.closedAt, isNull);
  });

  test('contacts body keeps the account phone and relatives', () {
    final card = PersonCardDto.fromJson(_cardJson());
    final body = card.contacts.toRequestJson();

    expect(body['phone'], '77011234567');
    expect(body['relatives'], [
      {'kind': 'Mother', 'fullName': 'Aliyeva A.', 'contact': '+77010000000'},
    ]);
  });

  test('date-only values keep the calendar day written in the string', () {
    final card = PersonCardDto.fromJson({
      'personal': {'birthDate': '2005-01-02T00:00:00Z'},
      'document': {'issuedOn': '2020-12-31', 'validUntil': '2030-01-01'},
      'study': {'admissionDate': '2024-09-01'},
    });

    expect(card.personal.birthDate, DateTime(2005, 1, 2));
    expect(card.personal.toRequestJson()['birthDate'], '2005-01-02');
    expect(card.document.issuedOn, DateTime(2020, 12, 31));
    expect(card.document.toRequestJson()['issuedOn'], '2020-12-31');
    expect(card.document.validUntil, DateTime(2030, 1, 1));
    expect(card.study.admissionDate, DateTime(2024, 9, 1));
  });

  test('personal body never sends the ИИН unless the form changes it', () {
    final body = PersonCardDto.fromJson(_cardJson()).personal.toRequestJson();

    expect(body['iin'], isNull);
    expect(body['clearIin'], isFalse);
    expect(body['birthDate'], '2005-01-02');
    expect(body['sex'], 'Male');
  });

  test('document body never sends the number unless the form changes it', () {
    final body = PersonCardDto.fromJson(_cardJson()).document.toRequestJson();

    expect(body['number'], isNull);
    expect(body['clearNumber'], isFalse);
    expect(body['kind'], 'IdentityCard');
  });

  test('labels: unknown codes are shown as they are', () {
    expect(
      labelOf(sexLabels(lookupAppLocalizations(const Locale('ru'))), 'Male'),
      'Мужской',
    );
    expect(
      labelOf(sexLabels(lookupAppLocalizations(const Locale('ru'))), 'Other'),
      'Other',
    );
    expect(
      labelOf(sexLabels(lookupAppLocalizations(const Locale('ru'))), null),
      isNull,
    );
  });

  test('loads the card through the protected session policy', () async {
    final adapter = _Adapter(
      (_) async => _json(200, {'success': true, 'data': _cardJson()}),
    );

    final card = await _repo(adapter).getMine();

    expect(card.fullName, 'Test Student');
    expect(adapter.requests.single.path, '/api/auth/card');
    expect(adapter.requests.single.method, 'GET');
  });

  test('sends the dormitory answer by enum name', () async {
    final adapter = _Adapter(
      (_) async => _json(200, {'success': true, 'data': _cardJson()}),
    );

    await _repo(adapter).saveDormitory('NotNeeded');

    final request = adapter.requests.single;
    expect(request.path, '/api/auth/card/dormitory');
    expect(request.method, 'PUT');
    expect(request.data, {'dormitoryNeed': 'NotNeeded'});
  });

  test('reveal returns the full value for the named field', () async {
    final adapter = _Adapter(
      (_) async => _json(200, {
        'success': true,
        'data': {'value': '050102300123'},
      }),
    );

    final value = await _repo(adapter).reveal('iin');

    expect(value, '050102300123');
    expect(adapter.requests.single.data, {'field': 'iin'});
  });

  test('maps the ИИН mismatch refusal with the fields that differ', () async {
    final adapter = _Adapter(
      (_) async => _json(400, {
        'success': false,
        'message': 'ИИН не сходится',
        'details': {
          'code': 'card_iin_mismatch',
          'differs': ['birthDate', 'sex'],
        },
      }),
    );

    await expectLater(
      _repo(adapter).savePersonal(
        const CardUpdate(CardPersonal(), {CardField.iin: '050102300123'}),
      ),
      throwsA(
        isA<PersonCardFailure>()
            .having((f) => f.type, 'type', PersonCardFailureType.iinMismatch)
            .having((f) => f.differs, 'differs', ['birthDate', 'sex']),
      ),
    );
  });

  test('maps a locked card and invalid fields', () async {
    final locked = _Adapter(
      (_) async => _json(409, {
        'success': false,
        'details': {'code': 'card_locked'},
      }),
    );
    await expectLater(
      _repo(locked).saveDocument(
        const CardUpdate(CardDocument(), {CardField.kind: 'Passport'}),
      ),
      throwsA(
        isA<PersonCardFailure>().having(
          (f) => f.type,
          'type',
          PersonCardFailureType.locked,
        ),
      ),
    );

    final invalid = _Adapter(
      (_) async => _json(400, {
        'success': false,
        'details': {
          'code': 'card_invalid',
          'fields': {'lastNameLatin': 'latin_only'},
        },
      }),
    );
    await expectLater(
      _repo(invalid).savePersonal(
        const CardUpdate(CardPersonal(), {CardField.lastNameLatin: 'Иванов'}),
      ),
      throwsA(
        isA<PersonCardFailure>()
            .having((f) => f.type, 'type', PersonCardFailureType.invalid)
            .having((f) => f.fields, 'fields', {'lastNameLatin': 'latin_only'}),
      ),
    );
  });

  test('maps a server error without a code to the server type', () async {
    final adapter = _Adapter((_) async => _json(500, {'success': false}));

    await expectLater(
      _repo(adapter).writeNote('Ошибка в дате'),
      throwsA(
        isA<PersonCardFailure>().having(
          (f) => f.type,
          'type',
          PersonCardFailureType.server,
        ),
      ),
    );
  });
}
