import 'helpers/http.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/admissions/programs/data/api_program_repository.dart';

class _Spec {
  const _Spec(this.status, this.body);
  final int status;
  final Object? body;
}

class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this.specs);
  final List<_Spec> specs;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final spec = specs.removeAt(0);
    if (spec.body is List<int>) {
      return ResponseBody.fromBytes(spec.body! as List<int>, spec.status);
    }
    final body = spec.status == 204 ? '' : jsonEncode(spec.body);
    return ResponseBody.fromString(
      body,
      spec.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _ThrowingAdapter implements HttpClientAdapter {
  const _ThrowingAdapter(this.type, {this.error});
  final DioExceptionType type;
  final Object? error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => throw DioException(requestOptions: options, type: type, error: error);

  @override
  void close({bool force = false}) {}
}

class _MalformedJsonAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '{not-json',
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

class _DeferredAdapter implements HttpClientAdapter {
  final started = Completer<void>();
  final response = Completer<ResponseBody>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    started.complete();
    return response.future;
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(HttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  dio.httpClientAdapter = adapter;
  return dio;
}

void main() {
  group('ApiHandler envelope requests', () {
    test('GET preserves query parameters and decodes data', () async {
      final adapter = _QueueAdapter([
        _Spec(200, jsonEnvelope({'value': 7})),
      ]);
      final result = await ApiHandler(_dio(adapter)).getData<int>(
        '/items',
        queryParameters: {'page': 2},
        decode: (data) => (data as Map<String, dynamic>)['value'] as int,
      );

      expect(result.data, 7);
      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.queryParameters, {'page': 2});
    });

    test('POST, PATCH and DELETE preserve method and body once', () async {
      for (final method in ['POST', 'PATCH', 'DELETE']) {
        final adapter = _QueueAdapter([
          _Spec(200, jsonEnvelope({'saved': true})),
        ]);
        final handler = ApiHandler(_dio(adapter));
        bool decode(Object? value) =>
            (value as Map<String, dynamic>)['saved'] as bool;
        if (method == 'POST') {
          await handler.postData('/value', data: {'id': 1}, decode: decode);
        } else if (method == 'PATCH') {
          await handler.patchData('/value', data: {'id': 1}, decode: decode);
        } else {
          await handler.deleteData('/value', data: {'id': 1}, decode: decode);
        }
        expect(adapter.requests, hasLength(1), reason: method);
        expect(adapter.requests.single.method, method);
        expect(adapter.requests.single.data, {'id': 1});
      }
    });

    test('HTTP 200 success false remains a server envelope failure', () async {
      final handler = ApiHandler(
        _dio(
          _QueueAdapter([
            const _Spec(200, {
              'success': false,
              'status': 409,
              'message': 'Conflict',
              'errors': ['duplicate'],
              'data': null,
            }),
          ]),
        ),
      );

      await expectLater(
        handler.getData<Object?>('/value', decode: (value) => value),
        throwsA(
          isA<ApiEnvelopeException>()
              .having((error) => error.statusCode, 'statusCode', 409)
              .having((error) => error.message, 'message', 'Conflict'),
        ),
      );
    });

    test(
      'supports null data and HTTP 204 only when explicitly allowed',
      () async {
        for (final spec in [
          _Spec(200, jsonEnvelope(null)),
          const _Spec(204, null),
        ]) {
          final result = await ApiHandler(_dio(_QueueAdapter([spec])))
              .getData<Object?>(
                '/empty',
                allowNullData: true,
                decode: (value) => value,
              );
          expect(result.data, isNull);
        }
      },
    );

    test('rejects malformed JSON envelope', () async {
      final handler = ApiHandler(_dio(_QueueAdapter([const _Spec(200, [])])));
      await expectLater(
        handler.getData<Object?>('/value', decode: (value) => value),
        throwsA(
          isA<ApiTransportException>().having(
            (error) => error.kind,
            'kind',
            ApiTransportFailureKind.invalidResponse,
          ),
        ),
      );
    });

    test('classifies syntactically invalid JSON as invalid response', () async {
      final handler = ApiHandler(_dio(_MalformedJsonAdapter()));
      await expectLater(
        handler.getData<Object?>('/value', decode: (value) => value),
        throwsA(
          isA<ApiTransportException>().having(
            (error) => error.kind,
            'kind',
            ApiTransportFailureKind.invalidResponse,
          ),
        ),
      );
    });

    test('preserves HTTP status for feature-specific mapping', () async {
      for (final status in [400, 401, 403, 429, 500]) {
        final handler = ApiHandler(
          _dio(
            _QueueAdapter([
              _Spec(status, {
                'message': 'failure-$status',
                'data': {'validationCode': 'code-$status'},
              }),
            ]),
          ),
        );
        await expectLater(
          handler.getData<Object?>('/value', decode: (value) => value),
          throwsA(
            isA<ApiTransportException>()
                .having(
                  (error) => error.kind,
                  'kind',
                  ApiTransportFailureKind.http,
                )
                .having((error) => error.statusCode, 'statusCode', status)
                .having((error) => error.message, 'message', 'failure-$status')
                .having(
                  (error) => error.responseData,
                  'responseData',
                  containsPair(
                    'data',
                    containsPair('validationCode', 'code-$status'),
                  ),
                ),
          ),
          reason: '$status',
        );
      }
    });
  });

  group('ApiHandler transport and raw requests', () {
    test('classifies timeout, TLS and cancellation', () async {
      final cases = {
        const _ThrowingAdapter(DioExceptionType.receiveTimeout):
            ApiTransportFailureKind.timeout,
        const _ThrowingAdapter(DioExceptionType.connectionError):
            ApiTransportFailureKind.connection,
        const _ThrowingAdapter(
          DioExceptionType.connectionError,
          error: 'TLS handshake failed',
        ): ApiTransportFailureKind.tls,
        const _ThrowingAdapter(DioExceptionType.cancel):
            ApiTransportFailureKind.cancelled,
      };
      for (final entry in cases.entries) {
        await expectLater(
          ApiHandler(_dio(entry.key)).request<Object?>('/value', method: 'GET'),
          throwsA(
            isA<ApiTransportException>().having(
              (error) => error.kind,
              'kind',
              entry.value,
            ),
          ),
        );
      }
    });

    test('passes FormData and request options without replacement', () async {
      final adapter = _QueueAdapter([const _Spec(204, null)]);
      final form = FormData.fromMap({'name': 'avatar'});
      await ApiHandler(_dio(adapter)).request<void>(
        '/upload',
        method: 'POST',
        data: form,
        options: Options(extra: const {'policy': 'kept'}),
      );

      expect(adapter.requests.single.data, same(form));
      expect(adapter.requests.single.extra['policy'], 'kept');
    });

    test(
      'returns binary responses without applying envelope parsing',
      () async {
        final response =
            await ApiHandler(
              _dio(
                _QueueAdapter([
                  const _Spec(200, [1, 2, 3]),
                ]),
              ),
            ).request<List<int>>(
              '/photo',
              method: 'GET',
              options: Options(responseType: ResponseType.bytes),
            );

        expect(response.data, [1, 2, 3]);
      },
    );

    test('keeps SessionRequestPolicy in request options', () async {
      final adapter = _QueueAdapter([const _Spec(204, null)]);
      await ApiHandler(_dio(adapter)).request<void>(
        '/protected',
        method: 'GET',
        options: protectedSessionOptions,
      );

      expect(
        adapter.requests.single.extra[sessionPolicyExtraKey],
        SessionRequestPolicy.protected,
      );
    });

    test('stale response is exposed as cancellation', () async {
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final client = ApiClient(
        tokenStore: MemoryTokenStore(),
        coordinator: coordinator,
      );
      final adapter = _DeferredAdapter();
      client.dio.httpClientAdapter = adapter;
      final request = ApiHandler(client.dio)
          .request<Object?>('/old', method: 'GET');
      await adapter.started.future;
      await client.clearSession();
      adapter.response.complete(
        ResponseBody.fromString(
          jsonEncode(jsonEnvelope({})),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );

      await expectLater(
        request,
        throwsA(
          isA<ApiTransportException>().having(
            (error) => error.kind,
            'kind',
            ApiTransportFailureKind.cancelled,
          ),
        ),
      );
    });
  });

  group('ApiProgramRepository integration', () {
    test('decodes paginated programs through ApiHandler', () async {
      final adapter = _QueueAdapter([
        _Spec(
          200,
          jsonEnvelope({
            'items': [
              {
                'id_Enc': 'encoded-program-1',
                'courseID_Enc': 'encoded-course-1',
                'courseCode': '6B001',
                'courseName': 'Test program',
                'courseLanguageTrack': 'EN',
                'parentCourseID_Enc': null,
                'academicYearID_Enc': 'encoded-year-1',
                'academicYear': '2026-2027',
                'educationLevel': 'bachelor',
                'profileSubjects': 'Math, Informatics',
                'examType': 'ent',
                'minScorePaid': 50,
                'minScoreGrant': 65,
              },
            ],
            'totalCount': 1,
            'pageNumber': 1,
            'pageSize': 20,
          }),
        ),
      ]);

      final repository = ApiProgramRepository(_dio(adapter));

      final result = await repository.getPrograms();

      // Проверяем пагинацию.
      expect(result.totalCount, 1);
      expect(result.pageNumber, 1);
      expect(result.pageSize, 20);
      expect(result.hasMore, isFalse);

      // Проверяем список.
      expect(result.items, hasLength(1));

      final program = result.items.single;

      // Проверяем идентификаторы.
      expect(program.id, 'encoded-program-1');
      expect(program.admissionId, isNull);
      expect(program.courseId, 'encoded-course-1');
      expect(program.academicYearId, 'encoded-year-1');

      // Проверяем образовательную программу.
      expect(program.code, '6B001');
      expect(program.name, 'Test program');
      expect(program.educationLevel, 'bachelor');
      expect(program.educationLevelName, 'Бакалавриат');
      expect(program.languageTrack, 'EN');
      expect(program.academicYear, '2026-2027');

      // Проверяем условия поступления.
      expect(program.profileSubjects, 'Math, Informatics');
      expect(program.examType, 'ent');
      expect(program.minScorePaid, 50);
      expect(program.minScoreGrant, 65);

      // Проверяем маршрут.
      expect(adapter.requests.single.path, '/api/admissions/public/catalog');

      // Проверяем параметры пагинации.
      expect(adapter.requests.single.queryParameters['pageNumber'], 1);
      expect(adapter.requests.single.queryParameters['pageSize'], 20);
    });

    test('loads program details by encoded ID', () async {
      final adapter = _QueueAdapter([
        _Spec(
          200,
          jsonEnvelope({
            'baseCourseCode': '6B001',
            'variants': [
              {
                'id_Enc': 'encoded-program-1',
                'courseID_Enc': 'encoded-course-1',
                'courseCode': '6B001',
                'courseName': 'Test program',
                'courseLanguageTrack': 'EN',
                'academicYearID_Enc': 'encoded-year-1',
                'academicYear': '2026-2027',
                'educationLevel': 'bachelor',
                'profileSubjects': 'Math, Informatics',
                'examType': 'ent',
                'minScorePaid': 50,
                'minScoreGrant': 65,
              },
            ],
          }),
        ),
      ]);

      final repository = ApiProgramRepository(_dio(adapter));

      final program = await repository.getCatalogProgram(
        courseId: 'encoded-course-1',
        academicYearId: 'encoded-year-1',
      );

      expect(program.id, 'encoded-program-1');
      expect(program.code, '6B001');
      expect(program.name, 'Test program');

      expect(
        adapter.requests.single.path,
        '/api/admissions/public/catalog/get',
      );
    });
  });
}
