import 'dart:async';

import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_repository_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StatusRepository implements AttendanceCheckinRepository {
  final reads = <({String lesson, Completer<MyAttendanceStatus> reply})>[];
  int submitCalls = 0;

  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) {
    final reply = Completer<MyAttendanceStatus>();
    reads.add((lesson: sessionIdEnc, reply: reply));
    return reply.future;
  }

  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) {
    submitCalls++;
    throw TimeoutException('response lost');
  }

  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) => throw UnimplementedError();
}

MyAttendanceStatus _mark(int? status) => MyAttendanceStatusDto.fromJson({
  'marked': status != null,
  'status': status,
  'codeState': 'open',
});

void main() {
  late _StatusRepository repository;
  late ProviderContainer container;
  late ConfirmedAttendanceController cache;

  setUp(() {
    repository = _StatusRepository();
    container = ProviderContainer(
      overrides: [
        attendanceCheckinRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    cache = container.read(confirmedAttendanceProvider.notifier);
  });

  // Regression: a GET started before pulling to refresh could publish an old
  // status as fresh, while other lessons were marked stale unnecessarily.
  test(
    'refresh supersedes the earlier GET and touches only the target lesson',
    () async {
      cache.accept('other', 2);
      cache.accept('target', 0);
      final oldRead = cache.load('target');

      final refresh = cache.refreshRecent();
      final simultaneousRefresh = cache.refreshRecent();
      expect(repository.reads.map((read) => read.lesson), ['target', 'target']);
      expect(container.read(confirmedAttendanceProvider)['other'], (
        status: AttendanceCheckinStatus.late,
        stale: false,
      ));

      repository.reads.last.reply.complete(_mark(1));
      await Future.wait([refresh, simultaneousRefresh]);
      repository.reads.first.reply.complete(_mark(0));
      await oldRead;

      expect(container.read(confirmedAttendanceProvider)['target'], (
        status: AttendanceCheckinStatus.absent,
        stale: false,
      ));
    },
  );

  // Regression: one ambiguous POST made the lesson permanently ineligible
  // for another explicit attempt even after fresh server checks found no row.
  test('one unmarked response stays uncertain and a fresh check enables explicit retry', () async {
    final actions = container.read(attendanceActionProvider.notifier);
    final first = actions.submitPin('target', '0123');
    repository.reads.single.reply.complete(_mark(null));
    await first;
    final action = attendanceActionProvider.select((map) => map['target']);
    expect(
      container.read(action)?.value?.verification,
      AttendanceVerification.unconfirmed,
    );

    await actions.submitPin('target', '0123');
    expect(repository.submitCalls, 1);
    final check = actions.checkStatus('target');
    repository.reads.last.reply.complete(_mark(null));
    await check;
    expect(container.read(action)?.value?.verification?.name, 'retryAvailable');
    expect(repository.submitCalls, 1);
  });
}
