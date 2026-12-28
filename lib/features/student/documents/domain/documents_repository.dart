import 'dart:typed_data';

import 'documents.dart';

/// Всё — только за себя: чужие документы сервер не отдаёт.
/// Ошибки — [DocumentFailure].
abstract interface class DocumentsRepository {
  /// [scope]: `pending` — ждут моей подписи, `all` — все мои.
  Future<DocumentPage> list({String scope = 'all', int page = 1});

  Future<UtsDocument> get(String id);

  Future<Uint8List> original(String id);

  /// PDF с подписями, когда подписали все.
  Future<Uint8List> signedCopy(String id);

  Future<UtsDocument> reject(String id, String reason);

  Future<UtsDocument> withdraw(String id);

  Future<List<DocumentTemplate>> catalog();

  Future<TemplateForm> form(String templateId);

  Future<Uint8List> preview(String templateId, Map<String, String> values);

  Future<UtsDocument> create(String templateId, Map<String, String> values);

  Future<EcpState> ecpState();

  /// Начинает подпись документа, а без [documentId] — привязку ЭЦП.
  Future<SigningSession> startSigning({String? documentId});

  Future<SigningSession> signingState(String sessionId, {String? documentId});
}
