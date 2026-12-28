import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/documents.dart';
import '../domain/documents_repository.dart';
import 'documents_dto.dart';

/// documents-api поверх общего [ApiHandler].
///
/// Успешные ответы этого сервиса — `{ "data": … }` без поля `success`, поэтому
/// тело разбирается здесь, а не стандартным конвертом.
class ApiDocumentsRepository implements DocumentsRepository {
  const ApiDocumentsRepository(this._handler);
  final ApiHandler _handler;

  static const _mine = '/api/documents/me';
  static const _catalog = '/api/documents/catalog';

  /// Каждое изменяющее действие сервер принимает только с этим заголовком.
  static const actionHeader = 'X-UTS-Document-Action';

  Options _options({bool action = false, ResponseType? type}) =>
      protectedSessionOptions.copyWith(
        responseType: type,
        headers: action ? {actionHeader: '1'} : null,
      );

  @override
  Future<DocumentPage> list({String scope = 'all', int page = 1}) => _data(
    _mine,
    query: {'scope': scope, 'page': page},
    decode: decodeDocumentPage,
  );

  @override
  Future<UtsDocument> get(String id) =>
      _data('$_mine/${_segment(id)}', decode: decodeDocument);

  @override
  Future<Uint8List> original(String id) =>
      _pdf('$_mine/${_segment(id)}/original');

  @override
  Future<Uint8List> signedCopy(String id) =>
      _pdf('$_mine/${_segment(id)}/ecp/card');

  @override
  Future<UtsDocument> reject(String id, String reason) => _data(
    '$_mine/${_segment(id)}/reject',
    method: 'POST',
    body: {'reason': reason},
    decode: decodeDocument,
  );

  @override
  Future<UtsDocument> withdraw(String id) => _data(
    '$_mine/${_segment(id)}/withdraw',
    method: 'POST',
    body: {'reason': null},
    decode: decodeDocument,
  );

  @override
  Future<List<DocumentTemplate>> catalog() => _guard(() async {
    final data = await _send(_catalog);
    if (data is! List) throw const FormatException('Expected a list');
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) decodeTemplate(item),
    ];
  });

  @override
  Future<TemplateForm> form(String templateId) =>
      _data('$_catalog/${_segment(templateId)}', decode: decodeTemplateForm);

  @override
  Future<Uint8List> preview(String templateId, Map<String, String> values) =>
      _pdf(
        '$_catalog/${_segment(templateId)}/preview',
        method: 'POST',
        body: {'values': values},
      );

  @override
  Future<UtsDocument> create(String templateId, Map<String, String> values) =>
      _data(
        '$_catalog/${_segment(templateId)}',
        method: 'POST',
        body: {'values': values},
        decode: decodeDocument,
      );

  @override
  Future<EcpState> ecpState() => _data('$_mine/ecp', decode: decodeEcpState);

  @override
  Future<SigningSession> startSigning({String? documentId}) => _data(
    documentId == null
        ? '$_mine/ecp/binding/qr'
        : '$_mine/${_segment(documentId)}/ecp/qr',
    method: 'POST',
    decode: decodeSigningSession,
  );

  @override
  Future<SigningSession> signingState(String sessionId, {String? documentId}) =>
      _data(
        documentId == null
            ? '$_mine/ecp/binding/qr/${_segment(sessionId)}'
            : '$_mine/${_segment(documentId)}/ecp/qr/${_segment(sessionId)}',
        decode: decodeSigningSession,
      );

  static String _segment(String value) => Uri.encodeComponent(value);

  Future<T> _data<T>(
    String path, {
    required T Function(Map<String, dynamic>) decode,
    String method = 'GET',
    Object? body,
    Map<String, dynamic>? query,
  }) => _guard(() async {
    final data = await _send(path, method: method, body: body, query: query);
    if (data is! Map) throw const FormatException('Expected an object');
    return decode(Map<String, dynamic>.from(data));
  });

  Future<Object?> _send(
    String path, {
    String method = 'GET',
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    final response = await _handler.request<Object?>(
      path,
      method: method,
      data: body,
      queryParameters: query,
      options: _options(action: method != 'GET'),
    );
    final json = response.data;
    if (json is! Map || !json.containsKey('data')) {
      throw const FormatException('Missing data');
    }
    return json['data'];
  }

  Future<Uint8List> _pdf(String path, {String method = 'GET', Object? body}) =>
      _guard(() async {
        final response = await _handler.request<List<int>>(
          path,
          method: method,
          data: body,
          options: _options(action: method != 'GET', type: ResponseType.bytes),
        );
        final bytes = response.data;
        // Only a PDF is ever handed to the viewer.
        if (bytes == null ||
            bytes.length < 5 ||
            String.fromCharCodes(bytes.take(5)) != '%PDF-') {
          throw const FormatException('Not a PDF');
        }
        return Uint8List.fromList(bytes);
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiTransportException catch (error) {
      throw _failure(error);
    } on FormatException {
      throw const DocumentFailure(DocumentFailureKind.unavailable);
    }
  }

  DocumentFailure _failure(ApiTransportException error) {
    final status = error.statusCode;
    if (error.kind == ApiTransportFailureKind.connection ||
        error.kind == ApiTransportFailureKind.timeout) {
      return const DocumentFailure(DocumentFailureKind.network);
    }
    if (status == 401) {
      return const DocumentFailure(DocumentFailureKind.unauthorized);
    }
    if (status == 403 && error.details.code == 'not_for_app') {
      return const DocumentFailure(DocumentFailureKind.notForApp);
    }
    if (status == 404) {
      return const DocumentFailure(DocumentFailureKind.notFound);
    }
    final message = error.message;
    if (status != null && message != null && message.isNotEmpty) {
      return DocumentFailure(DocumentFailureKind.refused, message);
    }
    return const DocumentFailure(DocumentFailureKind.unavailable);
  }
}
