import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/support/data/api_support_repository.dart';
import 'package:flutter_application_1/features/support/domain/support_repository.dart';

class _Reply {
  const _Reply(this.status, this.body);
  final int status;
  final Object? body;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.replies);
  final List<Object> replies;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = replies.removeAt(0);
    if (reply is DioException) throw reply;
    reply as _Reply;
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _ok(Object? data) => {
  'success': true,
  'status': 200,
  'data': data,
};

Map<String, dynamic> _refused(
  int status,
  String code, [
  Map<String, dynamic>? more,
]) => {
  'success': false,
  'status': status,
  'message': code,
  'errors': [code],
  'details': {'code': code, ...?more},
};

(ApiSupportRepository, _Adapter) _repo(List<Object> replies) {
  final adapter = _Adapter(replies);
  final dio = Dio(BaseOptions(baseUrl: 'https://uts.test'))
    ..httpClientAdapter = adapter;
  return (ApiSupportRepository(ApiHandler(dio)), adapter);
}

const _conversation = {
  'idEnc': 'C1',
  'status': 0,
  'startedAt': '2026-12-10T09:00:00Z',
  'lastMessageAt': '2026-12-10T09:00:00Z',
  'unread': 1,
};

const _line = {
  'idEnc': 'M1',
  'kind': 0,
  'text': 'Привет',
  'at': '2026-12-10T09:00:00Z',
};

Future<SupportFailure> _failure(
  Object reply,
  Future<Object?> Function(ApiSupportRepository) call,
) async {
  final (repo, _) = _repo([reply]);
  try {
    await call(repo);
  } on SupportFailure catch (e) {
    return e;
  }
  fail('expected a failure');
}

