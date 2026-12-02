import 'package:flutter_application_1/features/student/syllabus/data/syllabus_dto.dart';
// СИНТЕТИЧЕСКАЯ фикстура по списку полей из задания.
// Это НЕ захват реального ответа сервера. Реальный API не проверялся: нет учётных данных.
// Когда появится реальный JSON, его нужно сверить с этой структурой и заменить фикстуру.
//
// Два типа зачисления с разными значениями, чтобы тесты ловили смешивание данных:
//   'type-a' (Очная):   1 курс, 1 семестр, лекции 30 ч, всего 90 ч
//   'type-b' (Заочная): 2 курс, 1 семестр, лекции 10 ч, всего 60 ч

import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';

const syntheticTypeA = 'type-a';
const syntheticTypeB = 'type-b';

/// Полный ответ `data` для `GET /api/syllabus/student/view/{id}` (синтетический).
Map<String, dynamic> syntheticSyllabusData() => {
  'credits': 5,
  'languageTrack': 1,
  'deliveryFormat': 0,
  'status': 2,
  'version': '3',
  'courseAim': 'Цель дисциплины',
  'description': 'Описание дисциплины',
  'prerequisites': 'Математика',
  'postRequisites': null,
  'competencies': '',
  'assessmentMethods': 'Экзамен',
  'researchSkillsTasks': null,
  'teachingApproaches': null,
  'specialNeedsSupport': null,
  'coursePolicy': 'Посещаемость обязательна',
  'instructors': [
    {'fullName': 'Иванов И.И.', 'role': 0},
    {'fullName': 'Петров П.П.', 'role': 1},
  ],
  'outcomes': [
    {'outcomeCode': 'LO1', 'description': 'Знать основы'},
  ],
  'topics': [
    {
      'title': 'Тема 1',
      'description': 'Введение',
      'activityType': 0,
      'displayOrder': 1,
      'weekFrom': 1,
      'weekTo': 2,
      'methodName': 'Лекция-дискуссия',
      'methodID_Enc': 'method-1',
      'deadline': '2026-12-15T00:00:00',
      'resourceUrl': 'https://uts.kuam.kz/material/1',
      'literatureLinks': [
        {'title': 'Учебник', 'url': 'https://example.org/book'},
        'Конспект лекций',
      ],
      'deliverableForm': 'Конспект',
      'allocations': [
        {
          'enrollmentTypeID_Enc': syntheticTypeA,
          'enrollmentTypeName': 'Очная',
          'hours': 2,
          'maxPoints': 10,
        },
        {
          'enrollmentTypeID_Enc': syntheticTypeB,
          'enrollmentTypeName': 'Заочная',
          'hours': '1',
          'maxPoints': '5',
        },
      ],
    },
    {
      'title': 'Тема только для заочной',
      'activityType': 1,
      'displayOrder': 2,
      'allocations': [
        {
          'enrollmentTypeID_Enc': syntheticTypeB,
          'enrollmentTypeName': 'Заочная',
          'hours': 4,
          'maxPoints': 20,
        },
      ],
    },
    {
      'title': 'Тема без нагрузки',
      'activityType': 3,
      'displayOrder': 3,
      'allocations': <Object?>[],
    },
  ],
  'assessments': [
    {
      'assessmentTypeName': 'Рубежный контроль',
      'weight': 30,
      'description': 'Тест',
    },
    {'assessmentType': 'Итоговый', 'weight': '70', 'description': null},
  ],
  'literature': [
    {
      'literatureType': 0,
      'title': 'Основная книга',
      'citation': 'Автор. Книга. 2020.',
    },
  ],
  'planEntries': [
    {
      'enrollmentTypeID_Enc': syntheticTypeA,
      'enrollmentTypeName': 'Очная',
      'courseYear': '1',
      'semester': '1',
      'lectureHours': 30,
      'practiceHours': 15,
      'labHours': null,
      'sropHours': 10,
      'sroHours': '35',
      'controlFormName': 'Экзамен',
      'controlForm': 'exam',
      'maxTotalPoints': 100,
      'maxHours': 90,
      'credits': '3,0',
    },
    {
      'enrollmentTypeID_Enc': syntheticTypeB,
      'enrollmentTypeName': 'Заочная',
      'courseYear': '2',
      'semester': '1',
      'lectureHours': 10,
      'practiceHours': 4,
      'maxHours': 60,
      'controlFormName': 'Зачёт',
      'maxTotalPoints': 100,
      'credits': 2,
    },
  ],
  'futureField': {'anything': true},
};

/// Полный конверт ответа сервера: `{success, message, data}`.
Map<String, dynamic> syntheticEnvelope(Object? data) => {
  'success': true,
  'status': 200,
  'message': 'OK',
  'data': data,
};

/// Модель из синтетического JSON (для тестов, которым нужна уже разобранная модель).
SyllabusDetails syntheticDetails() =>
    SyllabusDetailsDto.fromJson(syntheticSyllabusData());
