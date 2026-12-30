import 'package:flutter_application_1/features/student/attestation/data/grades_dto.dart';
import 'package:flutter_application_1/features/student/grade_journal/domain/grade_journal_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'grades_fixture.dart';

List<JournalClass> _classes(List<Map<String, Object?>> classes) =>
    parseJournal(journalData(classes: classes)).classes;

void main() {
  test('classes are split into РК1, РК2 and outside by control', () {
    final sections = journalSections(
      _classes([
        journalClass(title: 'a', control: 1, value: 80),
        journalClass(title: 'b', control: 2, value: 70),
        journalClass(title: 'c', control: null, value: 60),
        journalClass(title: 'd', control: 3, value: 50),
        journalClass(title: 'e', control: 1, value: 90),
      ]),
    );
    // The newer period comes first, as the classes inside it do.
    expect(sections.map((s) => s.control), [2, 1, null]);
    expect(sections[0].marked.map((c) => c.title), ['b']);
    expect(sections[1].marked.map((c) => c.title), ['e', 'a']);
    // An unknown control is shown outside, not dropped.
    expect(sections[2].marked.map((c) => c.title), ['d', 'c']);
  });

  test('upcoming classes are not shown, whatever their date', () {
    final sections = journalSections(
      _classes([
        journalClass(title: 'past', date: '2030-01-01', value: 80),
        journalClass(title: 'future', date: '2000-01-01', upcoming: true),
      ]),
    );
    final shown = [
      for (final s in sections) ...[...s.marked, ...s.quiet],
    ];
    expect(shown.map((c) => c.title), ['past']);
  });

  test('a section of only upcoming classes is not returned', () {
    final sections = journalSections(
      _classes([journalClass(control: 2, upcoming: true)]),
    );
    expect(sections, isEmpty);
  });

  test('classes without a mark and a presence are folded', () {
    final [section] = journalSections(
      _classes([
        journalClass(title: 'graded', value: 85),
        journalClass(title: 'quiet 1'),
        journalClass(title: 'absent', presence: 'absent', counts: 0),
        journalClass(title: 'quiet 2'),
      ]),
    );
    expect(section.marked.map((c) => c.title), ['absent', 'graded']);
    expect(section.quiet.map((c) => c.title), ['quiet 2', 'quiet 1']);
  });

  test('filter by kind of class', () {
    final classes = _classes([
      journalClass(title: 'lecture', kind: 0, value: 80),
      journalClass(title: 'lab', kind: 2, value: 70),
      journalClass(title: 'new kind', kind: 9, value: 60),
    ]);
    final sections = journalSections(classes, kind: WorkKind.lab);
    expect(sections.single.marked.map((c) => c.title), ['lab']);
    expect(
      parseJournal(
        journalData(
          classes: [
            journalClass(kind: 2),
            journalClass(kind: 0),
            journalClass(kind: 9),
            journalClass(kind: 4, upcoming: true),
          ],
        ),
      ).kinds,
      [WorkKind.lecture, WorkKind.lab, WorkKind.unknown],
    );
  });
}
