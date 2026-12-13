import 'package:flutter_application_1/features/student/remote_courses/data/remote_course_dto.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_fixtures.dart';

void main() {
  test('list preserves server order, groups weeks, and retains a closed assignment', () {
    expect(remoteCoursesFromJson(payload('F01')), isEmpty);
    final empty = remoteCoursesFromJson(payload('F02')).single;
    expect(empty.progress, isNull);
    expect(empty.weeks, isEmpty);
    final courses = remoteCoursesFromJson(payload('F03'));
    expect(courses, hasLength(2));
    expect(courses.first.weeks.values.any((week) => week.length > 1), isTrue);
    final works = remoteCoursesFromJson(payload('F04')).single.works;
    expect(works.any((work) => work.id == null && !work.canOpen), isTrue);
    expect(works.any((work) => work.overdue && work.canOpen), isTrue);
  });

  test(
    'details decode actions, attempt order, and zero distinctly from null',
    () {
      final assigned = remoteWorkFromJson(payload('F05'));
      expect(assigned.answerKind, AnswerKind.text);
      expect(assigned.canSubmit, isTrue);
      expect(remoteWorkFromJson(payload('F06')).answerKind, AnswerKind.file);
      expect(
        remoteWorkFromJson(payload('F07')).answerKind,
        AnswerKind.textOrFile,
      );
      final pending = remoteWorkFromJson(payload('F08'));
      expect(pending.canSubmit, isFalse);
      expect(pending.submissions.single.late, isTrue);
      expect(remoteWorkFromJson(payload('F09')).canSubmit, isTrue);
      expect(remoteWorkFromJson(payload('F10')).canAccept, isTrue);
      expect(remoteWorkFromJson(payload('F11')).canAccept, isFalse);
      final zero = remoteWorkFromJson(payload('F12'));
      expect(zero.latestPoints, 0);
      expect(zero.canSubmit, isTrue);
      final history = remoteWorkFromJson(payload('F13'));
      expect(history.submissions.map((item) => item.attempt), [2, 1]);
      expect(history.submissions.first.points, isNull);
      expect(history.submissions.first.submittedAt, '2026-12-13 12:00');
    },
  );

  test(
    'null opaque identifiers and unknown enums disable unconfirmed actions',
    () {
      final courses = (payload('F03') as List).cast<Map<String, dynamic>>();
      final course = remoteCoursesFromJson([
        {
          ...courses.first,
          'courseID_Enc': null,
          'subjectID_Enc': null,
          'mode': 91,
        },
      ]).single;
      expect(course.id, isNull);
      expect(course.subjectId, isNull);
      expect(course.mode, RemoteMode.unknown);
      final raw = payload('F05') as Map;
      final file = (raw['taskFiles'] as List).single as Map;
      final work = remoteWorkFromJson({
        ...raw,
        'assignmentID_Enc': null,
        'assignmentStatus': 91,
        'expectedAnswerKind': 90,
        'taskBodyFormat': 89,
        'taskFiles': [
          {...file, 'fileID_Enc': null},
        ],
      });
      expect(work.id, isNull);
      expect(work.files.single.id, isNull);
      expect(work.status, AssignmentStatus.unknown);
      expect(work.answerKind, AnswerKind.unknown);
      expect(work.bodyFormat, WorkTextFormat.unknown);
      expect(work.canAccept || work.canSubmit, isFalse);
      expect(
        remoteSubmissionFromJson({
          ...(payload('F15') as Map),
          'submissionID_Enc': null,
        }).id,
        isNull,
      );
    },
  );

  test('upload rules use server extensions and count with a separate multipart cap', () {
    final rules = remoteUploadRulesFromJson(payload('F14'));
    expect(rules.maxFiles, 20);
    expect(rules.allows('Worksheet.PDF', 42), isTrue);
    expect(rules.allows('Worksheet.exe', 42), isFalse);
    expect(rules.allows('Worksheet.PDF', 0), isFalse);
    expect(rules.allows('Worksheet.PDF', 500 * 1024 * 1024 + 1), isFalse);
    expect(RemoteUploadRules.multipartLimitBytes, 576716800);
    expect(remoteSubjectsFromJson(payload('F18'))['enc-subject-12'], 'Физика');
  });
}
