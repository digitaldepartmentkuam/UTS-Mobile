import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/data/api_attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';

Map<String, dynamic> _summaryDto({
  String term = 'term',
  List<Map<String, dynamic>>? subjects,
  List<Map<String, dynamic>>? absences,
}) => {
  'termID_Enc': term,
  'subjects':
      subjects ??
      [
        {
          'subjectID_Enc': 'subject',
          'marked': 1,
          'present': 0,
          'late': 1,
          'excused': 0,
          'absent': 0,
          'madeUp': 0,
          'ratePct': 100,
          'rateWithExcusedPct': 100,
        },
      ],
  'absences':
      absences ??
      [
        {
          'date': '2026-10-30',
          'weekNo': 9,
          'subjectID_Enc': 'subject',
          'status': 2,
          'isMadeUp': false,
          'topicTitle': null,
        },
      ],
};

class _Response {
  const _Response(this.status, this.body);
  final int status;
  final Object body;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.responses);
  final List<_Response> responses;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = responses.removeAt(0);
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

Dio _dio(_Adapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;

class _SummaryRepository implements AttendanceSummaryRepository {
  int calls = 0;
  final terms = <String>[];
  @override
  Future<MyAttendanceSummary> getMySummary(String termIdEnc) async {
    calls++;
    terms.add(termIdEnc);
    return MyAttendanceSummaryDto.fromJson(_summaryDto(term: termIdEnc));
  }
}

class _CheckinRepository
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) async => const CheckinResult(
    status: 1,
    verdict: CheckinVerdict.present,
    previousStatus: null,
  );
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) async =>
      MyAttendanceStatusDto.fromJson({
        'marked': true,
        'status': 0,
        'codeState': 'closed',
        'codeWindowMin': 0,
      });
  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) => throw UnimplementedError();
  @override
  Future<Map<String, String>> getGroups() => throw UnimplementedError();
  @override
  Future<Map<String, String>> getRooms() => throw UnimplementedError();
  @override
  Future<Map<String, String>> getTeachers() => throw UnimplementedError();
  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) => throw UnimplementedError();
  @override
  Future<StudentProfile> getStudent() => throw UnimplementedError();
  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) => throw UnimplementedError();
  @override
  Future<List<AcademicTerm>> getTerms() => throw UnimplementedError();
}

void main() {
  test('parses confirmed DTO including late status 2 and server rate 100', () {
    final summary = MyAttendanceSummaryDto.fromJson(_summaryDto());
    expect(summary.termIdEnc, 'term');
    expect(summary.subjects.single.late, 1);
    expect(summary.subjects.single.ratePct, 100);
    expect(summary.absences.single.status, AttendanceRecordStatus.late);
  });

  test('accepts empty subjects and absences as empty statistics', () {
    final summary = MyAttendanceSummaryDto.fromJson(
      _summaryDto(subjects: [], absences: []),
    );
    expect(summary.subjects, isEmpty);
    expect(summary.absences, isEmpty);
    expect(summary.ratePct, isNull);
  });

  test('uses marked-weighted rates instead of arithmetic mean', () {
    final summary = MyAttendanceSummaryDto.fromJson(
      _summaryDto(
        absences: [],
        subjects: [
          {
            'subjectID_Enc': 'small',
            'marked': 1,
            'present': 1,
            'late': 0,
            'excused': 0,
            'absent': 0,
            'madeUp': 0,
            'ratePct': 100,
            'rateWithExcusedPct': 100,
          },
          {
            'subjectID_Enc': 'large',
            'marked': 9,
            'present': 0,
            'late': 0,
            'excused': 0,
            'absent': 9,
            'madeUp': 0,
            'ratePct': 0,
            'rateWithExcusedPct': 0,
          },
        ],
      ),
    );
    expect(summary.ratePct, 10);
  });

  test('zero marked never becomes 100 percent', () {
    final row = _summaryDto()['subjects'] as List<Map<String, dynamic>>;
    row.single['marked'] = 0;
    final summary = MyAttendanceSummaryDto.fromJson(
      _summaryDto(subjects: row, absences: []),
    );
    expect(summary.ratePct, isNull);
    expect(summary.rateWithExcusedPct, isNull);
  });

  test('calls confirmed endpoint with encrypted term id', () async {
    final adapter = _Adapter([
      _Response(200, {'data': _summaryDto()}),
    ]);
    await ApiAttendanceSummaryRepository(_dio(adapter)).getMySummary('term');
    expect(adapter.requests.single.path, '/api/attendance/mySummary');
    expect(adapter.requests.single.queryParameters['termIdEnc'], 'term');
  });

  for (final status in [401, 403, 500]) {
    test('surfaces HTTP $status without empty success', () async {
      final repository = ApiAttendanceSummaryRepository(
        _dio(
          _Adapter([
            _Response(status, {'status': status}),
          ]),
        ),
      );
      await expectLater(
        repository.getMySummary('term'),
        throwsA(
          isA<AttendanceSummaryFailure>().having(
            (failure) => failure.statusCode,
            'status',
            status,
          ),
        ),
      );
    });
  }

  test('rejects malformed success response', () async {
    final repository = ApiAttendanceSummaryRepository(
      _dio(
        _Adapter([
          const _Response(200, {'data': {}}),
        ]),
      ),
    );
    await expectLater(
      repository.getMySummary('term'),
      throwsA(
        isA<AttendanceSummaryFailure>().having(
          (failure) => failure.kind,
          'kind',
          AttendanceSummaryFailureKind.invalid,
        ),
      ),
    );
  });

  test('semester switch loads each term once and keeps cached term', () async {
    final repository = _SummaryRepository();
    final container = ProviderContainer(
      overrides: [
        attendanceSummaryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final first = container.listen(
      myAttendanceSummaryProvider('term-1'),
      (_, _) {},
    );
    final second = container.listen(
      myAttendanceSummaryProvider('term-2'),
      (_, _) {},
    );
    addTearDown(first.close);
    addTearDown(second.close);
    await container.read(myAttendanceSummaryProvider('term-1').future);
    await container.read(myAttendanceSummaryProvider('term-2').future);
    await container.read(myAttendanceSummaryProvider('term-1').future);
    expect(repository.terms, ['term-1', 'term-2']);
  });

  test('successful PIN invalidates attendance summary', () async {
    final summaryRepository = _SummaryRepository();
    final container = ProviderContainer(
      overrides: [
        attendanceSummaryRepositoryProvider.overrideWithValue(
          summaryRepository,
        ),
        attendanceCheckinRepositoryProvider.overrideWithValue(
          _CheckinRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      myAttendanceSummaryProvider('term'),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await container.read(myAttendanceSummaryProvider('term').future);
    await container
        .read(attendanceActionProvider.notifier)
        .submitPin('session', '0123');
    await container.read(myAttendanceSummaryProvider('term').future);
    expect(summaryRepository.calls, 2);
  });
}
