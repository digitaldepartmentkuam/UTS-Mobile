import 'dart:typed_data';

import 'document_models.dart';

/// Документы студента. Все отказы — `DocumentsFailure`.
abstract interface class DocumentsRepository {
  Future<DocumentsSummary> fetchSummary();

  Future<ServiceList> fetchServices();

  /// `null` — список показан, иначе открыта услуга с этим `key`.
  Future<void> markSeen(String? key);

  Future<DocumentForm> fetchForm(String templateId);

  /// PDF предпросмотра; на сервере ничего не сохраняется.
  Future<Uint8List> preview(String templateId, Map<String, String> values);

  Future<StudentDocument> submit(String templateId, Map<String, String> values);

  Future<DocumentForm> fetchExamForm(String examKind);

  Future<ExamRequest> submitExam(
    ServiceExam exam, {
    required String reason,
    required Map<String, String> values,
  });

  Future<DocumentPage> fetchDocuments(DocumentSection section, {int page = 1});

  Future<StudentDocument> fetchDocument(String id);

  /// PDF без подписей, есть всегда.
  Future<Uint8List> downloadOriginal(String id);

  /// PDF с подписями, только при `hasCard`.
  Future<Uint8List> downloadSigned(String id);

  Future<StudentDocument> withdraw(String id, {String? reason});

  Future<StudentDocument> reject(String id, {required String reason});

  Future<EcpState> fetchEcpState();

  /// `documentId == null` — привязка ЭЦП.
  Future<SigningOperation> startSigning(String? documentId);

  Future<SigningOperation> fetchSigning(String? documentId, String operationId);
}

/// Хранит начатую операцию подписи одной учётной записи.
abstract interface class SigningSessionStore {
  Future<SigningSession?> read(String account);
  Future<void> write(String account, SigningSession session);
  Future<void> clear(String account);
}

/// Временные PDF раздела.
abstract interface class DocumentFiles {
  Future<String> save(Uint8List bytes, String fileName);
  Future<void> discard(String path);
  Future<void> clear();
}
