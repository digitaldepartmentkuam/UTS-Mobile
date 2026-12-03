import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/academic_calendar/data/api_academic_calendar_repository.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar_failure.dart';

import 'calendar_fixture.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body, {this.status = 200, this.failure});
  final Object? body;
  final int status;
  final DioExceptionType? failure;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    if (failure != null) {
      throw DioException(requestOptions: options, type: failure!);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  ApiAcademicCalendarRepository repository(_Adapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://calendar.invalid'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    return ApiAcademicCalendarRepository(ApiHandler(dio));
  }

  test(
    'calendar endpoint uses explicit encrypted year and protected policy only',
    () async {
      final adapter = _Adapter(calendarEnvelope());
      final calendar = await repository(adapter).calendar('enc-year-2026');
      expect(calendar.periods.length, 2);
      final request = adapter.requests.single;
      expect(request.path, '/api/timetable/academic-calendar/me/full');
      expect(request.queryParameters, {'academicYearIdEnc': 'enc-year-2026'});
      expect(
        request.extra[sessionPolicyExtraKey],
        SessionRequestPolicy.protected,
      );
    },
  );
  test('reference endpoint includes custom and inactive types', () async {
    final adapter = _Adapter(typesEnvelope());
    expect((await repository(adapter).types()).last.value, 11);
    expect(
      adapter.requests.single.path,
      '/api/timetable/academic-calendar/period-types/options',
    );
    expect(adapter.requests.single.queryParameters, isEmpty);
  });
  test(
    'years uses confirmed ID, optional evidenced label and accepts empty list',
    () async {
      final adapter = _Adapter({
        'success': true,
        'status': 200,
        'message': '',
        'data': [
          {'academicYearID_Enc': 'id'},
        ],
      });
      expect((await repository(adapter).years()).single.name, isNull);
      expect(adapter.requests.single.path, '/api/academicyear/all');
      expect(
        await repository(
          _Adapter({'success': true, 'status': 200, 'message': '', 'data': []}),
        ).years(),
        isEmpty,
      );
    },
  );
  for (final (status, kind) in [
    (400, CalendarFailureKind.invalidRequest),
    (401, CalendarFailureKind.unauthorized),
    (403, CalendarFailureKind.unavailable),
    (404, CalendarFailureKind.unassigned),
    (409, CalendarFailureKind.groupUnresolved),
    (429, CalendarFailureKind.rateLimited),
    (500, CalendarFailureKind.server),
    (503, CalendarFailureKind.server),
  ]) {
    for (final envelopeOnly in [false, true]) {
      test(
        '$status ${envelopeOnly ? 'envelope' : 'HTTP'} is typed, single request',
        () async {
          final adapter = _Adapter({
            'success': false,
            'status': status,
            'message': 'Admin text',
            'data': null,
            'errors': ['not_for_app'],
            'details': {'code': 'not_for_app'},
          }, status: envelopeOnly ? 200 : status);
          await expectLater(
            repository(adapter).calendar('enc-year-2026'),
            throwsA(
              isA<AcademicCalendarFailure>().having(
                (e) => e.kind,
                'kind',
                kind,
              ),
            ),
          );
          expect(
            adapter.requests.length,
            1,
          ); // No feature refresh, retry or logout.
        },
      );
    }
  }
  test('dictionary 404 does not imply no assigned calendar', () async {
    await expectLater(
      repository(_Adapter({}, status: 404)).types(),
      throwsA(
        isA<AcademicCalendarFailure>().having(
          (e) => e.kind,
          'kind',
          CalendarFailureKind.unknown,
        ),
      ),
    );
  });
  for (final body in [
    null,
    [],
    {},
    {'success': 'true'},
    {'success': true, 'status': 200, 'message': '', 'data': null},
    {'success': true, 'status': 200, 'message': '', 'data': {}},
  ]) {
    test('malformed envelope or payload $body is not empty calendar', () async {
      await expectLater(
        repository(_Adapter(body)).calendar('enc-year-2026'),
        throwsA(
          isA<AcademicCalendarFailure>().having(
            (e) => e.kind,
            'kind',
            CalendarFailureKind.malformed,
          ),
        ),
      );
    });
  }
  test('wrong year response is rejected', () async {
    await expectLater(
      repository(_Adapter(calendarEnvelope())).calendar('another-year'),
      throwsA(
        isA<AcademicCalendarFailure>().having(
          (e) => e.kind,
          'kind',
          CalendarFailureKind.malformed,
        ),
      ),
    );
  });
  for (final (transport, kind) in [
    (DioExceptionType.connectionTimeout, CalendarFailureKind.timeout),
    (DioExceptionType.receiveTimeout, CalendarFailureKind.timeout),
    (DioExceptionType.connectionError, CalendarFailureKind.offline),
    (DioExceptionType.cancel, CalendarFailureKind.cancelled),
  ]) {
    test('transport $transport maps to $kind', () async {
      await expectLater(
        repository(_Adapter(null, failure: transport)).types(),
        throwsA(
          isA<AcademicCalendarFailure>().having((e) => e.kind, 'kind', kind),
        ),
      );
    });
  }
}
