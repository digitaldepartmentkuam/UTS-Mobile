import 'package:flutter/foundation.dart';

import '../domain/document_models.dart';

// Разбор ответов documents-api и заявлений grades-api. Незнакомые kind, status,
// state и reason не роняют экран; запись без идентификатора пропускается.

int? _int(Object? value) => value is num ? value.toInt() : null;

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

DateTime? _moment(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;

Map<String, dynamic> _map(Object? value, String what) {
  if (value is Map) return Map<String, dynamic>.from(value);
  throw FormatException('$what is not an object');
}

List<Object?> _list(Object? value, String what) {
  if (value is List) return value;
  throw FormatException('$what is not a list');
}

List<String> _texts(Object? value) => [
  if (value is List)
    for (final item in value) ?_text(item),
];

String _id(Object? value, String what) =>
    _text(value) ?? (throw FormatException('$what has no id'));

DocumentsSummary parseSummary(Object? data) {
  final json = _map(data, 'Summary');
  int count(Object? value) {
    final number = _int(value) ?? 0;
    return number < 0 ? 0 : number;
  }

  return DocumentsSummary(
    waiting: count(json['waiting']),
    newServices: count(json['newServices']),
  );
}

ServiceList parseServices(Object? data) {
  final json = _map(data, 'Services');
  final raw = _list(json['items'], 'items');
  final items = <DocumentService>[
    for (final item in raw)
      if (item is Map) ?_service(item),
  ];
  if (items.length != raw.length) {
    debugPrint('DOCUMENTS: skipped ${raw.length - items.length} service(s)');
  }
  return ServiceList(items: items, partial: json['partial'] == true);
}

DocumentService? _service(Map<Object?, Object?> json) {
  final key = _text(json['key']);
  final template = _text(json['templateId']);
  if (key == null || template == null) return null;
  final rawExam = json['exam'];
  ServiceExam? exam;
  if (rawExam is Map) {
    final kind = _text(rawExam['kind']);
    final term = _text(rawExam['termID_Enc']);
    final subject = _text(rawExam['subjectID_Enc']);
    // Без них заявление нельзя подать, а как обычный шаблон — нельзя тем более.
    if (kind == null || term == null || subject == null) return null;
    exam = ServiceExam(
      kind: kind,
      termIdEnc: term,
      subjectIdEnc: subject,
      subjectName: _text(rawExam['subjectName']) ?? '',
    );
  }
  return DocumentService(
    key: key,
    kind: DocumentKind.fromWire(json['kind']),
    title: _text(json['title']) ?? '',
    description: _text(json['description']),
    templateId: template,
    isNew: json['isNew'] == true,
    available: json['available'] == true,
    reason: ServiceBlockReason.fromWire(json['reason']),
    opensOn: _text(json['opensOn']),
    until: _moment(json['untilUtc']),
    callerSigns: json['callerSigns'] == true,
    signers: _texts(json['signers']),
    exam: exam,
  );
}

/// `data` ответа `GET /api/documents/catalog/{id}`.
DocumentForm parseForm(Object? data) {
  final json = _map(data, 'Form');
  return DocumentForm(
    name: _text(json['name']) ?? '',
    description: _text(json['description']),
    fields: _fields(json['fields']),
    signers: [
      for (final raw in _list(json['signers'], 'signers'))
        if (raw is Map)
          FormSigner(
            label: _text(raw['label']) ?? '',
            people: [
              if (raw['people'] is List)
                for (final person in raw['people'] as List)
                  if (person is Map) ?_text(person['fullName']),
            ],
          ),
    ],
    problems: _texts(json['problems']),
    validDays: _int(json['validDays']),
  );
}

/// `data` ответа `GET /api/grades/student/requests/form`: подписанты строками,
/// все поля заполняет студент.
DocumentForm parseExamForm(Object? data) {
  final json = _map(data, 'Exam form');
  return DocumentForm(
    name: _text(json['name']) ?? '',
    description: _text(json['description']),
    fields: _fields(json['fields']),
    signers: [
      for (final label in _texts(json['signers'])) FormSigner(label: label),
    ],
  );
}

List<DocumentFormField> _fields(Object? value) => [
  for (final raw in _list(value, 'fields'))
    if (raw is Map && raw['name'] is String)
      DocumentFormField(
        name: raw['name'] as String,
        label: _text(raw['label']) ?? raw['name'] as String,
        type: FormFieldType.fromWire(raw['type']),
        multiline: raw['multiline'] == true,
        options: _texts(raw['options']),
        required: raw['required'] == true,
        // У заявлений по экзамену поля `source` нет.
        isInput: raw['source'] == null || raw['source'] == 'input',
        value: _text(raw['value']),
      ),
];

ExamRequest parseExamRequest(Object? data) {
  final json = _map(data, 'Request');
  return ExamRequest(
    documentId: _text(json['documentID']),
    deadline: _moment(json['deadlineAt']),
  );
}

DocumentPage parseDocuments(Object? data) {
  final json = _map(data, 'Documents');
  final raw = _list(json['items'], 'items');
  final items = <StudentDocument>[
    for (final item in raw)
      if (item is Map && _text(item['id']) != null) parseDocument(item),
  ];
  if (items.length != raw.length) {
    debugPrint('DOCUMENTS: skipped ${raw.length - items.length} document(s)');
  }
  final size = _int(json['pageSize']) ?? 0;
  return DocumentPage(
    items: items,
    totalCount: _int(json['totalCount']) ?? items.length,
    pageSize: size > 0 ? size : 20,
  );
}

StudentDocument parseDocument(Object? data) {
  final json = _map(data, 'Document');
  final closed = json['closed'];
  final signatures = json['signatures'];
  return StudentDocument(
    id: _id(json['id'], 'Document'),
    code: _text(json['code']) ?? '',
    title: _text(json['title']) ?? _text(json['documentType']) ?? '',
    kind: DocumentKind.fromWire(json['kind']),
    status: DocumentStatus.fromWire(json['status']),
    fileName: _text(json['fileName']) ?? '',
    authorName: _text(json['authorName']) ?? '',
    isAuthor: json['isAuthor'] == true,
    canSign: json['canSign'] == true,
    canWithdraw: json['canWithdraw'] == true,
    hasCard: json['hasCard'] == true,
    createdAt: _moment(json['createdAtUtc']),
    validUntil: _text(json['validUntil']),
    templateId: _text(json['templateId']),
    signatures: [
      if (signatures is List)
        for (final raw in signatures)
          if (raw is Map)
            DocumentSignature(
              signerName: _text(raw['signerName']) ?? '',
              role: _text(raw['role']) ?? '',
              stepOrder: _int(raw['stepOrder']) ?? 0,
              isMine: raw['isMine'] == true,
              canSignNow: raw['canSignNow'] == true,
              signedAt: _moment(raw['signedAtUtc']),
              ecpOwner: switch (raw['ecp']) {
                {'ownerName': final Object? owner} => _text(owner),
                _ => null,
              },
              ecpNameDiffers: switch (raw['ecp']) {
                {'ownerMatches': false} => true,
                _ => false,
              },
            ),
    ],
    closed: closed is Map
        ? DocumentClosed(
            byName: _text(closed['byName']) ?? '',
            at: _moment(closed['atUtc']),
            reason: _text(closed['reason']),
          )
        : null,
  );
}

EcpState parseEcpState(Object? data) {
  final json = _map(data, 'ECP');
  final binding = json['binding'];
  if (binding is! Map) return EcpState(enabled: json['enabled'] == true);
  return EcpState(
    enabled: json['enabled'] == true,
    binding: EcpBindingState.fromWire(binding['state']),
    ownerName: _text(binding['ownerName']),
    boundAt: _moment(binding['boundAtUtc']),
    text: _text(binding['text']),
  );
}

SigningOperation parseSigning(Object? data) {
  final json = _map(data, 'Operation');
  return SigningOperation(
    id: _id(json['id'], 'Operation'),
    status: SigningStatus.fromWire(json['state']),
    expiresAt: _moment(json['expiresAtUtc']),
    error: _text(json['error']),
    image: _text(json['image']),
    mobileLink: _text(json['mobileLink']),
    businessLink: _text(json['businessLink']),
  );
}

/// Начатая операция для хранения на устройстве. QR не хранится: он большой,
/// а продолжить можно по ссылке.
Map<String, Object?> encodeSession(SigningSession session) => {
  'documentId': session.documentId,
  'title': session.title,
  'id': session.operation.id,
  'state': session.operation.status.name,
  'expiresAtUtc': session.operation.expiresAt?.toIso8601String(),
  'mobileLink': session.operation.mobileLink,
  'businessLink': session.operation.businessLink,
};

SigningSession decodeSession(Object? data) {
  final json = _map(data, 'Session');
  return SigningSession(
    documentId: _text(json['documentId']),
    title: _text(json['title']) ?? '',
    operation: parseSigning(json),
  );
}
