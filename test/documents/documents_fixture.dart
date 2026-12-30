import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_application_1/features/student/documents/data/documents_dto.dart';
import 'package:flutter_application_1/features/student/documents/data/mock_documents_repository.dart';
import 'package:flutter_application_1/features/student/documents/domain/document_models.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents_repository.dart';

// Ответы в точности как в UTS.Mobile-app-developer-guide, разделы 6.42–6.51.

Map<String, Object?> serviceJson({
  String key = 'template:one',
  Object? kind = 'certificate',
  String title = 'Справка с места учёбы',
  String templateId = 'template-one',
  bool isNew = false,
  bool available = true,
  Object? reason,
  Object? opensOn,
  Object? untilUtc,
  bool callerSigns = false,
  List<String> signers = const ['Начальник учебного отдела'],
  Map<String, Object?>? exam,
}) => {
  'key': key,
  'kind': kind,
  'title': title,
  'description': null,
  'templateId': templateId,
  'isNew': isNew,
  'available': available,
  'reason': reason,
  'opensOn': opensOn,
  'untilUtc': untilUtc,
  'callerSigns': callerSigns,
  'signers': signers,
  'exam': exam,
};

Map<String, Object?> examServiceJson({
  String kind = 'retake',
  bool isNew = true,
  String subject = 'Базы данных',
}) => serviceJson(
  key: 'exam:$kind:$subject',
  kind: 'application',
  title: 'Заявление на пересдачу экзамена',
  templateId: 'template-exam',
  isNew: isNew,
  untilUtc: '2026-12-29T10:00:00Z',
  callerSigns: true,
  signers: const [],
  exam: {
    'kind': kind,
    'termID_Enc': 'Qq5+Rr6/Ss==',
    'subjectID_Enc': 'Ll6+Mm7/Nn==',
    'subjectName': subject,
  },
);

Map<String, Object?> formJson({
  List<String> problems = const [],
  List<Map<String, Object?>>? fields,
}) => {
  'id': 'template-one',
  'name': 'Справка с места учёбы',
  'documentType': 'Справка',
  'kind': 'certificate',
  'description': '',
  'sequential': true,
  'layout': 'generated',
  'authorSigns': false,
  'ecpOnly': true,
  'fields':
      fields ??
      [
        fieldJson(name: 'Куда'),
        fieldJson(name: 'ФИО', source: 'profile', value: 'Оспанов Айдар'),
      ],
  'signers': [
    {
      'label': 'Начальник учебного отдела',
      'people': [
        {'fullName': 'Сидорова Светлана', 'position': 'Начальник'},
      ],
    },
  ],
  'recipients': const <Object?>[],
  'header': null,
  'problems': problems,
  'validDays': 30,
};

Map<String, Object?> fieldJson({
  required String name,
  String type = 'text',
  bool required = true,
  Object? source = 'input',
  Object? value,
  List<String> options = const [],
}) => {
  'name': name,
  'label': name,
  'type': type,
  'multiline': false,
  'options': options,
  'required': required,
  'source': source,
  'value': value,
};

Map<String, Object?> documentJson({
  String id = 'doc-1',
  String title = 'Заявление на практику',
  Object? kind = 'application',
  Object? status = 'signing',
  bool canSign = false,
  bool canWithdraw = false,
  bool isAuthor = true,
  bool hasCard = false,
  Object? validUntil,
  Object? templateId = 'template-one',
  Object? closed,
  List<Map<String, Object?>>? signatures,
}) => {
  'id': id,
  'code': 'UTS-7KQ4-M9XP',
  'title': title,
  'documentType': 'Заявление',
  'authorName': 'Оспанов Айдар',
  'createdAtUtc': '2026-12-28T06:56:25Z',
  'fileName': '$title.pdf',
  'sizeBytes': 46500,
  'fromTemplate': true,
  'isAuthor': isAuthor,
  'isRecipient': false,
  'canSign': canSign,
  'status': status,
  'originalUrl': '/api/documents/me/$id/original',
  'signatures':
      signatures ??
      [
        signatureJson(name: 'Ахметова Динара', role: 'Декан', now: !canSign),
      ],
  'recipients': null,
  'canWithdraw': canWithdraw,
  'canReplaceSigners': false,
  'templateId': templateId,
  'closed': closed,
  'signerChanges': null,
  'hasCard': hasCard,
  'ecpOnly': true,
  'bankViews': null,
  'kind': kind,
  'validUntil': validUntil,
};

Map<String, Object?> signatureJson({
  required String name,
  String role = '',
  int step = 1,
  bool mine = false,
  bool now = false,
  Object? signedAt,
}) => {
  'slotId': 'slot-$name',
  'signerName': name,
  'role': role,
  'stepOrder': step,
  'requestedAtUtc': '2026-12-28T06:56:25Z',
  'signedAtUtc': signedAt,
  'method': null,
  'isMine': mine,
  'canSignNow': now,
  'ecp': null,
};

Map<String, Object?> documentsJson(List<Map<String, Object?>> items) => {
  'items': items,
  'totalCount': items.length,
  'pageSize': 20,
};

Map<String, Object?> ecpJson({
  bool enabled = true,
  String state = 'confirmed',
  String text = 'Пояснение сервера',
}) => {
  'enabled': enabled,
  'used': 3,
  'limit': 40,
  'maxBytes': 5242880,
  'binding': enabled
      ? {
          'state': state,
          'iin': 'checked',
          'ownerName': state == 'none' ? null : 'ОСПАНОВ АЙДАР',
          'boundAtUtc': state == 'none' ? null : '2026-12-25T06:56:24Z',
          'text': text,
        }
      : null,
};

