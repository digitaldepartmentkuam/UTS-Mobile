import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/documents/data/api_documents_repository.dart';
import 'package:flutter_application_1/features/student/documents/data/mock_documents_repository.dart';
import 'package:flutter_application_1/features/student/documents/domain/document_models.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/http.dart';
import 'documents_fixture.dart';

ApiDocumentsRepository _repository(HttpClientAdapter adapter) =>
    ApiDocumentsRepository(
      ApiHandler(
        Dio(BaseOptions(baseUrl: 'https://example.invalid'))
          ..httpClientAdapter = adapter,
      ),
    );

Map<String, Object?> _refusal(int status, String code) => {
  'success': false,
  'status': status,
  'message': 'Сообщение сервера',
  'data': null,
  'errors': ['Заполните «Куда»'],
  'details': {'code': code},
};

Future<DocumentsFailure> _failureOf(Future<Object?> future) async {
  try {
    await future;
  } on DocumentsFailure catch (failure) {
    return failure;
  }
  fail('expected DocumentsFailure');
}

class _BytesAdapter implements HttpClientAdapter {
  _BytesAdapter(this.status, this.bytes, this.type);

  final int status;
  final List<int> bytes;
  final String type;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromBytes(
      bytes,
      status,
      headers: {
        Headers.contentTypeHeader: [type],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _operation = {
  'id': 'op',
  'state': 'waiting',
  'expiresAtUtc': '2026-12-28T10:00:00Z',
};

void main() {
  test(
    'every POST to documents carries the action header, GET does not',
    () async {
      final adapter = JsonQueueAdapter([
        JsonReply(200, jsonEnvelope(true)),
        JsonReply(201, jsonEnvelope(documentJson())),
        JsonReply(200, jsonEnvelope(documentJson())),
        JsonReply(200, jsonEnvelope(documentJson())),
        JsonReply(200, jsonEnvelope(_operation)),
        JsonReply(200, jsonEnvelope(_operation)),
        JsonReply(200, jsonEnvelope(_operation)),
        JsonReply(200, jsonEnvelope(_operation)),
      ]);
      final repository = _repository(adapter);
      await repository.markSeen(null);
      await repository.submit('t', {'Куда': 'в банк'});
      await repository.withdraw('d');
      await repository.reject('d', reason: 'Не моё');
      await repository.startSigning('d');
      await repository.startSigning(null);
      await repository.fetchSigning('d', 'op');
      await repository.fetchSigning(null, 'op');

      expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
        'POST /api/documents/services/seen',
        'POST /api/documents/catalog/t',
        'POST /api/documents/me/d/withdraw',
        'POST /api/documents/me/d/reject',
        'POST /api/documents/me/d/ecp/qr',
        'POST /api/documents/me/ecp/binding/qr',
        'GET /api/documents/me/d/ecp/qr/op',
        'GET /api/documents/me/ecp/binding/qr/op',
      ]);
      for (final request in adapter.requests) {
        expect(
          request.headers[ApiDocumentsRepository.actionHeader],
          request.method == 'POST' ? '1' : isNull,
        );
        expect(
          request.extra[sessionPolicyExtraKey],
          SessionRequestPolicy.protected,
        );
      }
      expect(adapter.requests.first.data, {'key': null});
      expect(adapter.requests[1].data, {
        'values': {'Куда': 'в банк'},
      });
      expect(adapter.requests[2].data, {'reason': null});
    },
  );

  test('sections ask the documented filters', () async {
    final adapter = JsonQueueAdapter([
      for (final _ in DocumentSection.values)
        JsonReply(200, jsonEnvelope(documentsJson([documentJson()]))),
    ]);
    final repository = _repository(adapter);
    for (final section in DocumentSection.values) {
      await repository.fetchDocuments(section, page: 2);
    }
    expect(adapter.requests.map((r) => r.queryParameters), [
      {'scope': 'pending', 'page': 2},
      {'scope': 'all', 'state': 'active', 'page': 2},
      {'scope': 'all', 'state': 'done', 'page': 2},
      {'scope': 'all', 'state': 'closed', 'page': 2},
    ]);
  });

  test('an exam request goes to grades with the ids untouched', () async {
    final adapter = JsonQueueAdapter([
      JsonReply(
        200,
        jsonEnvelope({
          'requestID_Enc': 'r',
          'kind': 'appeal',
          'state': 'draft',
          'reason': 'Причина подачи',
          'documentID': 'doc-exam',
          'deadlineAt': '2026-12-29T10:00:00Z',
        }),
      ),
    ]);
    const exam = ServiceExam(
      kind: 'appeal',
      termIdEnc: 'Qq5+/==',
      subjectIdEnc: 'Ll6+/==',
      subjectName: 'Базы данных',
    );
    final request = await _repository(adapter)
        .submitExam(exam, reason: 'Причина подачи', values: const {});
    expect(request.documentId, 'doc-exam');
    expect(adapter.requests.single.path, '/api/grades/student/requests');
    expect(adapter.requests.single.data, {
      'termID_Enc': 'Qq5+/==',
      'subjectID_Enc': 'Ll6+/==',
      'kind': 'appeal',
      'reason': 'Причина подачи',
      'values': const <String, String>{},
    });
  });

  for (final (status, code, kind) in [
    (404, 'signing_unavailable', DocumentsFailureKind.signingUnavailable),
    (409, 'ecp_unavailable', DocumentsFailureKind.signingUnavailable),
    (409, 'ecp_not_bound', DocumentsFailureKind.ecpNotBound),
    (404, 'operation_not_found', DocumentsFailureKind.operationNotFound),
    (409, 'already_signed', DocumentsFailureKind.alreadySigned),
    (409, 'not_your_turn', DocumentsFailureKind.notYourTurn),
    (409, 'document_closed', DocumentsFailureKind.documentClosed),
    (409, 'document_complete', DocumentsFailureKind.documentComplete),
    (422, 'document_changed', DocumentsFailureKind.documentChanged),
    (400, 'request_exists', DocumentsFailureKind.requestExists),
    (400, 'request_closed', DocumentsFailureKind.requestClosed),
    (409, 'template_missing', DocumentsFailureKind.templateMissing),
    (429, 'rate_limited', DocumentsFailureKind.rateLimited),
    (503, 'documents_unavailable', DocumentsFailureKind.unavailable),
    (403, 'not_for_app', DocumentsFailureKind.notForApp),
    (503, 'something_new', DocumentsFailureKind.unavailable),
    (418, 'something_new', DocumentsFailureKind.unknown),
  ]) {
    test('$status $code is told apart', () async {
      final adapter = JsonQueueAdapter([
        JsonReply(status, _refusal(status, code)),
      ]);
      final failure = await _failureOf(_repository(adapter).startSigning('d'));
      expect(failure.kind, kind);
      expect(failure.code, code);
      expect(failure.messages, isEmpty);
    });
  }

  test('server text is kept only for the form', () async {
    final adapter = JsonQueueAdapter([
      JsonReply(422, _refusal(422, 'form_incomplete')),
      JsonReply(422, _refusal(422, 'author_incomplete')),
    ]);
    final repository = _repository(adapter);
    expect((await _failureOf(repository.submit('t', {}))).messages, [
      'Заполните «Куда»',
    ]);
    expect((await _failureOf(repository.submit('t', {}))).messages, [
      'Сообщение сервера',
    ]);
  });

  test('a PDF is returned as bytes', () async {
    final adapter = _BytesAdapter(200, demoPdf(), 'application/pdf');
    final bytes = await _repository(adapter).preview('t', {'Куда': 'в банк'});
    expect(bytes, demoPdf());
    expect(adapter.request!.path, '/api/documents/catalog/t/preview');
    expect(adapter.request!.headers[ApiDocumentsRepository.actionHeader], '1');
  });

  test(
    'a refusal of a PDF keeps its code although it comes as bytes',
    () async {
      final adapter = _BytesAdapter(
        409,
        utf8.encode(jsonEncode(_refusal(409, 'card_not_ready'))),
        'application/json',
      );
      final failure = await _failureOf(
        _repository(adapter).downloadSigned('d'),
      );
      expect(failure.kind, DocumentsFailureKind.cardNotReady);
    },
  );

  test('a page instead of a PDF is refused', () async {
    final adapter = _BytesAdapter(200, utf8.encode('<html>'), 'text/html');
    final failure = await _failureOf(
      _repository(adapter).downloadOriginal('d'),
    );
    expect(failure.kind, DocumentsFailureKind.invalidResponse);
  });
}
