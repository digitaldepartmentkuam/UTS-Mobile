import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/document_models.dart';
import '../domain/documents_failure.dart';
import '../domain/documents_repository.dart';
import 'documents_dto.dart';

/// Protected ApiHandler-репозиторий документов.
///
/// Каждый POST в `/api/documents` несёт `X-UTS-Document-Action: 1`, иначе 400.
/// `POST /me/{id}/sign` здесь намеренно нет: из приложения подпись только ЭЦП.
class ApiDocumentsRepository implements DocumentsRepository {
  const ApiDocumentsRepository(this._handler);

  static const actionHeader = 'X-UTS-Document-Action';
  static const _root = '/api/documents';
  static const _slow = Duration(seconds: 60);

  final ApiHandler _handler;

  Options _options({bool action = false, bool bytes = false}) => Options(
    extra: const {sessionPolicyExtraKey: SessionRequestPolicy.protected},
    headers: action ? const {actionHeader: '1'} : null,
    responseType: bytes ? ResponseType.bytes : null,
    // Сервер собирает PDF и обращается к SIGEX.
    receiveTimeout: action || bytes ? _slow : null,
  );

  Future<T> _get<T>(
    String operation,
    String path,
    T Function(Object?) decode, {
    Map<String, dynamic>? query,
  }) => _guard(
    operation,
    () async => (await _handler.getData<T>(
      path,
      queryParameters: query,
      decode: decode,
      options: _options(),
    )).data,
  );

  Future<T> _post<T>(
    String operation,
    String path,
    T Function(Object?) decode, {
    Object? data,
  }) => _guard(
    operation,
    () async => (await _handler.postData<T>(
      path,
      data: data,
      decode: decode,
      options: _options(action: path.startsWith(_root)),
    )).data,
  );

  String _me(String id) => '$_root/me/${Uri.encodeComponent(id)}';

  String _catalog(String id) => '$_root/catalog/${Uri.encodeComponent(id)}';

  @override
  Future<DocumentsSummary> fetchSummary() =>
      _get('summary', '$_root/me/summary', parseSummary);

  @override
  Future<ServiceList> fetchServices() =>
      _get('services', '$_root/services', parseServices);

  @override
  Future<void> markSeen(String? key) => _post<void>(
    'seen',
    '$_root/services/seen',
    (_) {},
    data: {'key': key},
  );

  @override
  Future<DocumentForm> fetchForm(String templateId) =>
      _get('form', _catalog(templateId), parseForm);

  @override
  Future<Uint8List> preview(String templateId, Map<String, String> values) =>
      _pdf(
        'preview',
        '${_catalog(templateId)}/preview',
        method: 'POST',
        data: {'values': values},
      );

  @override
  Future<StudentDocument> submit(
    String templateId,
    Map<String, String> values,
  ) => _post(
    'submit',
    _catalog(templateId),
    parseDocument,
    data: {'values': values},
  );

  @override
  Future<DocumentForm> fetchExamForm(String examKind) => _get(
    'exam form',
    '/api/grades/student/requests/form',
    parseExamForm,
    query: {'kind': examKind},
  );

  @override
  Future<ExamRequest> submitExam(
    ServiceExam exam, {
    required String reason,
    required Map<String, String> values,
  }) => _post(
    'exam request',
    '/api/grades/student/requests',
    parseExamRequest,
    data: {
      'termID_Enc': exam.termIdEnc,
      'subjectID_Enc': exam.subjectIdEnc,
      'kind': exam.kind,
      'reason': reason,
      'values': values,
    },
  );

  @override
  Future<DocumentPage> fetchDocuments(DocumentSection section, {int page = 1}) {
    final filter = switch (section) {
      DocumentSection.waiting => const {'scope': 'pending'},
      DocumentSection.active => const {'scope': 'all', 'state': 'active'},
      DocumentSection.done => const {'scope': 'all', 'state': 'done'},
      DocumentSection.closed => const {'scope': 'all', 'state': 'closed'},
    };
    return _get(
      'list ${section.name}',
      '$_root/me',
      parseDocuments,
      query: {...filter, 'page': page},
    );
  }

  @override
  Future<StudentDocument> fetchDocument(String id) =>
      _get('document', _me(id), parseDocument);

