import 'dart:convert';
import 'dart:typed_data';

import '../domain/document_models.dart';
import '../domain/documents_failure.dart';
import '../domain/documents_repository.dart';

/// Демо-раздел для debug-сборки: документы создаются, подписываются и
/// отзываются в памяти. Подпись «проходит» сама через несколько опросов.
class MockDocumentsRepository implements DocumentsRepository {
  final _seen = <String>{};
  bool _listSeen = false;
  bool _bound = false;
  int _sequence = 10;
  final _polls = <String, int>{};
  late final List<StudentDocument> _documents = [
    _document(
      id: 'demo-1',
      title: 'Заявление на академический отпуск',
      kind: DocumentKind.application,
      status: DocumentStatus.signing,
      canSign: true,
      canWithdraw: true,
      templateId: 'leave',
      signatures: [_mine(now: true), _dean()],
    ),
    _document(
      id: 'demo-2',
      title: 'Справка с места учёбы',
      kind: DocumentKind.certificate,
      status: DocumentStatus.signing,
      canWithdraw: true,
      templateId: 'study',
      signatures: [_office(now: true)],
    ),
    _document(
      id: 'demo-3',
      title: 'Справка для военкомата',
      kind: DocumentKind.certificate,
      status: DocumentStatus.signed,
      hasCard: true,
      validUntil: '2027-01-20',
      templateId: 'military',
      signatures: [_office(signed: true)],
    ),
    _document(
      id: 'demo-4',
      title: 'Заявление на смену группы',
      kind: DocumentKind.application,
      status: DocumentStatus.rejected,
      templateId: 'group',
      signatures: [_mine(signed: true), _dean()],
      closed: DocumentClosed(
        byName: 'Ахметова Динара Сериковна',
        at: DateTime.utc(2026, 12, 20, 6, 30),
        reason: 'В выбранной группе нет свободных мест.',
      ),
    ),
  ];

  static DocumentSignature _mine({bool now = false, bool signed = false}) =>
      DocumentSignature(
        signerName: 'Оспанов Айдар Дмитриевич',
        role: '',
        stepOrder: 1,
        isMine: true,
        canSignNow: now,
        signedAt: signed ? DateTime.utc(2026, 12, 18, 9) : null,
      );

  static DocumentSignature _dean({bool now = false}) => DocumentSignature(
    signerName: 'Ахметова Динара Сериковна',
    role: 'Декан',
    stepOrder: 2,
    isMine: false,
    canSignNow: now,
  );

  static DocumentSignature _office({bool now = false, bool signed = false}) =>
      DocumentSignature(
        signerName: 'Сидорова Светлана Сергеевна',
        role: 'Начальник учебного отдела',
        stepOrder: 1,
        isMine: false,
        canSignNow: now,
        signedAt: signed ? DateTime.utc(2026, 12, 21, 5) : null,
      );

  static StudentDocument _document({
    required String id,
    required String title,
    required DocumentKind kind,
    required DocumentStatus status,
    required List<DocumentSignature> signatures,
    bool canSign = false,
    bool canWithdraw = false,
    bool hasCard = false,
    String? validUntil,
    String? templateId,
    DocumentClosed? closed,
  }) => StudentDocument(
    id: id,
    code: 'UTS-DEMO-${id.split('-').last.padLeft(4, '0')}',
    title: title,
    kind: kind,
    status: status,
    fileName: '$title.pdf',
    authorName: 'Оспанов Айдар Дмитриевич',
    isAuthor: true,
    canSign: canSign,
    canWithdraw: canWithdraw,
    hasCard: hasCard,
    createdAt: DateTime.utc(2026, 12, 18, 8, 30),
    validUntil: validUntil,
    templateId: templateId,
    signatures: signatures,
    closed: closed,
  );

