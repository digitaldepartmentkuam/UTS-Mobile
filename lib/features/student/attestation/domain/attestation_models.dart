/// Семестр из `terms` ответа `GET /api/grades/student`.
class GradesTerm {
  const GradesTerm({
    required this.idEnc,
    required this.semesterNo,
    required this.dateStart,
    required this.dateEnd,
    required this.isCurrent,
  });

  final String idEnc;
  final int? semesterNo;

  /// День кампуса `yyyy-MM-dd`, без часового пояса.
  final String? dateStart;
  final String? dateEnd;
  final bool isCurrent;
}

/// Форма экзамена. [unknown] — значение, которого приложение ещё не знает.
enum ExamMode {
  oral,
  test,
  mixed,
  unknown;

  static ExamMode? fromCode(int? code) => switch (code) {
    null => null,
    0 => oral,
    1 => test,
    2 => mixed,
    _ => unknown,
  };
}

/// Дисциплина «Текущей аттестации». Все оценки присылает сервер:
/// приложение ничего не вычисляет, `null` показывается прочерком.
class AttestationSubject {
  const AttestationSubject({
    required this.subjectIdEnc,
    required this.subjectName,
    required this.teachers,
    required this.unavailable,
    required this.first,
    required this.second,
    required this.firstEnds,
    required this.secondEnds,
    required this.rating,
    required this.admitted,
    required this.exam,
    required this.examFrom,
    required this.examTo,
    required this.examMode,
    required this.finalMark,
    required this.isClosed,
    required this.missed,
    required this.madeUp,
  });

  final String subjectIdEnc;
  final String subjectName;
  final List<String> teachers;

  /// Соседний сервис не отвечает: РК1 и РК2 сейчас неизвестны.
  final bool unavailable;
  final num? first;
  final num? second;
  final String? firstEnds;
  final String? secondEnds;
  final num? rating;

  /// `null` — о допуске пока не писать.
  final bool? admitted;
  final num? exam;
  final String? examFrom;
  final String? examTo;
  final ExamMode? examMode;

  /// Поле `final` ответа: итоговая оценка закрытой ведомости.
  final num? finalMark;
  final bool isClosed;
  final int? missed;
  final int? madeUp;
}

/// Ответ `GET /api/grades/student`.
class AttestationOverview {
  const AttestationOverview({
    required this.terms,
    required this.termIdEnc,
    required this.groupName,
    required this.ratingShare,
    required this.minimum,
    required this.subjects,
  });

  final List<GradesTerm> terms;

  /// Семестр ответа. `null` — семестра нет, дисциплин тоже.
  final String? termIdEnc;
  final String? groupName;

  /// Доля рейтинга в итоговой оценке, %.
  final int? ratingShare;

  /// Порог допуска. `null` — порога нет.
  final int? minimum;
  final List<AttestationSubject> subjects;

  GradesTerm? get term {
    for (final item in terms) {
      if (item.idEnc == termIdEnc) return item;
    }
    return null;
  }
}
