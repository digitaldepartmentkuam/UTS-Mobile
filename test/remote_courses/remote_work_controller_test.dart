import 'dart:async';

import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/student/remote_courses/application/remote_courses_providers.dart';
import 'package:flutter_application_1/features/student/remote_courses/application/remote_work_controller.dart';
import 'package:flutter_application_1/features/student/remote_courses/data/remote_course_dto.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course_failure.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_courses_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_fixtures.dart';
import 'remote_courses_fake.dart';

void main() {
  const id = 'enc-assignment-1';
  final provider = remoteWorkControllerProvider(id);
  late FakeRemoteCoursesRepository repo;
  late ProviderContainer container;
  late RemoteWorkController controller;
  late RemoteWork work;

  setUp(() {
    repo = FakeRemoteCoursesRepository();
    container = ProviderContainer.test(
      overrides: [remoteCoursesRepositoryProvider.overrideWithValue(repo)],
    );
    controller = container.read(provider.notifier);
    work = remoteWorkFromJson(payload('F05'));
  });

  test('double tap sends one POST; only a receipt clears the draft', () async {
    final receipt = Completer<RemoteSubmission>();
    repo.onSubmit = () => receipt.future;
    controller.editText('Ответ');
    final first = controller.submit(work, null);
    await controller.submit(work, null);
    expect(repo.submits, 1);
    expect(container.read(provider).text, 'Ответ');
    receipt.complete(remoteSubmissionFromJson(payload('F15')));
    await first;
    expect(container.read(provider).phase, RemoteActionPhase.submitted);
    expect(container.read(provider).text, isEmpty);
    expect(controller.canSubmit(work), isFalse);
  });

  test('uncertain response and three unchanged reads require explicit manual retry', () async {
    repo.onSubmit = () =>
        throw const RemoteFailure(RemoteFailureKind.network, uncertain: true);
    controller.editText('Черновик');
    await controller.submit(work, null);
    expect(repo.submits, 1);
    expect(repo.workReads, 3);
    expect(container.read(provider).text, 'Черновик');
    expect(container.read(provider).phase, RemoteActionPhase.uncertain);
    expect(container.read(provider).mayRetry, isTrue);
    await controller.submit(work, null);
    expect(repo.submits, 1);
  });

  test(
    'matches a fully visible new attempt while retaining the unconfirmed draft',
    () async {
      repo.onSubmit = () =>
          throw const RemoteFailure(RemoteFailureKind.unknown, uncertain: true);
      repo.onWork = () => remoteWorkFromJson({
        ...(payload('F05') as Map),
        'assignmentStatus': 1,
        'submissions': [payload('F15')],
      });
      controller.editText('Ответ');
      await controller.submit(work, null);
      expect(repo.submits, 1);
      expect(container.read(provider).phase, RemoteActionPhase.observed);
      expect(container.read(provider).text, 'Ответ');
    },
  );

  test('cancel preserves the draft and reconciles only with GET', () async {
    repo.onSubmit = () async {
      await repo.lastMutation!.whenCancel;
      throw const RemoteFailure(RemoteFailureKind.cancelled, uncertain: true);
    };
    controller.editText('Сохранённый текст');
    final action = controller.submit(work, null);
    controller.cancelTransfer();
    await action;
    expect(repo.lastMutation!.isCancelled, isTrue);
    expect(repo.submits, 1);
    expect(repo.workReads, 3);
    expect(container.read(provider).text, 'Сохранённый текст');
  });

  test('a new unreviewed attempt at the old returned status cannot unlock resubmit', () async {
    final before = (payload('F12') as Map).cast<String, Object?>();
    final newAttempt = {
      ...(payload('F15') as Map),
      'submissionID_Enc': 'new-attempt',
      'attemptNo': 2,
    };
    final intermediate = remoteWorkFromJson({
      ...before,
      'submissions': [newAttempt, ...(before['submissions'] as List)],
    });
    expect(controller.canSubmit(intermediate), isFalse);
    work = remoteWorkFromJson(before);
    repo.onSubmit = () =>
        throw const RemoteFailure(RemoteFailureKind.network, uncertain: true);
    repo.onWork = () => intermediate;
    controller.editText('Ответ');
    await controller.submit(work, null);
    expect(repo.workReads, 3);
    expect(container.read(provider).phase, RemoteActionPhase.uncertain);
    expect(container.read(provider).mayRetry, isFalse);
    expect(controller.canSubmit(intermediate), isFalse);
    await controller.submit(intermediate, null, confirmedRetry: true);
    expect(repo.submits, 1);
    expect(container.read(provider).text, 'Ответ');
  });

  test(
    'a submitted snapshot missing the draft files remains unconfirmed',
    () async {
      final before = (payload('F05') as Map).cast<String, Object?>();
      work = remoteWorkFromJson({...before, 'expectedAnswerKind': 2});
      final partial = remoteWorkFromJson({
        ...before,
        'expectedAnswerKind': 2,
        'assignmentStatus': 1,
        'submissions': [payload('F15')],
      });
      final mixedReview = remoteWorkFromJson({
        ...before,
        'expectedAnswerKind': 2,
        'assignmentStatus': 2,
        'submissions': [
          {
            ...(payload('F15') as Map),
            'review': {'decision': 1, 'points': null},
          },
        ],
      });
      repo.onSubmit = () =>
          throw const RemoteFailure(RemoteFailureKind.network, uncertain: true);
      repo.onWork = () => repo.workReads == 1 ? partial : mixedReview;
      controller.editText('Ответ');
      controller.replaceFiles([
        RemoteUpload(
          name: 'answer.pdf',
          bytes: 1,
          length: () async => 1,
          openRead: () => Stream.value([1]),
        ),
      ]);
      await controller.submit(work, const RemoteUploadRules({'pdf'}, 1, 1));
      expect(repo.workReads, 3);
      expect(container.read(provider).phase, RemoteActionPhase.uncertain);
      expect(container.read(provider).mayRetry, isFalse);
      expect(controller.canSubmit(mixedReview), isFalse);
      expect(container.read(provider).files.single.name, 'answer.pdf');
    },
  );

  for (final status in [
    AssignmentStatus.passedAwaitingStudent,
    AssignmentStatus.returnedForRevision,
  ]) {
    test(
      'a reviewed attempt from another client allows the next action in $status',
      () async {
        final other = {
          ...(payload('F15') as Map),
          'answerText': 'Ответ с другого клиента',
          'review': {
            'decision': status == AssignmentStatus.returnedForRevision ? 1 : 0,
            'points': status == AssignmentStatus.returnedForRevision
                ? null
                : 82,
          },
        };
        final current = remoteWorkFromJson({
          ...(payload('F05') as Map),
          'assignmentStatus': status.wire,
          'submissions': [other],
        });
        repo.onSubmit = () => throw const RemoteFailure(
          RemoteFailureKind.network,
          uncertain: true,
        );
        repo.onWork = () => current;
        controller.editText('Мой черновик');
        await controller.submit(work, null);
        expect(container.read(provider).phase, RemoteActionPhase.advanced);
        expect(container.read(provider).text, 'Мой черновик');
        expect(controller.canSubmit(work), isFalse);
        if (status == AssignmentStatus.passedAwaitingStudent) {
          expect(controller.canAccept(current), isTrue);
          await controller.accept(current);
          expect(repo.accepts, 1);
          expect(container.read(provider).text, 'Мой черновик');
        } else {
          expect(controller.canSubmit(current), isTrue);
          expect(controller.requiresRetryConfirmation(current), isFalse);
          repo.onSubmit = () =>
              remoteSubmissionFromJson({...other, 'attemptNo': 2});
          await controller.submit(current, null);
          expect(repo.submits, 2);
        }
      },
    );
  }

  test('local validation and preflight failure retain the unresolved retry warning', () async {
    repo.onSubmit = () =>
        throw const RemoteFailure(RemoteFailureKind.network, uncertain: true);
    controller.editText('Черновик');
    await controller.submit(work, null);
    controller.editText('');
    await controller.submit(work, null, confirmedRetry: true);
    expect(container.read(provider).phase, RemoteActionPhase.uncertain);
    expect(container.read(provider).failure, RemoteFailureKind.invalid);
    controller.editText('Исправлено');
    await controller.submit(work, null);
    expect(repo.submits, 1);
    repo.onSubmit = () => throw const RemoteFailure(RemoteFailureKind.invalid);
    await controller.submit(work, null, confirmedRetry: true);
    expect(controller.requiresRetryConfirmation(work), isTrue);
    expect(container.read(provider).text, 'Исправлено');
    await controller.submit(work, null);
    expect(repo.submits, 2);
  });

  test(
    'accept reconciles an uncertain reply against accepted status',
    () async {
      repo.onAccept = () =>
          throw const RemoteFailure(RemoteFailureKind.unknown, uncertain: true);
      repo.workFixture = 'F11';
      await controller.accept(remoteWorkFromJson(payload('F10')));
      expect(repo.accepts, 1);
      expect(repo.workReads, 1);
      expect(container.read(provider).phase, RemoteActionPhase.accepted);
    },
  );

  test('session cache invalidation cancels a pending mutation and forgets its draft', () async {
    final receipt = Completer<RemoteSubmission>();
    repo.onSubmit = () => receipt.future;
    controller.editText('Private answer');
    final pending = controller.submit(work, null);
    repo.isCurrent = false;
    final cleanup = Provider(
      (ref) =>
          () => invalidateUserSessionCache(ref),
    );
    container.read(cleanup)();
    receipt.complete(remoteSubmissionFromJson(payload('F15')));
    await pending;
    expect(repo.lastMutation!.isCancelled, isTrue);
    expect(container.read(provider).phase, RemoteActionPhase.idle);
    expect(container.read(provider).text, isEmpty);
  });
}
