import 'dart:async';

import 'package:flutter_application_1/features/student/remote_courses/data/remote_course_dto.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_courses_repository.dart';

import 'contract_fixtures.dart';

class FakeRemoteCoursesRepository implements RemoteCoursesRepository {
  String coursesFixture = 'F04';
  String workFixture = 'F05';
  FutureOr<List<RemoteCourse>> Function()? onCourses;
  FutureOr<RemoteWork> Function()? onWork;
  FutureOr<RemoteSubmission> Function()? onSubmit;
  FutureOr<void> Function()? onAccept;
  Future<String> Function(RemoteFile, bool)? onDownload;
  Object? subjectError;
  int courseReads = 0, workReads = 0, submits = 0, accepts = 0;
  RemoteCancellation? lastMutation;

  @override
  bool isCurrent = true;

  @override
  Future<List<RemoteCourse>> courses(RemoteCancellation cancel) async {
    courseReads++;
    return onCourses == null
        ? remoteCoursesFromJson(payload(coursesFixture))
        : await onCourses!();
  }

  @override
  Future<RemoteWork> work(String id, RemoteCancellation cancel) async {
    workReads++;
    return onWork == null
        ? remoteWorkFromJson(payload(workFixture))
        : await onWork!();
  }

  @override
  Future<Map<String, String>> subjects(
    List<String> ids,
    RemoteCancellation cancel,
  ) async {
    if (subjectError != null) throw subjectError!;
    return remoteSubjectsFromJson(payload('F18'));
  }

  @override
  Future<RemoteUploadRules> uploadRules(RemoteCancellation cancel) async =>
      remoteUploadRulesFromJson(payload('F14'));

  @override
  Future<String> keepPickerCopy(String path) async => path;

  @override
  Future<RemoteSubmission> submit(
    String id, {
    required String? text,
    required WorkTextFormat? format,
    required List<RemoteUpload> files,
    required RemoteCancellation cancel,
    required RemoteTransferProgress onProgress,
  }) async {
    submits++;
    lastMutation = cancel;
    if (onSubmit != null) return await onSubmit!();
    workFixture = 'F08';
    return remoteSubmissionFromJson(payload('F15'));
  }

  @override
  Future<void> accept(String id, RemoteCancellation cancel) async {
    accepts++;
    lastMutation = cancel;
    if (onAccept != null) return await onAccept!();
    workFixture = 'F11';
  }

  @override
  Future<String> download(
    RemoteFile file, {
    required bool submission,
    required RemoteCancellation cancel,
    required RemoteTransferProgress onProgress,
  }) => onDownload!(file, submission);
}
