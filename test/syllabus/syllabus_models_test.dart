import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_formatters.dart';
import 'package:flutter_application_1/features/student/syllabus/data/syllabus_json.dart';
import 'package:flutter_application_1/features/student/syllabus/data/syllabus_dto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';

import 'syllabus_fixture.dart';

void main() {
  group('jsonText', () {
    test('trims text and rejects empty, null-string and non-scalar values', () {
      expect(jsonText('  Текст  '), 'Текст');
      expect(jsonText('   '), isNull);
      expect(jsonText('null'), isNull);
      expect(jsonText(null), isNull);
      expect(jsonText(<String, Object?>{'a': 1}), isNull);
      expect(jsonText(<Object?>[1]), isNull);
    });

    test('converts numbers and booleans to text', () {
      expect(jsonText(42), '42');
      expect(jsonText(2.5), '2.5');
      expect(jsonText(true), 'true');
    });
  });

  group('jsonNumber and jsonInt', () {
    test('accept numbers and numeric strings with comma separator', () {
      expect(jsonNumber(3), 3.0);
      expect(jsonNumber('2,5'), 2.5);
      expect(jsonNumber(' 7 '), 7.0);
      expect(jsonInt('3'), 3);
    });

    test('reject garbage, non-finite values and fractional ints', () {
      expect(jsonNumber('abc'), isNull);
      expect(jsonNumber(''), isNull);
      expect(jsonNumber(double.infinity), isNull);
      expect(jsonNumber(double.nan), isNull);
      expect(jsonNumber(true), isNull);
      expect(jsonNumber(null), isNull);
      expect(jsonInt(2.5), isNull);
      expect(jsonInt('2.5'), isNull);
      expect(jsonInt('x'), isNull);
    });
  });

  group('jsonMap and jsonMapList', () {
    test('keep only maps from lists and never throw on wrong types', () {
      expect(jsonMap('не объект'), isNull);
      expect(jsonMap(null), isNull);
      expect(jsonMapList('oops'), isEmpty);
      expect(jsonMapList(null), isEmpty);
      expect(
        jsonMapList([
          {'a': 1},
          null,
          5,
          'x',
          {'b': 2},
        ]),
        [
          {'a': 1},
          {'b': 2},
        ],
      );
    });
  });

  group('formatting helpers', () {
    test('formatSyllabusNumber drops a trailing .0', () {
      expect(formatSyllabusNumber(4), '4');
      expect(formatSyllabusNumber(4.0), '4');
      expect(formatSyllabusNumber(2.5), '2.5');
    });

    test('formatSyllabusDate converts ISO dates and keeps unknown text', () {
      expect(formatSyllabusDate('2026-12-15T00:00:00'), '15.12.2026');
      expect(formatSyllabusDate('not a date'), 'not a date');
      expect(formatSyllabusDate('   '), isNull);
      expect(formatSyllabusDate(null), isNull);
    });
  });

  group('safeWebUri', () {
    test('allows only absolute http and https URLs', () {
      expect(safeWebUri('https://uts.kuam.kz/material/1')?.host, 'uts.kuam.kz');
      expect(safeWebUri('http://example.org')?.scheme, 'http');
      expect(safeWebUri('javascript:alert(1)'), isNull);
      expect(safeWebUri('intent://evil#Intent;end'), isNull);
      expect(safeWebUri('/relative/path'), isNull);
      expect(safeWebUri('https://'), isNull);
      expect(safeWebUri('  '), isNull);
      expect(safeWebUri(null), isNull);
    });
  });

  group('SyllabusLinkDto.parseAll', () {
    test('accepts strings and maps, drops empty and unsupported items', () {
      final links = SyllabusLinkDto.parseAll([
        'https://example.org/a',
        'Конспект лекций',
        {'title': 'Учебник', 'url': 'javascript:alert(1)'},
        {'name': 'Без ссылки'},
        {'title': '  '},
        null,
        5,
      ]);

      expect(links, hasLength(4));
      expect(links[0].url, 'https://example.org/a');
      expect(links[0].label, 'https://example.org/a');
      expect(links[1].title, 'Конспект лекций');
      expect(links[1].url, isNull, reason: 'plain text is not a URL');
      expect(links[2].label, 'Учебник');
      expect(
        safeWebUri(links[2].url),
        isNull,
        reason: 'UI must not open javascript:',
      );
      expect(links[3].label, 'Без ссылки');
    });

    test('a non-list value is treated as one item', () {
      expect(
        SyllabusLinkDto.parseAll('https://example.org').single.url,
        'https://example.org',
      );
      expect(SyllabusLinkDto.parseAll(null), isEmpty);
    });
  });

  group('SyllabusDetailsDto.fromJson', () {
    test('an empty object produces nulls and empty lists without throwing', () {
      final details = SyllabusDetailsDto.fromJson(const {});

      expect(details.credits, isNull);
      expect(details.version, isNull);
      expect(details.topics, isEmpty);
      expect(details.planEntries, isEmpty);
      expect(details.instructors, isEmpty);
      expect(details.literature, isEmpty);
    });

    test('wrong collection types become empty and bad items are skipped', () {
      final details = SyllabusDetailsDto.fromJson({
        'topics': 'не список',
        'instructors': [
          1,
          null,
          {'fullName': 'Иванов И.И.', 'role': 0},
        ],
        'planEntries': {'not': 'a list'},
      });

      expect(details.topics, isEmpty);
      expect(details.planEntries, isEmpty);
      expect(details.instructors.single.fullName, 'Иванов И.И.');
    });

    test('fields are normalised and unknown future fields are ignored', () {
      final data = syntheticSyllabusData();
      expect(data, contains('futureField'));
      final details = SyllabusDetailsDto.fromJson(data);
      final withoutFutureFields = Map<String, dynamic>.from(data)
        ..remove('futureField');
      final known = SyllabusDetailsDto.fromJson(withoutFutureFields);

      expect(details.version, known.version);
      expect(details.credits, known.credits);
      expect(
        details.topics.map((topic) => topic.title),
        known.topics.map((topic) => topic.title),
      );
      expect(details.planEntries.length, known.planEntries.length);
      expect(details.credits, '5', reason: 'number credits become text');
      expect(details.languageTrack, 1);
      expect(details.competencies, isNull, reason: 'empty string is absent');
      expect(details.postRequisites, isNull);
      expect(details.version, '3');
    });
  });

  group('topic, allocation and plan fields', () {
    test(
      'topic exposes method, deadline, resource, links and deliverable form',
      () {
        final topic = syntheticDetails().topics.first;

        expect(topic.methodName, 'Лекция-дискуссия');
        expect(topic.methodIdEnc, 'method-1');
        expect(topic.deadline, '2026-12-15T00:00:00');
        expect(topic.resourceUrl, 'https://uts.kuam.kz/material/1');
        expect(topic.literatureLinks.map((link) => link.label), [
          'Учебник',
          'Конспект лекций',
        ]);
        expect(topic.deliverableForm, 'Конспект');
        expect(topic.allocations, hasLength(2));
      },
    );

    test('allocation numbers accept numeric strings', () {
      final allocation = syntheticDetails().topics.first.allocations[1];

      expect(allocation.enrollmentTypeIdEnc, syntheticTypeB);
      expect(allocation.hours, 1.0);
      expect(allocation.maxPoints, 5.0);
    });

    test('plan entry reads course, semester, hours and controls', () {
      final entry = syntheticDetails().planEntries.first;

      expect(entry.courseYear, '1');
      expect(entry.semester, '1');
      expect(entry.lectureHours, 30);
      expect(entry.labHours, isNull);
      expect(entry.sroHours, 35, reason: 'string hours parsed');
      expect(entry.maxHours, 90);
      expect(entry.maxTotalPoints, 100);
      expect(entry.credits, 3.0, reason: 'comma-decimal string parsed');
      expect(entry.controlFormLabel, 'Экзамен');
    });

    test('control form label falls back to controlForm', () {
      final entry = SyllabusPlanEntryDto.fromJson(const {
        'controlForm': 'exam',
      });

      expect(entry.controlFormLabel, 'exam');
    });

    test(
      'assessment type falls back to assessmentType and weight parses strings',
      () {
        final assessments = syntheticDetails().assessments;

        expect(assessments[0].typeName, 'Рубежный контроль');
        expect(assessments[1].typeName, 'Итоговый');
        expect(assessments[1].weight, 70.0);
      },
    );
  });

  group('SyllabusListItemDto.parseAll', () {
    test('skips items without subject id and versions without syllabus id', () {
      final items = SyllabusListItemDto.parseAll([
        {
          'subjectID_Enc': 'subject-1',
          'lineSemester': '1',
          'credits': 5,
          'authors': [
            {'fullName': 'Иванов И.И.'},
            {'fullName': null},
          ],
          'syllabi': [
            {
              'syllabusID_Enc': 'syl-a',
              'enrollmentTypeID_Enc': 'type-a',
              'enrollmentTypeName': 'Очная',
            },
            {'enrollmentTypeID_Enc': 'type-b'},
          ],
        },
        {'lineSemester': '2'},
        'bad',
      ]);

      expect(items, hasLength(1));
      final item = items.single;
      expect(item.subjectIdEnc, 'subject-1');
      expect(item.lineSemester, '1');
      expect(item.credits, '5');
      expect(item.authorNames, ['Иванов И.И.']);
      expect(item.syllabi.single.syllabusIdEnc, 'syl-a');
      expect(item.syllabi.single.enrollmentTypeIdEnc, 'type-a');
    });

    test('reads the plan semester when lineSemester is absent', () {
      final items = SyllabusListItemDto.parseAll([
        {
          'subjectID_Enc': 'math',
          'subjectName': 'Математика',
          'semester': 3,
          'credits': 5,
        },
      ]);

      expect(items.single.lineSemester, '3');
      expect(items.single.subjectName, 'Математика');
      expect(items.single.credits, '5');
    });

    test(
      'falls back to top-level syllabusID_Enc when syllabi array is absent',
      () {
        final items = SyllabusListItemDto.parseAll([
          {
            'subjectID_Enc': 'subject-2',
            'syllabusID_Enc': 'syl-top',
            'enrollmentTypeID_Enc': 'type-a',
            'status': 2,
          },
        ]);

        expect(items, hasLength(1));
        expect(items.single.syllabi.single.syllabusIdEnc, 'syl-top');
        expect(items.single.syllabi.single.enrollmentTypeIdEnc, 'type-a');
        expect(items.single.syllabi.single.status, 2);
      },
    );

    test('non-list payload gives an empty list', () {
      expect(SyllabusListItemDto.parseAll({'items': 'no'}), isEmpty);
      expect(SyllabusListItemDto.parseAll(null), isEmpty);
    });
  });

  test('several approved syllabi stay a choice instead of the first one', () {
    final items = SyllabusListItemDto.parseAll([
      {
        'subjectID_Enc': 'math',
        'syllabi': [
          {
            'syllabusID_Enc': 'draft',
            'enrollmentTypeName': 'Грант',
            'status': 0,
          },
          {
            'syllabusID_Enc': 'full-time',
            'enrollmentTypeName': 'Очная',
            'status': 2,
          },
          {
            'syllabusID_Enc': 'distance',
            'enrollmentTypeName': 'Дистанционная',
            'status': 2,
          },
        ],
      },
    ]);

    final candidates = syllabusCandidatesForSubject(items, 'math');
    expect(candidates.map((version) => version.syllabusIdEnc), [
      'full-time',
      'distance',
    ]);

    final onlyDrafts = SyllabusListItemDto.parseAll([
      {
        'subjectID_Enc': 'math',
        'syllabi': [
          {'syllabusID_Enc': 'one', 'status': 1},
        ],
      },
    ]);
    expect(
      syllabusCandidatesForSubject(onlyDrafts, 'math').single.syllabusIdEnc,
      'one',
    );
  });

  test('study plan keeps hours and groups disciplines by semester', () {
    final list = StudentSyllabusListDto.fromJson({
      'yearOfStudy': 2,
      'semesters': [3, 4],
      'currentSemester': 3,
      'academicYear': '2026-2027',
      'programmeCode': '6В01507-1',
      'enrollmentTypeID_Enc': 'form-1',
      'items': [
        {
          'semester': 4,
          'subjectID_Enc': 'phys',
          'subjectName': 'Физика',
          'credits': 4,
          'hours': 120,
          'lectures': 20,
          'syllabi': <Object?>[],
        },
        {
          'semester': 3,
          'subjectID_Enc': 'math',
          'subjectName': 'Математика',
          'credits': '5,0',
          'hours': 150,
          'lectures': 30,
          'seminars': 15,
          'labs': null,
          'srsp': 15,
          'srs': 90,
          'syllabi': [
            {
              'syllabusID_Enc': 'syl-1',
              'languageTrack': 1,
              'authors': [
                {'fullName': 'Иванов'},
              ],
            },
            {'version': 2},
          ],
        },
        {'semester': 3},
      ],
    });

    expect(list.yearOfStudy, 2);
    expect(list.currentSemester, 3);
    expect(list.enrollmentTypeIdEnc, 'form-1');
    expect(list.items, hasLength(2));
    final math = list.items.singleWhere((item) => item.subjectIdEnc == 'math');
    expect(math.credits, 5);
    expect(math.lectures, 30);
    expect(math.labs, isNull);
    expect(math.syllabi.single.authorNames, ['Иванов']);
    expect(math.syllabi.single.languageTrack, 1);
    expect(curriculumSemesters(list), [3, 4]);
  });
}