  List<DocumentService> get _services => [
    DocumentService(
      key: 'demo:retake',
      kind: DocumentKind.application,
      title: 'Заявление на пересдачу экзамена',
      description: 'Опишите, почему нужна пересдача.',
      templateId: 'retake',
      isNew: !_seen.contains('demo:retake'),
      available: true,
      callerSigns: true,
      until: DateTime.utc(2027, 1, 5, 10),
      exam: const ServiceExam(
        kind: 'retake',
        termIdEnc: 'demo-term',
        subjectIdEnc: 'demo-subject',
        subjectName: 'Базы данных',
      ),
    ),
    const DocumentService(
      key: 'demo:study',
      kind: DocumentKind.certificate,
      title: 'Справка с места учёбы',
      templateId: 'study',
      isNew: false,
      available: true,
      callerSigns: false,
      signers: ['Начальник учебного отдела'],
    ),
    const DocumentService(
      key: 'demo:group',
      kind: DocumentKind.application,
      title: 'Заявление на смену группы',
      templateId: 'group',
      isNew: false,
      available: true,
      callerSigns: true,
      signers: ['Декан'],
    ),
    const DocumentService(
      key: 'demo:practice',
      kind: DocumentKind.application,
      title: 'Заявление на практику',
      templateId: 'practice',
      isNew: false,
      available: false,
      reason: ServiceBlockReason.notOpenYet,
      opensOn: '2027-01-12',
      callerSigns: true,
      signers: ['Декан'],
    ),
  ];

  DocumentService _service(String templateId) =>
      _services.firstWhere((service) => service.templateId == templateId);

  @override
  Future<DocumentsSummary> fetchSummary() async => DocumentsSummary(
    waiting: _documents.where((document) => document.canSign).length,
    newServices: _listSeen ? 0 : _services.where((s) => s.isNew).length,
  );

  @override
  Future<ServiceList> fetchServices() async =>
      ServiceList(items: _services, partial: false);

  @override
  Future<void> markSeen(String? key) async =>
      key == null ? _listSeen = true : _seen.add(key);

  @override
  Future<DocumentForm> fetchForm(String templateId) async {
    final service = _service(templateId);
    final certificate = service.kind == DocumentKind.certificate;
    return DocumentForm(
      name: service.title,
      validDays: certificate ? 30 : null,
      fields: [
        DocumentFormField(
          name: certificate ? 'Куда' : 'Причина',
          label: certificate ? 'Куда' : 'Причина',
          type: FormFieldType.text,
          multiline: !certificate,
          options: const [],
          required: true,
          isInput: true,
        ),
        const DocumentFormField(
          name: 'ФИО',
          label: 'ФИО',
          type: FormFieldType.text,
          multiline: false,
          options: [],
          required: true,
          isInput: false,
          value: 'Оспанов Айдар Дмитриевич',
        ),
      ],
      signers: [
        for (final signer in service.signers)
          FormSigner(
            label: signer,
            people: [
              certificate
                  ? 'Сидорова Светлана Сергеевна'
                  : 'Ахметова Динара Сериковна',
            ],
          ),
      ],
    );
  }

  @override
  Future<Uint8List> preview(
    String templateId,
    Map<String, String> values,
  ) async => demoPdf();

  @override
  Future<StudentDocument> submit(
    String templateId,
    Map<String, String> values,
  ) async => _create(_service(templateId));

  StudentDocument _create(DocumentService service) {
    final application = service.kind == DocumentKind.application;
    final document = _document(
      id: 'demo-${++_sequence}',
      title: service.title,
      kind: service.kind,
      status: DocumentStatus.signing,
      canSign: application,
      canWithdraw: true,
      templateId: service.templateId,
      signatures: application
          ? [_mine(now: true), _dean()]
          : [_office(now: true)],
    );
    _documents.insert(0, document);
    return document;
  }

  @override
  Future<DocumentForm> fetchExamForm(String examKind) async => DocumentForm(
    name: _service('retake').title,
    description: _service('retake').description,
    fields: const [],
    signers: const [FormSigner(label: 'Декан')],
  );