SigningOperation operation(
  SigningStatus status, {
  String id = 'operation-1',
  String? error,
  String? mobileLink,
  String? image,
}) => SigningOperation(
  id: id,
  status: status,
  error: error,
  mobileLink: mobileLink,
  image: image,
  expiresAt: DateTime.utc(2026, 12, 28, 10),
);

/// Подменный раздел: ответы задаёт тест, обращения записываются.
class FakeDocumentsRepository implements DocumentsRepository {
  Map<String, Object?> summary = {'waiting': 0, 'newServices': 0};
  List<Map<String, Object?>> services = [];
  bool partial = false;
  Map<String, Object?> form = formJson();
  Map<DocumentSection, List<Map<String, Object?>>> sections = {};
  Map<String, Map<String, Object?>> documents = {};
  Map<String, Object?> ecp = ecpJson();
  String? examDocumentId = 'doc-exam';

  /// Ответы на запуск и опрос подписи; последний повторяется.
  List<Object> starts = [];
  List<Object> polls = [];

  final failures = <String, Object>{};
  final calls = <String>[];

  T _answer<T>(String call, T Function() answer) {
    calls.add(call);
    if (failures[call.split(' ').first] case final failure?) throw failure;
    return answer();
  }

  SigningOperation _next(List<Object> queue) {
    final value = queue.length > 1 ? queue.removeAt(0) : queue.first;
    return value is SigningOperation ? value : throw value;
  }

  @override
  Future<DocumentsSummary> fetchSummary() async =>
      _answer('summary', () => parseSummary(summary));

  @override
  Future<ServiceList> fetchServices() async => _answer(
    'services',
    () => parseServices({'items': services, 'partial': partial}),
  );

  @override
  Future<void> markSeen(String? key) async => _answer('seen $key', () {});

  @override
  Future<DocumentForm> fetchForm(String templateId) async =>
      _answer('form $templateId', () => parseForm(form));

  @override
  Future<Uint8List> preview(
    String templateId,
    Map<String, String> values,
  ) async => _answer('preview $values', demoPdf);

  @override
  Future<StudentDocument> submit(
    String templateId,
    Map<String, String> values,
  ) async => _answer(
    'submit $templateId $values',
    () => parseDocument(documents.values.first),
  );

  @override
  Future<DocumentForm> fetchExamForm(String examKind) async => _answer(
    'examForm $examKind',
    () => parseExamForm({
      'name': 'Заявление',
      'description': null,
      'fields': const <Object?>[],
      'signers': ['Декан'],
    }),
  );

  @override
  Future<ExamRequest> submitExam(
    ServiceExam exam, {
    required String reason,
    required Map<String, String> values,
  }) async => _answer(
    'submitExam ${exam.kind} $reason',
    () => ExamRequest(documentId: examDocumentId),
  );

  @override
  Future<DocumentPage> fetchDocuments(
    DocumentSection section, {
    int page = 1,
  }) async => _answer('list ${section.name} $page', () {
    final all = sections[section] ?? const [];
    return parseDocuments({
      'items': all.skip((page - 1) * 20).take(20).toList(),
      'totalCount': all.length,
      'pageSize': 20,
    });
  });

  @override
  Future<StudentDocument> fetchDocument(String id) async =>
      _answer('document $id', () => parseDocument(documents[id]));

  @override
  Future<Uint8List> downloadOriginal(String id) async =>
      _answer('original $id', demoPdf);

  @override
  Future<Uint8List> downloadSigned(String id) async =>
      _answer('card $id', demoPdf);

  @override
  Future<StudentDocument> withdraw(String id, {String? reason}) async =>
      _answer('withdraw $id $reason', () => parseDocument(documents[id]));

  @override
  Future<StudentDocument> reject(String id, {required String reason}) async =>
      _answer('reject $id $reason', () => parseDocument(documents[id]));

  @override
  Future<EcpState> fetchEcpState() async =>
      _answer('ecp', () => parseEcpState(ecp));

  @override
  Future<SigningOperation> startSigning(String? documentId) async =>
      _answer('start $documentId', () => _next(starts));

  @override
  Future<SigningOperation> fetchSigning(
    String? documentId,
    String operationId,
  ) async => _answer('poll $documentId $operationId', () => _next(polls));
}

/// Хранилище «на устройстве»: переживает пересоздание контейнера.
class MemorySigningStore implements SigningSessionStore {
  final saved = <String, Map<String, Object?>>{};

  @override
  Future<SigningSession?> read(String account) async {
    final value = saved[account];
    return value == null ? null : decodeSession(value);
  }

  @override
  Future<void> write(String account, SigningSession session) async =>
      saved[account] = encodeSession(session);

  @override
  Future<void> clear(String account) async => saved.remove(account);
}

class MemoryDocumentFiles implements DocumentFiles {
  final open = <String>{};
  int cleared = 0;

  @override
  Future<String> save(Uint8List bytes, String fileName) async {
    open.add(fileName);
    return fileName;
  }

  @override
  Future<void> discard(String path) async => open.remove(path);

  @override
  Future<void> clear() async {
    cleared++;
    open.clear();
  }
}
