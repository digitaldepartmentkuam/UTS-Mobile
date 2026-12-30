import 'package:flutter_application_1/features/student/attestation/data/grades_dto.dart';
import 'package:flutter_application_1/features/student/attestation/domain/attestation_models.dart';
import 'package:flutter_application_1/features/student/grade_journal/domain/grade_journal_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'grades_fixture.dart';

void main() {
  group('parseAttestation', () {
    test('reads the documented example', () {
      final overview = parseAttestation(gradesData());
      expect(overview.terms, hasLength(2));
      expect(overview.term?.semesterNo, 2);
      expect(overview.term?.isCurrent, isTrue);
      expect(overview.groupName, 'ИС-23-1');
      expect(overview.ratingShare, 60);
      expect(overview.minimum, 50);
      final subject = overview.subjects.single;
      expect(subject.first, 78);
      expect(subject.second, 84);
      expect(subject.admitted, isTrue);
      expect(subject.examMode, ExamMode.test);
      expect(subject.finalMark, 85);
      expect(subject.isClosed, isTrue);
      expect(subject.missed, 3);
      expect(subject.madeUp, 2);
    });

    test('null stays null and is never turned into 0', () {
      final overview = parseAttestation({
        ...gradesData(
          subjects: [
            gradesSubject(
              first: null,
              second: null,
              rating: null,
              admitted: null,
              exam: null,
              finalMark: null,
              examMode: null,
              isClosed: false,
            ),
          ],
        ),
        'minimum': null,
        'groupName': null,
      });
      final subject = overview.subjects.single;
      expect(subject.first, isNull);
      expect(subject.second, isNull);
      expect(subject.rating, isNull);
      expect(subject.admitted, isNull);
      expect(subject.exam, isNull);
      expect(subject.finalMark, isNull);
      expect(subject.examMode, isNull);
      expect(overview.minimum, isNull);
      expect(overview.groupName, isNull);
    });

    test('numbers are read as num: 80 and 80.0 and 44.75', () {
      final subject = parseAttestation(
        gradesData(
          subjects: [gradesSubject(first: 80, second: 80.0, rating: 44.75)],
        ),
      ).subjects.single;
      expect(subject.first, 80);
      expect(subject.second, 80);
      expect(subject.rating, 44.75);
    });

    test('unknown exam mode and wrong types do not fail the screen', () {
      final subject = parseAttestation(
        gradesData(
          subjects: [gradesSubject(examMode: 9, first: '78', admitted: 'yes')],
        ),
      ).subjects.single;
      expect(subject.examMode, ExamMode.unknown);
      expect(subject.first, isNull);
      expect(subject.admitted, isNull);
    });

    test('a subject without an id is skipped, the others are kept', () {
      final overview = parseAttestation(
        gradesData(
          subjects: [
            {...gradesSubject(), 'subjectID_Enc': null},
            gradesSubject(id: 'second'),
          ],
        ),
      );
      expect(overview.subjects.map((s) => s.subjectIdEnc), ['second']);
    });

    test('no term means no subjects', () {
      final overview = parseAttestation(
        gradesData(subjects: const [], termIdEnc: null),
      );
      expect(overview.termIdEnc, isNull);
      expect(overview.term, isNull);
      expect(overview.subjects, isEmpty);
    });

    test('a missing list is a malformed answer', () {
      expect(
        () => parseAttestation({...gradesData(), 'subjects': null}),
        throwsFormatException,
      );
    });
  });

  group('parseJournal', () {
    test('reads classes, unknown kind and presence included', () {
      final journal = parseJournal(
        journalData(
          classes: [
            journalClass(kind: 4, date: null, control: null, value: 70.0),
            journalClass(kind: 42, presence: 'sleeping'),
            journalClass(kind: 'lecture', presence: 'excused'),
          ],
          attendanceUnavailable: true,
        ),
      );
      expect(journal.attendanceUnavailable, isTrue);
      expect(journal.makeupsUnavailable, isFalse);
      final [srs, unknown, wrongType] = journal.classes;
      expect(srs.kind, WorkKind.srs);
      expect(srs.date, isNull);
      expect(srs.control, isNull);
      expect(srs.value, 70);
      expect(unknown.kind, WorkKind.unknown);
      expect(unknown.presence, JournalPresence.unknown);
      expect(wrongType.kind, WorkKind.unknown);
      expect(wrongType.presence, JournalPresence.excused);
    });

    test('a made-up absence keeps makeup and counts', () {
      final missed = parseJournal(journalData()).classes[1];
      expect(missed.presence, JournalPresence.absent);
      expect(missed.makeup, 90);
      expect(missed.counts, 50);
      expect(missed.isMadeUp, isTrue);
    });
  });
}