  @override
  Future<ExamRequest> submitExam(
    ServiceExam exam, {
    required String reason,
    required Map<String, String> values,
  }) async => ExamRequest(
    documentId: _create(_service('retake')).id,
    deadline: DateTime.utc(2027, 1, 5, 10),
  );

  @override
  Future<DocumentPage> fetchDocuments(
    DocumentSection section, {
    int page = 1,
  }) async {
    final items = _documents.where((document) {
      final actual = document.canSign
          ? DocumentSection.waiting
          : document.isClosed
          ? DocumentSection.closed
          : document.status == DocumentStatus.signed
          ? DocumentSection.done
          : DocumentSection.active;
      return actual == section;
    }).toList();
    return DocumentPage(items: items, totalCount: items.length, pageSize: 20);
  }

  int _index(String id) {
    final index = _documents.indexWhere((document) => document.id == id);
    if (index < 0) throw const DocumentsFailure(DocumentsFailureKind.notFound);
    return index;
  }

  @override
  Future<StudentDocument> fetchDocument(String id) async =>
      _documents[_index(id)];

  @override
  Future<Uint8List> downloadOriginal(String id) async => demoPdf();

  @override
  Future<Uint8List> downloadSigned(String id) async => demoPdf();

  StudentDocument _close(String id, DocumentStatus status, String? reason) {
    final index = _index(id);
    final old = _documents[index];
    return _documents[index] = _document(
      id: id,
      title: old.title,
      kind: old.kind,
      status: status,
      templateId: old.templateId,
      signatures: old.signatures,
      closed: DocumentClosed(
        byName: old.authorName,
        at: DateTime.now().toUtc(),
        reason: reason,
      ),
    );
  }

  @override
  Future<StudentDocument> withdraw(String id, {String? reason}) async =>
      _close(id, DocumentStatus.withdrawn, reason);

  @override
  Future<StudentDocument> reject(String id, {required String reason}) async =>
      _close(id, DocumentStatus.rejected, reason);

  @override
  Future<EcpState> fetchEcpState() async => EcpState(
    enabled: true,
    binding: _bound ? EcpBindingState.confirmed : EcpBindingState.none,
    ownerName: _bound ? 'ОСПАНОВ АЙДАР ДМИТРИЕВИЧ' : null,
    boundAt: _bound ? DateTime.now().toUtc() : null,
  );

  @override
  Future<SigningOperation> startSigning(String? documentId) async {
    final id = 'demo-operation-${++_sequence}';
    _polls[id] = 0;
    return SigningOperation(
      id: id,
      status: SigningStatus.waiting,
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
    );
  }

  @override
  Future<SigningOperation> fetchSigning(
    String? documentId,
    String operationId,
  ) async {
    final polls = _polls[operationId];
    if (polls == null) {
      throw const DocumentsFailure(DocumentsFailureKind.operationNotFound);
    }
    _polls[operationId] = polls + 1;
    final status = polls < 2
        ? SigningStatus.waiting
        : polls < 4
        ? SigningStatus.scanned
        : SigningStatus.signed;
    if (status == SigningStatus.signed) {
      if (documentId == null) {
        _bound = true;
      } else {
        final index = _index(documentId);
        final old = _documents[index];
        _documents[index] = _document(
          id: old.id,
          title: old.title,
          kind: old.kind,
          status: DocumentStatus.signing,
          canWithdraw: true,
          templateId: old.templateId,
          signatures: [_mine(signed: true), _dean(now: true)],
        );
      }
    }
    return SigningOperation(id: operationId, status: status);
  }
}

/// Одностраничный PDF с надписью DEMO.
Uint8List demoPdf() {
  const stream = 'BT /F1 36 Tf 220 420 Td (DEMO) Tj ET';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>',
    '<< /Length ${stream.length} >>\nstream\n$stream\nendstream',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final (index, object) in objects.indexed) {
    offsets.add(out.length);
    out.write('${index + 1} 0 obj\n$object\nendobj\n');
  }
  final xref = out.length;
  out.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    out.write('${'$offset'.padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return ascii.encode('$out');
}
