import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/syllabus/data/api_syllabus_repository.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_failure.dart';

import 'syllabus_fixture.dart';

/// Очередь ответов. Каждый запрос записывается, чтобы проверить путь и extra.
class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this._responses);

  final List<_Response> _responses;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = _responses.removeAt(0);
    if (response.raw != null) {
      return ResponseBody.fromString(
        response.raw!,
        response.status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Response {
  const _Response(this.status, {this.body, this.raw});
  final int status;
  final Object? body;
  final String? raw;
}

class _ThrowingAdapter implements HttpClientAdapter {
  const _ThrowingAdapter(this.type);
  final DioExceptionType type;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => throw DioException(requestOptions: options, type: type);

  @override
  void close({bool force = false}) {}
}

ApiSyllabusRepository _repository(HttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  dio.httpClientAdapter = adapter;
  return ApiSyllabusRepository(ApiHandler(dio));
}

Future<SyllabusFailure> _failureOf(Future<Object?> future) async {
  try {
    await future;
  } on SyllabusFailure catch (failure) {
    return failure;
  }
  fail('expected SyllabusFailure');
}

void main() {
  group('ApiSyllabusRepository.getSyllabus', () {
    test('200 OK parses the envelope into SyllabusDetails', () async {
      final adapter = _QueueAdapter([
        _Response(200, body: syntheticEnvelope(syntheticSyllabusData())),
      ]);

      final details = await _repository(adapter).getSyllabus('syl-1');

      expect(details.version, '3');
      expect(details.planEntries, hasLength(2));
      expect(details.topics, hasLength(3));
      expect(adapter.requests.single.path, '/api/syllabus/student/view/syl-1');
      expect(adapter.requests.single.method, 'GET');
    });

    test('request is marked as a protected session request', () async {
      final adapter = _QueueAdapter([
        _Response(200, body: syntheticEnvelope(syntheticSyllabusData())),
      ]);

      await _repository(adapter).getSyllabus('syl-1');

      expect(
        adapter.requests.single.extra[sessionPolicyExtraKey],
        SessionRequestPolicy.protected,
      );
    });

    test('path segment is percent-encoded (space, slash and plus)', () async {
      final adapter = _QueueAdapter([
        _Response(200, body: syntheticEnvelope(syntheticSyllabusData())),
      ]);

      await _repository(adapter).getSyllabus('a b/c+');

      expect(
        adapter.requests.single.path,
        '/api/syllabus/student/view/a%20b%2Fc%2B',
      );
    });

    test('empty id fails without a request', () async {
      final adapter = _QueueAdapter([]);

      final failure = await _failureOf(_repository(adapter).getSyllabus('  '));

      expect(failure.kind, SyllabusFailureKind.notFound);
      expect(adapter.requests, isEmpty);
    });

    test('HTTP 401 on a protected route maps to unauthorized', () async {
      final adapter = _QueueAdapter([
        const _Response(
          401,
          body: {'message': 'no session', 'token': 'secret-token'},
        ),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.unauthorized);
      expect(failure.statusCode, 401);
      expect(failure.toString(), isNot(contains('secret-token')));
    });

    test('HTTP 403 maps to forbidden', () async {
      final adapter = _QueueAdapter([
        const _Response(403, body: {'message': 'denied'}),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.forbidden);
    });

    test('HTTP 404 maps to notFound', () async {
      final adapter = _QueueAdapter([
        const _Response(404, body: {'message': 'missing'}),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.notFound);
    });

    test('HTTP 500 maps to server', () async {
      final adapter = _QueueAdapter([
        const _Response(500, body: {'message': 'boom'}),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.server);
      expect(failure.statusCode, 500);
    });

    test('other HTTP 4xx maps to rejected with the server message', () async {
      final adapter = _QueueAdapter([
        const _Response(400, body: {'message': 'bad request'}),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.rejected);
      expect(failure.serverMessage, 'bad request');
    });

    test('success:false envelope maps to rejected', () async {
      final adapter = _QueueAdapter([
        const _Response(
          200,
          body: {
            'success': false,
            'status': 400,
            'message': 'Силлабус закрыт',
            'data': null,
          },
        ),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.rejected);
      expect(failure.serverMessage, 'Силлабус закрыт');
    });

    test('null data is an invalid response, not an empty syllabus', () async {
      final adapter = _QueueAdapter([
        _Response(200, body: syntheticEnvelope(null)),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.invalidResponse);
    });

    test('data that is not an object is an invalid response', () async {
      final adapter = _QueueAdapter([
        _Response(200, body: syntheticEnvelope(['not', 'an', 'object'])),
      ]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.invalidResponse);
    });

    test('malformed JSON body is an invalid response', () async {
      final adapter = _QueueAdapter([const _Response(200, raw: '{not-json')]);

      final failure = await _failureOf(
        _repository(adapter).getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.invalidResponse);
    });

    test('receive timeout maps to timeout', () async {
      final failure = await _failureOf(
        _repository(const _ThrowingAdapter(DioExceptionType.receiveTimeout))
            .getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.timeout);
    });

    test('connection error maps to network', () async {
      final failure = await _failureOf(
        _repository(const _ThrowingAdapter(DioExceptionType.connectionError))
            .getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.network);
    });

    test('cancellation maps to cancelled', () async {
      final failure = await _failureOf(
        _repository(const _ThrowingAdapter(DioExceptionType.cancel))
            .getSyllabus('syl-1'),
      );

      expect(failure.kind, SyllabusFailureKind.cancelled);
    });
  });

  group('ApiSyllabusRepository.listSyllabi', () {
    test('200 OK returns parsed list items and skips broken ones', () async {
      final adapter = _QueueAdapter([
        _Response(
          200,
          body: syntheticEnvelope({
            'items': [
              {
                'subjectID_Enc': 'subject-1',
                'credits': '5',
                'authors': [
                  {'fullName': 'Иванов И.И.'},
                ],
                'syllabi': [
                  {'syllabusID_Enc': 'syl-a', 'enrollmentTypeID_Enc': 'type-a'},
                ],
              },
              {'credits': 3},
            ],
          }),
        ),
      ]);

      final items = await _repository(adapter).listSyllabi();

      expect(items, hasLength(1));
      expect(items.single.subjectIdEnc, 'subject-1');
      expect(items.single.syllabi.single.syllabusIdEnc, 'syl-a');
      expect(adapter.requests.single.path, '/api/syllabus/student/list');
      expect(
        adapter.requests.single.extra[sessionPolicyExtraKey],
        SessionRequestPolicy.protected,
      );
    });

    test('payload without items is an invalid response', () async {
      final adapter = _QueueAdapter([
        _Response(200, body: syntheticEnvelope({'other': 1})),
      ]);

      final failure = await _failureOf(_repository(adapter).listSyllabi());

      expect(failure.kind, SyllabusFailureKind.invalidResponse);
    });

    test(
      'study plan reads the same list and can ask for one semester',
      () async {
        final adapter = _QueueAdapter([
          _Response(
            200,
            body: syntheticEnvelope({
              'yearOfStudy': 2,
              'semesters': [3, 4],
              'currentSemester': 3,
              'items': [
                {
                  'semester': 3,
                  'subjectID_Enc': 'math',
                  'subjectName': 'Математика',
                  'hours': 150,
                  'lectures': 30,
                  'syllabi': [
                    {'syllabusID_Enc': 'syl-1'},
                  ],
                },
              ],
            }),
          ),
        ]);

        final plan = await _repository(adapter).listPlan(semester: 3);

        expect(plan.currentSemester, 3);
        expect(plan.items.single.subjectName, 'Математика');
        expect(plan.items.single.lectures, 30);
        expect(plan.items.single.syllabi.single.syllabusIdEnc, 'syl-1');
        expect(adapter.requests.single.path, '/api/syllabus/student/list');
        expect(adapter.requests.single.queryParameters['semester'], 3);
      },
    );

    test('empty items list is a valid empty result', () async {
      final adapter = _QueueAdapter([
        _Response(200, body: syntheticEnvelope({'items': <Object?>[]})),
      ]);

      expect(await _repository(adapter).listSyllabi(), isEmpty);
    });
  });
}
