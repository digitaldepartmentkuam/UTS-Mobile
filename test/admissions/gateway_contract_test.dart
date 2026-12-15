import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/admissions/programs/data/api_program_repository.dart';
import 'package:flutter_application_1/features/admissions/contacts/data/api_campus_contacts_repository.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final Object? Function(RequestOptions) reply;
  final requests = <RequestOptions>[];
  int status = 200;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(reply(options)),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

final group = {
  'baseCourseCode': '6B',
  'educationLevel': 'bachelor',
  'variants': [
    {
      'courseID_Enc': 'a+/=',
      'courseCode': '6B',
      'courseName': 'Course',
      'courseLanguageTrack': 'RU',
      'admission': {
        'programID_Enc': 'program',
        'examType': 'ent',
        'profileSubjects': {
          'codes': ['math'],
        },
        'tuitions': [],
      },
    },
    {
      'courseID_Enc': 'other',
      'courseName': 'Other',
      'courseCode': '6B',
      'courseLanguageTrack': 'KK',
      'admission': null,
    },
  ],
};
Map<String, Object?> ok(Object? data) => {'success': true, 'data': data};
void main() {
  test(
    'gateway catalog parameters, group pagination and explicit-year detail',
    () async {
      final adapter = _Adapter(
        (r) => ok(
          r.path.endsWith('/get')
              ? group
              : {
                  'academicYearID_Enc': 'year+/=',
                  'academicYear': '2026-2027',
                  'items': [group],
                  'pageNumber': 2,
                  'pageSize': 1,
                  'totalCount': 3,
                },
        ),
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final repository = ApiProgramRepository(dio);
      final page = await repository.getPrograms(
        page: 2,
        pageSize: 1,
        academicYearId: 'year+/=',
      );
      expect(page.items.length, 2);
      expect(page.items.first.admissionId, 'program');
      expect(page.items.last.admissionId, isNull);
      expect(page.items.last.id, 'other');
      expect(page.hasMore, true);
      expect(page.academicYearId, 'year+/=');
      expect(adapter.requests.first.queryParameters, {
        'pageNumber': 2,
        'pageSize': 1,
        'academicYearIdEnc': 'year+/=',
      });
      final detail = await repository.getCatalogProgram(
        courseId: 'a+/=',
        academicYearId: page.academicYearId,
      );
      expect(detail.courseId, 'a+/=');
      expect(detail.id, 'program');
      expect(detail.admissionId, 'program');
      expect(detail.tuitions, isEmpty);
      expect(detail.profileSubjects, '{"codes":["math"]}');
      expect(adapter.requests.last.path, '/api/admissions/public/catalog/get');
      expect(adapter.requests.last.queryParameters['courseIdEnc'], 'a+/=');
      await expectLater(repository.getPrograms(page: 0), throwsArgumentError);
    },
  );

  for (final entry in {
    400: 'bad_id',
    404: 'not_found',
    429: 'rate_limited',
    503: 'active_year_not_configured',
  }.entries) {
    test('catalog preserves HTTP ${entry.key} refusal code', () async {
      final adapter = _Adapter(
        (_) => {
          'success': false,
          'details': {'code': entry.value},
        },
      )..status = entry.key;
      final repository = ApiProgramRepository(
        Dio()..httpClientAdapter = adapter,
      );
      await expectLater(
        repository.getPrograms(),
        throwsA(
          isA<ApiTransportException>()
              .having((e) => e.statusCode, 'status', entry.key)
              .having((e) => e.details.code, 'code', entry.value),
        ),
      );
      expect(adapter.requests.length, 1);
    });
  }

  test(
    'contacts accepts nullable call center and rejects malformed phones',
    () async {
      var phones = <Object>['123'];
      final adapter = _Adapter(
        (_) => ok({'phones': phones, 'places': [], 'callCenter': null}),
      );
      final repository = ApiCampusContactsRepository(
        ApiHandler(Dio()..httpClientAdapter = adapter),
      );
      expect((await repository.getContacts()).callCenter, isNull);
      phones = [123];
      await expectLater(
        repository.getContacts(),
        throwsA(
          isA<ApiTransportException>().having(
            (e) => e.kind,
            'kind',
            ApiTransportFailureKind.invalidResponse,
          ),
        ),
      );
    },
  );

  test('403 not_for_app preserves session and never refreshes', () async {
    final coordinator = SessionCoordinator();
    final client = ApiClient(coordinator: coordinator);
    addTearDown(client.dispose);
    client.setAccessToken('test-token');
    final adapter = _Adapter(
      (_) => {
        'success': false,
        'details': {'code': 'not_for_app'},
      },
    )..status = 403;
    client.dio.httpClientAdapter = adapter;
    await expectLater(
      ApiHandler(client.dio).getData<Object>(
        '/api/admissions/public/contacts',
        decode: (v) => v!,
        options: protectedSessionOptions,
      ),
      throwsA(
        isA<ApiTransportException>().having(
          (e) => e.details.code,
          'code',
          'not_for_app',
        ),
      ),
    );
    expect(adapter.requests.length, 1);
    expect(client.hasAccessToken, true);
    expect(coordinator.generation, client.generation);
    expect(
      adapter.requests.single.headers['Authorization'],
      'Bearer test-token',
    );
  });

  test('live gateway admissions with a mobile session', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:5000'));
    addTearDown(() => dio.close(force: true));
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) {
          final code = ApiErrorDetails(error.response?.data).code;
          // Deliberately exclude request bodies, headers and token responses.
          printOnFailure(
            'Gateway refusal: ${error.requestOptions.path} HTTP ${error.response?.statusCode} code=$code',
          );
          handler.next(error);
        },
      ),
    );
    final login = await dio.post<Map<String, dynamic>>(
      '/api/auth/mobile/login',
      data: {
        'username': const String.fromEnvironment(
          'LIVE_USERNAME',
          defaultValue: 'student1',
        ),
        'password': const String.fromEnvironment(
          'LIVE_PASSWORD',
          defaultValue: 'default',
        ),
        'deviceKey': 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
        'clientType': 'Android',
      },
    );
    final token = (login.data!['data'] as Map)['accessToken'] as String;
    dio.options.headers['Authorization'] = 'Bearer $token';
    try {
      final repository = ApiProgramRepository(dio);
      final page = await repository.getPrograms(pageSize: 1);
      expect(page.academicYearId, isNotEmpty);
      if (page.items.isNotEmpty) {
        final detail = await repository.getCatalogProgram(
          courseId: page.items.first.courseId,
          academicYearId: page.academicYearId,
        );
        expect(detail.courseId, page.items.first.courseId);
      }
      final contacts = await ApiCampusContactsRepository(ApiHandler(dio))
          .getContacts();
      expect(contacts.phones, isA<List<String>>());
      await expectLater(
        repository.getPrograms(academicYearId: 'invalid-id'),
        throwsA(
          isA<ApiTransportException>().having(
            (e) => e.statusCode,
            'status',
            400,
          ),
        ),
      );
    } finally {
      await dio.post('/api/auth/mobile/logout');
    }
  }, skip: !const bool.fromEnvironment('LIVE_ADMISSIONS'));
}