void main() {
  test('state asks for the phone and hours in the app language', () async {
    final (repo, adapter) = _repo([
      _Reply(
        200,
        _ok({
          'enabled': true,
          'callCenterPhone': '+7 700 000 00 00',
          'workingHours': 'Пн–Пт',
          'maxLength': 2000,
          'conversation': _conversation,
        }),
      ),
    ]);
    final state = await repo.state(lang: 'kz');
    expect(state.unread, 1);
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/notifications/support/me/state');
    expect(request.queryParameters, {'lang': 'kz'});
  });

  test('thread sends the cursor and the limit only when given', () async {
    final (repo, adapter) = _repo([
      _Reply(
        200,
        _ok({
          'conversation': _conversation,
          'messages': [_line],
        }),
      ),
      _Reply(200, _ok({'conversation': _conversation, 'messages': []})),
    ]);
    final first = await repo.thread(limit: 50);
    expect(first.messages.single.idEnc, 'M1');
    await repo.thread(afterIdEnc: 'M1');
    expect(adapter.requests[0].path, '/api/notifications/support/me/thread');
    expect(adapter.requests[0].queryParameters, {'limit': 50});
    expect(adapter.requests[1].queryParameters, {'after': 'M1'});
  });

  test(
    'send posts the text, the client id and the channel with the language',
    () async {
      final (repo, adapter) = _repo([
        _Reply(
          200,
          _ok({
            'message': _line,
            'conversation': _conversation,
            'duplicate': false,
          }),
        ),
      ]);
      final result = await repo.send(
        text: 'Привет',
        clientId: 'abc12345',
        lang: 'en',
      );
      expect(result.message.idEnc, 'M1');
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/notifications/support/me/send');
      expect(request.queryParameters, {'lang': 'en'});
      expect(request.data, {
        'text': 'Привет',
        'clientId': 'abc12345',
        'channel': 'mobile',
      });
    },
  );

  test('read and close never send an empty body', () async {
    final (repo, adapter) = _repo([
      _Reply(200, _ok(0)),
      _Reply(200, _ok(2)),
      _Reply(200, _ok(true)),
    ]);
    expect(await repo.read(), 0);
    expect(await repo.read(upToIdEnc: 'M9'), 2);
    await repo.close();
    expect(adapter.requests[0].path, '/api/notifications/support/me/read');
    expect(adapter.requests[0].data, <String, dynamic>{});
    expect(adapter.requests[1].data, {'upToEnc': 'M9'});
    expect(adapter.requests[2].path, '/api/notifications/support/me/close');
    expect(adapter.requests[2].data, <String, dynamic>{});
  });

  test('only the person-side paths are ever used (the desk is not reachable from the app)', () async {
    final (repo, adapter) = _repo([
      _Reply(200, _ok({'enabled': true})),
      _Reply(200, _ok({'conversation': null, 'messages': []})),
      _Reply(
        200,
        _ok({
          'message': _line,
          'conversation': _conversation,
          'duplicate': false,
        }),
      ),
      _Reply(200, _ok(0)),
      _Reply(200, _ok(true)),
    ]);
    await repo.state(lang: 'ru');
    await repo.thread();
    await repo.send(text: 't', clientId: 'abc12345', lang: 'ru');
    await repo.read();
    await repo.close();
    for (final request in adapter.requests) {
      expect(request.path, startsWith('/api/notifications/support/me/'));
      expect(request.path, isNot(contains('/admin')));
    }
  });

  group('failures', () {
    test('a switched-off chat', () async {
      final failure = await _failure(
        _Reply(403, _refused(403, 'support_disabled')),
        (r) => r.send(text: 't', clientId: 'abc12345', lang: 'ru'),
      );
      expect(failure.kind, SupportFailureKind.disabled);
      expect(failure.code, 'support_disabled');
    });

    test('too fast carries how long to wait', () async {
      final failure = await _failure(
        _Reply(429, _refused(429, 'rate_limited', {'retryAfter': 45})),
        (r) => r.send(text: 't', clientId: 'abc12345', lang: 'ru'),
      );
      expect(failure.kind, SupportFailureKind.rateLimited);
      expect(failure.retryAfter, const Duration(seconds: 45));
    });

    test('a 429 without a code is still "too fast"', () async {
      final failure = await _failure(
        const _Reply(429, {}),
        (r) => r.send(text: 't', clientId: 'abc12345', lang: 'ru'),
      );
      expect(failure.kind, SupportFailureKind.rateLimited);
    });

    test('empty, too long and a bad id are about the text', () async {
      for (final code in [
        'message_empty',
        'message_too_long',
        'bad_client_id',
      ]) {
        final failure = await _failure(
          _Reply(400, _refused(400, code)),
          (r) => r.send(text: 't', clientId: 'abc12345', lang: 'ru'),
        );
        expect(failure.kind, SupportFailureKind.invalidText, reason: code);
      }
    });

    test('401 and 403 are about the session, 5xx and a dropped connection about the network', () async {
      expect(
        (await _failure(const _Reply(401, {}), (r) => r.thread())).kind,
        SupportFailureKind.unauthorized,
      );
      expect(
        (await _failure(
          _Reply(403, _refused(403, 'not_for_app')),
          (r) => r.thread(),
        )).kind,
        SupportFailureKind.forbidden,
      );
      expect(
        (await _failure(
          _Reply(403, _refused(403, 'sign_in_required')),
          (r) => r.thread(),
        )).kind,
        SupportFailureKind.forbidden,
      );
      expect(
        (await _failure(const _Reply(500, {}), (r) => r.thread())).kind,
        SupportFailureKind.network,
      );
      expect(
        (await _failure(
          DioException.connectionError(
            requestOptions: RequestOptions(path: '/x'),
            reason: 'offline',
          ),
          (r) => r.thread(),
        )).kind,
        SupportFailureKind.network,
      );
    });

    test('a malformed answer is "invalid", never a crash', () async {
      expect(
        (await _failure(
          _Reply(200, _ok('nope')),
          (r) => r.state(lang: 'ru'),
        )).kind,
        SupportFailureKind.invalid,
      );
      expect(
        (await _failure(
          _Reply(
            200,
            _ok({
              'conversation': null,
              'messages': [
                {'idEnc': 'x'},
              ],
            }),
          ),
          (r) => r.thread(),
        )).kind,
        SupportFailureKind.invalid,
      );
    });
  });
}
