import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/attestation/data/api_grades_repository.dart';
import 'package:flutter_application_1/features/student/attestation/domain/grades_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/http.dart';
import 'grades_fixture.dart';

ApiGradesRepository _repository(JsonQueueAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
    ..httpClientAdapter = adapter;
  return ApiGradesRepository(ApiHandler(dio));
}

Map<String, Object?> _refusal(int status, String code) => {
  'success': false,
  'status': status,
  'message': 'refused',
  'data': null,
  'errors': ['refused'],
  'details': {'code': code},
};

Future<GradesFailure> _failureOf(Future<Object?> future) async {
  try {
    await future;
  } on GradesFailure catch (failure) {
    return failure;
  }
  fail('expected GradesFailure');
}

void main() {
  const term = 'Qq5Rr6Ss7Tt8Uu9Vv0Ww1w==';
  const subject = 'Ll6+Mm7/Nn8==';

  test('current term is asked without termIdEnc', () async {
    final adapter = JsonQueueAdapter([
      JsonReply(200, jsonEnvelope(gradesData())),
    ]);
    final overview = await _repository(adapter).fetchAttestation();
    final request = adapter.requests.single;
    expect(request.path, '/api/grades/student');
    expect(request.method, 'GET');
    expect(request.queryParameters, isEmpty);
    expect(
      request.extra[sessionPolicyExtraKey],
      SessionRequestPolicy.protected,
    );
    expect(overview.subjects, hasLength(1));
  });

  test('ids with +, / and = go through queryParameters', () async {
    final adapter = JsonQueueAdapter([
      JsonReply(200, jsonEnvelope(journalData())),
    ]);
    await _repository(adapter)
        .fetchJournal(subjectIdEnc: subject, termIdEnc: term);
    final request = adapter.requests.single;
    expect(request.path, '/api/grades/student/subject');
    expect(request.queryParameters, {
      'subjectIdEnc': subject,
      'termIdEnc': term,
    });
    final query = request.uri.queryParameters;
    expect(query['subjectIdEnc'], subject);
    expect(query['termIdEnc'], term);
    expect(request.uri.query, isNot(contains('+')));
  });

  test('journal without a subject is refused before the request', () async {
    final adapter = JsonQueueAdapter([]);
    final failure = await _failureOf(
      _repository(adapter).fetchJournal(subjectIdEnc: '  '),
    );
    expect(failure.kind, GradesFailureKind.notFound);
    expect(adapter.requests, isEmpty);
  });

  test(
    'an answer for another term is not shown under the chosen one',
    () async {
      final adapter = JsonQueueAdapter([
        JsonReply(200, jsonEnvelope(gradesData(termIdEnc: 'other'))),
      ]);
      final failure = await _failureOf(
        _repository(adapter).fetchAttestation(termIdEnc: term),
      );
      expect(failure.kind, GradesFailureKind.invalidResponse);
    },
  );

  for (final (status, code, kind) in [
    (403, 'not_student', GradesFailureKind.notStudent),
    (404, 'journal_not_found', GradesFailureKind.notFound),
    (503, 'timetable_unavailable', GradesFailureKind.temporarilyUnavailable),
    (503, 'roster_unavailable', GradesFailureKind.temporarilyUnavailable),
    (503, 'security_unavailable', GradesFailureKind.temporarilyUnavailable),
    (500, 'server_error', GradesFailureKind.server),
    (403, 'not_for_app', GradesFailureKind.notForApp),
  ]) {
    test('$status $code is told apart', () async {
      for (final journal in [false, true]) {
        final adapter = JsonQueueAdapter([
          JsonReply(status, _refusal(status, code)),
        ]);
        final repository = _repository(adapter);
        final failure = await _failureOf(
          journal
              ? repository.fetchJournal(subjectIdEnc: subject)
              : repository.fetchAttestation(),
        );
        expect(failure.kind, kind);
        expect(failure.code, code);
        expect(failure.statusCode, status);
      }
    });
  }

  test('an unknown code falls back to the HTTP status', () async {
    final adapter = JsonQueueAdapter([
      JsonReply(503, _refusal(503, 'something_new')),
    ]);
    final failure = await _failureOf(_repository(adapter).fetchAttestation());
    expect(failure.kind, GradesFailureKind.temporarilyUnavailable);
  });

  test('no connection is a network failure', () async {
    final adapter = OfflineJsonQueueAdapter([]);
    final failure = await _failureOf(_repository(adapter).fetchAttestation());
    expect(failure.kind, GradesFailureKind.network);
  });

  test('a body without the envelope is a malformed answer', () async {
    final adapter = JsonQueueAdapter([
      JsonReply(200, {'data': gradesData()}),
    ]);
    final failure = await _failureOf(_repository(adapter).fetchAttestation());
    expect(failure.kind, GradesFailureKind.invalidResponse);
  });
}
