import '../../grade_journal/domain/grade_journal_models.dart';
import '../domain/attestation_models.dart';
import '../domain/grades_failure.dart';
import '../domain/grades_repository.dart';
import 'grades_dto.dart';

/// Демо-оценки для разработки без сервера. Подключается только в debug-сборке
/// с явным `--dart-define=DATA_SOURCE=mock` (см. `gradesRepositoryProvider`).
///
/// Данные проходят тот же разбор, что и ответ сервера, поэтому в них есть
/// прочерки, недоступный сервис, незнакомые значения и будущие занятия.
class MockGradesRepository implements GradesRepository {
  const MockGradesRepository({this.delay = const Duration(milliseconds: 250)});

  final Duration delay;

  static const _current = 'mock-term-2+/=';
  static const _previous = 'mock-term-1+/=';

  @override
  Future<AttestationOverview> fetchAttestation({String? termIdEnc}) async {
    await Future<void>.delayed(delay);
    final term = termIdEnc ?? _current;
    if (term != _current && term != _previous) {
      throw const GradesFailure(
        GradesFailureKind.notFound,
        statusCode: 404,
        code: 'journal_not_found',
      );
    }
    return parseAttestation({
      'terms': [
        {
          'termID_Enc': _previous,
          'semesterNo': 1,
          'dateStart': '2026-01-12',
          'dateEnd': '2026-05-30',
          'isCurrent': false,
        },
        {
          'termID_Enc': _current,
          'semesterNo': 2,
          'dateStart': '2026-09-01',
          'dateEnd': '2026-12-26',
          'isCurrent': true,
        },
      ],
      'termID_Enc': term,
      'groupName': 'ИС-23-1',
      'ratingShare': 60,
      'minimum': 50,
      'subjects': term == _previous ? _previousSubjects : _currentSubjects,
    });
  }

  @override
  Future<GradeJournal> fetchJournal({
    required String subjectIdEnc,
    String? termIdEnc,
  }) async {
    await Future<void>.delayed(delay);
    final subject = [
      ..._currentSubjects,
      ..._previousSubjects,
    ].where((item) => item['subjectID_Enc'] == subjectIdEnc).firstOrNull;
    if (subject == null) {
      throw const GradesFailure(
        GradesFailureKind.notFound,
        statusCode: 404,
        code: 'journal_not_found',
      );
    }
    final unavailable = subject['unavailable'] == true;
    return parseJournal({
      'subjectName': subject['subjectName'],
      'attendanceUnavailable': unavailable,
      'makeupsUnavailable': false,
      'classes': [
        _class('2026-09-08', 'Введение', 0, 90.0, null, null, 90, 1),
        _class(
          '2026-09-15',
          'Реляционная модель',
          1,
          null,
          null,
          null,
          null,
          1,
        ),
        _class('2026-09-22', 'Ключи', 1, null, 'late', null, null, 1),
        _class('2026-10-05', 'Нормальные формы', 0, 85, null, null, 85, 1),
        _class('2026-10-12', 'SQL', 2, null, 'absent', null, 0, 1),
        _class('2026-11-02', 'Соединения', 1, 78, null, null, 78, 2),
        _class('2026-11-16', 'Индексы', 1, null, 'absent', 90, 50, 2),
        _class(
          '2026-11-23',
          'Представления',
          3,
          null,
          'excused',
          null,
          null,
          2,
        ),
        _class(null, 'Самостоятельная работа', 4, 70, null, null, 70, null),
        _class('2026-11-30', 'Новый вид', 9, null, 'unexpected', null, null, 2),
        _class('2026-12-07', 'Транзакции', 1, null, null, null, null, 2, true),
      ],
    });
  }

  static Map<String, Object?> _class(
    String? date,
    String title,
    int kind,
    num? value,
    String? presence,
    int? makeup,
    num? counts,
    int? control, [
    bool upcoming = false,
  ]) => {
    'date': date,
    'timeStart': date == null ? null : '10:00',
    'title': title,
    'kind': kind,
    'teacherName': 'Ахметов А.А.',
    'value': value,
    'presence': presence,
    'makeup': makeup,
    'counts': counts,
    'control': control,
    'upcoming': upcoming,
  };

  static Map<String, Object?> _subject(
    String id,
    String name, {
    num? first,
    num? second,
    num? rating,
    bool? admitted,
    num? exam,
    num? finalMark,
    int? examMode,
    String? examFrom,
    bool isClosed = false,
    bool unavailable = false,
    int missed = 0,
    int madeUp = 0,
  }) => {
    'subjectID_Enc': id,
    'subjectName': name,
    'teachers': ['Ахметов А.А.'],
    'unavailable': unavailable,
    'first': first,
    'second': second,
    'firstEnds': '2026-10-18',
    'secondEnds': '2026-12-12',
    'rating': rating,
    'admitted': admitted,
    'exam': exam,
    'examFrom': examFrom,
    'examTo': examFrom,
    'examMode': examMode,
    'final': finalMark,
    'isClosed': isClosed,
    'missed': missed,
    'madeUp': madeUp,
    'appealUntil': null,
    'retakeUntil': null,
    'requests': const [],
  };

  static final _currentSubjects = [
    _subject(
      'mock-subject-1+/=',
      'Базы данных',
      first: 78,
      second: 84.0,
      rating: 81,
      admitted: true,
      exam: 90,
      finalMark: 85,
      examMode: 1,
      examFrom: '2026-12-21',
      isClosed: true,
      missed: 3,
      madeUp: 2,
    ),
    _subject(
      'mock-subject-2+/=',
      'Высшая математика',
      first: 42,
      second: 47.5,
      rating: 44.75,
      admitted: false,
      missed: 6,
    ),
    _subject('mock-subject-3+/=', 'Философия', first: 88),
    _subject(
      'mock-subject-4+/=',
      'Физическая культура',
      unavailable: true,
      examMode: 7,
    ),
  ];

  static final _previousSubjects = [
    _subject(
      'mock-subject-5+/=',
      'Информатика',
      first: 91,
      second: 95,
      rating: 93,
      admitted: true,
      exam: 88,
      finalMark: 91,
      examMode: 0,
      examFrom: '2026-05-20',
      isClosed: true,
    ),
  ];
}