  @override
  Future<Uint8List> downloadOriginal(String id) =>
      _pdf('original', '${_me(id)}/original');

  @override
  Future<Uint8List> downloadSigned(String id) =>
      _pdf('card', '${_me(id)}/ecp/card');

  @override
  Future<StudentDocument> withdraw(String id, {String? reason}) => _post(
    'withdraw',
    '${_me(id)}/withdraw',
    parseDocument,
    data: {'reason': reason},
  );

  @override
  Future<StudentDocument> reject(String id, {required String reason}) => _post(
    'reject',
    '${_me(id)}/reject',
    parseDocument,
    data: {'reason': reason},
  );

  @override
  Future<EcpState> fetchEcpState() =>
      _get('ecp', '$_root/me/ecp', parseEcpState);

  String _qr(String? documentId) => documentId == null
      ? '$_root/me/ecp/binding/qr'
      : '${_me(documentId)}/ecp/qr';

  @override
  Future<SigningOperation> startSigning(String? documentId) =>
      _post('start signing', _qr(documentId), parseSigning);

  @override
  Future<SigningOperation> fetchSigning(
    String? documentId,
    String operationId,
  ) => _get(
    'signing state',
    '${_qr(documentId)}/${Uri.encodeComponent(operationId)}',
    parseSigning,
  );

  Future<Uint8List> _pdf(
    String operation,
    String path, {
    String method = 'GET',
    Object? data,
  }) => _guard(operation, () async {
    final response = await _handler.request<List<int>>(
      path,
      method: method,
      data: data,
      options: _options(action: method == 'POST', bytes: true),
    );
    final bytes = Uint8List.fromList(response.data ?? const []);
    // Прокси может ответить страницей с кодом 200.
    if (!ascii
        .decode(bytes.take(5).toList(), allowInvalid: true)
        .startsWith('%PDF-')) {
      throw const FormatException('Not a PDF');
    }
    return bytes;
  });

  Future<T> _guard<T>(String operation, Future<T> Function() request) async {
    try {
      return await request();
    } on ApiEnvelopeException catch (error) {
      throw _log(operation, _failure(error.statusCode, error.responseData));
    } on ApiTransportException catch (error) {
      throw _log(
        operation,
        switch (error.kind) {
          ApiTransportFailureKind.http => _failure(
            error.statusCode,
            _json(error.responseData),
          ),
          ApiTransportFailureKind.timeout => const DocumentsFailure(
            DocumentsFailureKind.timeout,
          ),
          ApiTransportFailureKind.connection || ApiTransportFailureKind.tls =>
            const DocumentsFailure(DocumentsFailureKind.network),
          ApiTransportFailureKind.invalidResponse => const DocumentsFailure(
            DocumentsFailureKind.invalidResponse,
          ),
          ApiTransportFailureKind.cancelled ||
          ApiTransportFailureKind.unknown => const DocumentsFailure(
            DocumentsFailureKind.unknown,
          ),
        },
      );
    } on FormatException {
      throw _log(
        operation,
        const DocumentsFailure(DocumentsFailureKind.invalidResponse),
      );
    }
  }

  /// Отказ на запрос PDF приходит байтами, хотя внутри обычный JSON.
  Object? _json(Object? body) {
    if (body is! List<int>) return body;
    try {
      return jsonDecode(utf8.decode(body));
    } on FormatException {
      return null;
    }
  }

  DocumentsFailure _failure(int? status, Object? body) {
    final code = ApiErrorDetails(body).code;
    final kind = DocumentsFailure.classify(status, code);
    final errors = body is Map ? body['errors'] : null;
    final message = body is Map ? body['message'] : null;
    return DocumentsFailure(
      kind,
      statusCode: status,
      code: code,
      messages: switch (kind) {
        DocumentsFailureKind.formIncomplete => [
          if (errors is List)
            for (final error in errors)
              if (error is String && error.trim().isNotEmpty) error,
        ],
        DocumentsFailureKind.profileIncomplete => [
          if (message is String && message.trim().isNotEmpty) message,
        ],
        _ => const [],
      },
    );
  }

  DocumentsFailure _log(String operation, DocumentsFailure failure) {
    debugPrint('DOCUMENTS $operation failed: $failure');
    return failure;
  }
}
