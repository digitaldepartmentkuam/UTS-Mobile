import 'package:flutter/foundation.dart';

import '../../grade_journal/domain/grade_journal_models.dart';
import '../domain/attestation_models.dart';

// Разбор ответов grades-api. Числа читаются как `num` (сервер шлёт и 80, и 80.0),
// отсутствующее значение остаётся `null` и никогда не превращается в 0.

num? _num(Object? value) => value is num ? value : null;

int? _int(Object? value) => value is num ? value.toInt() : null;

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

bool? _bool(Object? value) => value is bool ? value : null;

Map<String, dynamic> _map(Object? value, String what) {
  if (value is Map) return Map<String, dynamic>.from(value);
  throw FormatException('$what is not an object');
}

List<Object?> _list(Object? value, String what) {
  if (value is List) return value;
  throw FormatException('$what is not a list');
}

/// `data` ответа `GET /api/grades/student`.
AttestationOverview parseAttestation(Object? data) {
  final json = _map(data, 'Grades');
  final terms = <GradesTerm>[
    for (final raw in _list(json['terms'], 'terms'))
      if (raw is Map && _text(raw['termID_Enc']) != null)
        GradesTerm(
          idEnc: raw['termID_Enc'] as String,
          semesterNo: _int(raw['semesterNo']),
          dateStart: _text(raw['dateStart']),
          dateEnd: _text(raw['dateEnd']),
          isCurrent: raw['isCurrent'] == true,
        ),
  ];
  final rawSubjects = _list(json['subjects'], 'subjects');
  final subjects = <AttestationSubject>[];
  for (final raw in rawSubjects) {
    // Без идентификатора дисциплину нельзя открыть: пропустить её, остальные показать.
    if (raw is! Map || _text(raw['subjectID_Enc']) == null) continue;
    subjects.add(
      AttestationSubject(
        subjectIdEnc: raw['subjectID_Enc'] as String,
        subjectName: _text(raw['subjectName']) ?? '',
        teachers: [
          if (raw['teachers'] is List)
            for (final name in raw['teachers'] as List) ?_text(name),
        ],
        unavailable: raw['unavailable'] == true,
        first: _num(raw['first']),
        second: _num(raw['second']),
        firstEnds: _text(raw['firstEnds']),
        secondEnds: _text(raw['secondEnds']),
        rating: _num(raw['rating']),
        admitted: _bool(raw['admitted']),
        exam: _num(raw['exam']),
        examFrom: _text(raw['examFrom']),
        examTo: _text(raw['examTo']),
        examMode: ExamMode.fromCode(_int(raw['examMode'])),
        finalMark: _num(raw['final']),
        isClosed: raw['isClosed'] == true,
        missed: _int(raw['missed']),
        madeUp: _int(raw['madeUp']),
      ),
    );
  }
  if (subjects.length != rawSubjects.length) {
    debugPrint(
      'GRADES: skipped ${rawSubjects.length - subjects.length} subject(s) without subjectID_Enc',
    );
  }
  return AttestationOverview(
    terms: terms,
    termIdEnc: _text(json['termID_Enc']),
    groupName: _text(json['groupName']),
    ratingShare: _int(json['ratingShare']),
    minimum: _int(json['minimum']),
    subjects: subjects,
  );
}

/// `data` ответа `GET /api/grades/student/subject`.
GradeJournal parseJournal(Object? data) {
  final json = _map(data, 'Journal');
  return GradeJournal(
    subjectName: _text(json['subjectName']) ?? '',
    attendanceUnavailable: json['attendanceUnavailable'] == true,
    makeupsUnavailable: json['makeupsUnavailable'] == true,
    classes: [
      for (final raw in _list(json['classes'], 'classes'))
        if (raw is Map)
          JournalClass(
            date: _text(raw['date']),
            timeStart: _text(raw['timeStart']),
            title: _text(raw['title']),
            kind: WorkKind.fromCode(raw['kind']),
            teacherName: _text(raw['teacherName']),
            value: _num(raw['value']),
            presence: JournalPresence.fromWire(raw['presence']),
            makeup: _int(raw['makeup']),
            counts: _num(raw['counts']),
            control: _int(raw['control']),
            upcoming: raw['upcoming'] == true,
          ),
    ],
  );
}
