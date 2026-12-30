/// Ответы grades-api по образцу раздела 6.39–6.40 руководства.
Map<String, Object?> gradesData({
  List<Map<String, Object?>>? subjects,
  String? termIdEnc = 'Qq5Rr6Ss7Tt8Uu9Vv0Ww1w==',
}) => {
  'terms': [
    {
      'termID_Enc': 'Prev+term/1==',
      'semesterNo': 1,
      'dateStart': '2026-01-12',
      'dateEnd': '2026-05-30',
      'isCurrent': false,
    },
    {
      'termID_Enc': 'Qq5Rr6Ss7Tt8Uu9Vv0Ww1w==',
      'semesterNo': 2,
      'dateStart': '2026-09-01',
      'dateEnd': '2026-12-26',
      'isCurrent': true,
    },
  ],
  'termID_Enc': termIdEnc,
  'groupName': 'ИС-23-1',
  'ratingShare': 60,
  'minimum': 50,
  'subjects': subjects ?? [gradesSubject()],
};

Map<String, Object?> gradesSubject({
  String id = 'Ll6Mm7Nn8Oo9Pp0Qq1Rr2w==',
  String name = 'Базы данных',
  Object? first = 78,
  Object? second = 84.0,
  Object? rating = 81,
  Object? admitted = true,
  Object? exam = 90,
  Object? finalMark = 85,
  Object? examMode = 1,
  bool unavailable = false,
  bool isClosed = true,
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
  'examFrom': '2026-12-21',
  'examTo': '2026-12-21',
  'examMode': examMode,
  'final': finalMark,
  'isClosed': isClosed,
  'missed': 3,
  'madeUp': 2,
  'appealUntil': null,
  'retakeUntil': null,
  'requests': const [],
};

Map<String, Object?> journalClass({
  String? date = '2026-10-05',
  String title = 'Нормальные формы',
  Object? kind = 0,
  Object? value,
  Object? presence,
  Object? makeup,
  Object? counts,
  Object? control = 1,
  bool upcoming = false,
}) => {
  'date': date,
  'timeStart': '09:00',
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

Map<String, Object?> journalData({
  List<Map<String, Object?>>? classes,
  bool attendanceUnavailable = false,
  bool makeupsUnavailable = false,
}) => {
  'subjectName': 'Базы данных',
  'attendanceUnavailable': attendanceUnavailable,
  'makeupsUnavailable': makeupsUnavailable,
  'classes':
      classes ??
      [
        journalClass(value: 85, counts: 85),
        journalClass(
          date: '2026-11-16',
          title: 'Индексы',
          kind: 1,
          presence: 'absent',
          makeup: 90,
          counts: 50,
          control: 2,
        ),
        journalClass(
          date: '2026-12-07',
          title: 'Транзакции',
          kind: 1,
          control: 2,
          upcoming: true,
        ),
      ],
};
