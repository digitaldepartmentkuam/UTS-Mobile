import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/student/documents/data/api_documents_repository.dart';
import 'package:flutter_application_1/features/student/documents/data/documents_dto.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents.dart';

class _Reply {
  const _Reply(this.status, this.body);
  final int status;
  final Object body;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.replies);
  final List<_Reply> replies;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = replies.removeAt(0);
    final body = reply.body;
    if (body is List<int>) {
      return ResponseBody.fromBytes(body, reply.status);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(ApiDocumentsRepository, _Adapter) _repo(List<_Reply> replies) {
  final adapter = _Adapter(replies);
  final dio = Dio(BaseOptions(baseUrl: 'https://uts.test'))
    ..httpClientAdapter = adapter;
  return (ApiDocumentsRepository(ApiHandler(dio)), adapter);
}

const _document = {
  'id': 'd1',
  'code': 'UTS-AAAA-BBBB',
  'title': 'Договор (тест)',
  'authorName': 'Студент Тест',
  'createdAtUtc': '2026-12-28T06:00:00Z',
  'status': 'signing',
  'isAuthor': true,
  'canSign': true,
  'canWithdraw': true,
  'hasCard': false,
  'signatures': [
    {
      'signerName': 'Студент Тест',
      'role': 'Заявитель',
      'signedAtUtc': null,
      'isMine': true,
      'ecp': null,
    },
  ],
  'closed': null,
};

Future<DocumentFailure> _failure(Future<Object?> Function() action) async {
  try {
    await action();
  } on DocumentFailure catch (failure) {
    return failure;
  }
  fail('expected a DocumentFailure');
}

void main() {
  test('reads the {data} answers that have no success field', () async {
    final (repo, adapter) = _repo([
      const _Reply(200, {
        'data': {
          'items': [_document],
          'totalCount': 1,
          'pageSize': 20,
        },
      }),
    ]);

    final page = await repo.list(scope: 'pending');

    expect(page.items.single.title, 'Договор (тест)');
    expect(page.items.single.status, DocumentStatus.signing);
    expect(page.items.single.canSign, isTrue);
    expect(adapter.requests.single.path, '/api/documents/me');
    expect(adapter.requests.single.queryParameters, {
      'scope': 'pending',
      'page': 1,
    });
    // Reading needs no action header.
    expect(
      adapter.requests.single.headers[ApiDocumentsRepository.actionHeader],
      isNull,
    );
  });

  test('every change carries the action header', () async {
    final (repo, adapter) = _repo([
      const _Reply(200, {'data': _document}),
      const _Reply(201, {'data': _document}),
      const _Reply(200, {
        'data': {'id': 's1', 'state': 'waiting'},
      }),
    ]);

    await repo.reject('d1', 'Нет печати');
    await repo.create('t1', {'a': 'b'});
    await repo.startSigning(documentId: 'd1');

    for (final request in adapter.requests) {
      expect(request.method, 'POST');
      expect(request.headers[ApiDocumentsRepository.actionHeader], '1');
    }
    expect(adapter.requests[0].path, '/api/documents/me/d1/reject');
    expect(adapter.requests[0].data, {'reason': 'Нет печати'});
    expect(adapter.requests[1].path, '/api/documents/catalog/t1');
    expect(adapter.requests[2].path, '/api/documents/me/d1/ecp/qr');
  });

  test('binding and document signing use their own addresses', () async {
    const session = _Reply(200, {
      'data': {'id': 's1', 'state': 'scanned'},
    });
    final (repo, adapter) = _repo([session, session, session]);

    await repo.startSigning();
    await repo.signingState('s1');
    await repo.signingState('s1', documentId: 'd1');

    expect(adapter.requests.map((r) => r.path), [
      '/api/documents/me/ecp/binding/qr',
      '/api/documents/me/ecp/binding/qr/s1',
      '/api/documents/me/d1/ecp/qr/s1',
    ]);
  });

  test('only a real PDF is returned', () async {
    final (repo, _) = _repo([
      _Reply(200, utf8.encode('%PDF-1.7 test')),
      _Reply(200, utf8.encode('<html>error</html>')),
    ]);

    expect(await repo.original('d1'), isNotEmpty);
    expect(
      (await _failure(() => repo.original('d1'))).kind,
      DocumentFailureKind.unavailable,
    );
  });

  test('server refusals keep their text; known ones are recognised', () async {
    Future<DocumentFailure> answer(int status, Object body) {
      final (repo, _) = _repo([_Reply(status, body)]);
      return _failure(() => repo.get('d1'));
    }

    final refused = await answer(409, {
      'success': false,
      'status': 409,
      'message': 'Сейчас не ваша очередь.',
    });
    expect(refused.kind, DocumentFailureKind.refused);
    expect(refused.message, 'Сейчас не ваша очередь.');

    final closed = await answer(403, {
      'success': false,
      'errors': ['not_for_app'],
      'details': {'code': 'not_for_app'},
    });
    expect(closed.kind, DocumentFailureKind.notForApp);
    expect((await answer(404, {})).kind, DocumentFailureKind.notFound);
    expect((await answer(401, {})).kind, DocumentFailureKind.unauthorized);
    expect(
      (await answer(200, {'success': true})).kind,
      DocumentFailureKind.unavailable,
    );
  });

  test('a different EDS name is flagged only when the server says so', () {
    Map<String, dynamic> signature(Object? ecp) => {
      'signerName': 'Студент Тест',
      'role': 'Заявитель',
      'signedAtUtc': '2026-12-28T10:01:00Z',
      'isMine': true,
      'ecp': ecp,
    };
    bool differs(Object? ecp) => decodeSignature(signature(ecp)).ecpNameDiffers;

    expect(differs({'ownerName': 'ДРУГОЙ', 'ownerMatches': false}), isTrue);
    expect(differs({'ownerName': 'ТЕСТ', 'ownerMatches': true}), isFalse);
    expect(differs({'ownerName': 'ТЕСТ'}), isFalse);
    expect(differs(null), isFalse);
  });

  test('an unknown status has no actions', () {
    final document = decodeDocument({..._document, 'status': 'something-new'});
    expect(document.status, DocumentStatus.unknown);
    expect(document.canSign, isFalse);
    expect(document.canWithdraw, isFalse);
  });
}
