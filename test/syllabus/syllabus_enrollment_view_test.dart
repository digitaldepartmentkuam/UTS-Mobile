import 'package:flutter_application_1/features/student/syllabus/data/syllabus_dto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_enrollment_view.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';

import 'syllabus_fixture.dart';

SyllabusDetails _details() => syntheticDetails();

void main() {
  group('SyllabusEnrollmentView.forSelection', () {
    test('lists every enrollment type found in plan and allocations', () {
      final view = SyllabusEnrollmentView.forSelection(_details(), null);

      expect(view.types.map((t) => t.idEnc), [syntheticTypeA, syntheticTypeB]);
      expect(view.types.map((t) => t.name), ['Очная', 'Заочная']);
    });

    test('no requested id: nothing is selected and no data is shown', () {
      final view = SyllabusEnrollmentView.forSelection(_details(), null);

      expect(view.hasSelection, isFalse);
      expect(view.selectedId, isNull);
      expect(view.planEntries, isEmpty);
      expect(view.topics, isEmpty);
    });

    test('blank requested id is treated as unknown, not as a type', () {
      final view = SyllabusEnrollmentView.forSelection(_details(), '   ');

      expect(view.selectedId, isNull);
      expect(view.planEntries, isEmpty);
      expect(view.topics, isEmpty);
    });

    test(
      'unknown or unavailable requested id gives no data and no auto-selection',
      () {
        final view = SyllabusEnrollmentView.forSelection(
          _details(),
          'type-missing',
        );

        expect(view.selectedId, isNull);
        expect(view.requestedId, 'type-missing');
        expect(view.planEntries, isEmpty);
        expect(view.topics, isEmpty);
        expect(
          view.types,
          hasLength(2),
          reason: 'choices stay available for the user',
        );
      },
    );

    test('plan entries are filtered to the selected type only', () {
      final view = SyllabusEnrollmentView.forSelection(
        _details(),
        syntheticTypeA,
      );

      expect(view.selectedId, syntheticTypeA);
      expect(view.planEntries, hasLength(1));
      expect(view.planEntries.single.enrollmentTypeIdEnc, syntheticTypeA);
      expect(view.planEntries.single.courseYear, '1');
    });

    test('plan entries are sorted by course and semester', () {
      final details = SyllabusDetailsDto.fromJson({
        'planEntries': [
          {'enrollmentTypeID_Enc': 'x', 'courseYear': '2', 'semester': '1'},
          {'enrollmentTypeID_Enc': 'x', 'courseYear': '1', 'semester': '2'},
          {'enrollmentTypeID_Enc': 'x', 'courseYear': '1', 'semester': '1'},
        ],
      });

      final view = SyllabusEnrollmentView.forSelection(details, 'x');
      expect(view.planEntries.map((e) => '${e.courseYear}/${e.semester}'), [
        '1/1',
        '1/2',
        '2/1',
      ]);
    });

    test(
      'a plan entry without enrollment type id is never shown for a selection',
      () {
        final details = SyllabusDetailsDto.fromJson({
          'planEntries': [
            {'courseYear': '1', 'semester': '1', 'maxHours': 90},
          ],
        });

        final view = SyllabusEnrollmentView.forSelection(
          details,
          syntheticTypeA,
        );
        expect(view.planEntries, isEmpty);
        expect(view.types, isEmpty);
      },
    );

    test('topic with allocations only for another type is excluded', () {
      final view = SyllabusEnrollmentView.forSelection(
        _details(),
        syntheticTypeA,
      );

      final titles = view.topics.map((t) => t.topic.title);
      expect(titles, isNot(contains('Тема только для заочной')));
    });

    test('topic without allocations is kept for every type', () {
      final forA = SyllabusEnrollmentView.forSelection(
        _details(),
        syntheticTypeA,
      );
      final forB = SyllabusEnrollmentView.forSelection(
        _details(),
        syntheticTypeB,
      );

      expect(
        forA.topics.map((t) => t.topic.title),
        contains('Тема без нагрузки'),
      );
      expect(
        forB.topics.map((t) => t.topic.title),
        contains('Тема без нагрузки'),
      );
      final kept = forA.topics.firstWhere(
        (t) => t.topic.title == 'Тема без нагрузки',
      );
      expect(kept.allocations, isEmpty);
    });

    test('allocations are filtered per type and hours are never mixed', () {
      final forA = SyllabusEnrollmentView.forSelection(
        _details(),
        syntheticTypeA,
      );
      final forB = SyllabusEnrollmentView.forSelection(
        _details(),
        syntheticTypeB,
      );

      final topicA = forA.topics.firstWhere((t) => t.topic.title == 'Тема 1');
      expect(topicA.allocations, hasLength(1));
      expect(topicA.allocations.single.enrollmentTypeIdEnc, syntheticTypeA);
      expect(
        topicA.allocations.single.hours,
        2.0,
        reason: 'only type A hours, not 2+1',
      );
      expect(topicA.allocations.single.maxPoints, 10.0);

      final topicB = forB.topics.firstWhere((t) => t.topic.title == 'Тема 1');
      expect(topicB.allocations.single.enrollmentTypeIdEnc, syntheticTypeB);
      expect(topicB.allocations.single.hours, 1.0);
      expect(topicB.allocations.single.maxPoints, 5.0);
    });

    test('topics are sorted by displayOrder', () {
      final view = SyllabusEnrollmentView.forSelection(
        _details(),
        syntheticTypeB,
      );

      expect(view.topics.map((t) => t.topic.title), [
        'Тема 1',
        'Тема только для заочной',
        'Тема без нагрузки',
      ]);
    });

    test('an allocation with a matching type but no hours is kept as is', () {
      final details = SyllabusDetailsDto.fromJson({
        'topics': [
          {
            'title': 'Тема',
            'allocations': [
              {'enrollmentTypeID_Enc': 'x'},
            ],
          },
        ],
      });

      final view = SyllabusEnrollmentView.forSelection(details, 'x');
      expect(view.topics.single.allocations.single.hours, isNull);
    });

    test('selection id is trimmed before matching', () {
      final view = SyllabusEnrollmentView.forSelection(
        _details(),
        ' $syntheticTypeA ',
      );

      expect(view.selectedId, syntheticTypeA);
      expect(view.planEntries, hasLength(1));
    });

    test('empty syllabus gives no types and no data for any selection', () {
      final view = SyllabusEnrollmentView.forSelection(
        SyllabusDetailsDto.fromJson(const {}),
        'anything',
      );

      expect(view.types, isEmpty);
      expect(view.selectedId, isNull);
      expect(view.planEntries, isEmpty);
      expect(view.topics, isEmpty);
    });
  });

  group('SyllabusEnrollmentView.resolved', () {
    test('filters by requestedId when it matches', () {
      final view = SyllabusEnrollmentView.resolved(_details(), syntheticTypeA);

      expect(view.selectedId, syntheticTypeA);
      expect(view.planEntries, hasLength(1));
      expect(view.planEntries.single.enrollmentTypeIdEnc, syntheticTypeA);
    });

    test('shows entries without hiding when requestedId is absent', () {
      final view = SyllabusEnrollmentView.resolved(_details(), null);

      expect(view.planEntries, hasLength(2));
      expect(view.topics, hasLength(3));
    });
  });
}
