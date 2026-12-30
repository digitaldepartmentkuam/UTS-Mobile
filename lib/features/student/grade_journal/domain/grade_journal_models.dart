/// Вид занятия (`WorkKind`). [unknown] — значение, которого приложение не знает.
enum WorkKind {
  lecture,
  practice,
  lab,
  srsp,
  srs,
  unknown;

  static WorkKind fromCode(Object? code) => switch (code) {
    0 => lecture,
    1 => practice,
    2 => lab,
    3 => srsp,
    4 => srs,
    _ => unknown,
  };
}

/// Отметка о присутствии. `null` в ответе — был или не отмечено.
enum JournalPresence {
  absent,
  excused,
  late,
  unknown;

  static JournalPresence? fromWire(Object? value) => switch (value) {
    null => null,
    'absent' => absent,
    'excused' => excused,
    'late' => late,
    _ => unknown,
  };
}

/// Занятие журнала успеваемости. Все значения присылает сервер.
class JournalClass {
  const JournalClass({
    required this.date,
    required this.timeStart,
    required this.title,
    required this.kind,
    required this.teacherName,
    required this.value,
    required this.presence,
    required this.makeup,
    required this.counts,
    required this.control,
    required this.upcoming,
  });

  /// День кампуса `yyyy-MM-dd`. У СРС может не быть.
  final String? date;
  final String? timeStart;
  final String? title;
  final WorkKind kind;
  final String? teacherName;

  /// Оценка преподавателя, 0–100. `null` — оценки нет.
  final num? value;
  final JournalPresence? presence;

  /// Балл за отработку, как его поставил преподаватель.
  final int? makeup;

  /// Сколько занятие даёт в РК. `null` — ничего.
  final num? counts;

  /// РК занятия: 1 или 2. `null` — ни к одному.
  final int? control;

  /// Занятие ещё впереди: в журнале не показывается.
  final bool upcoming;

  bool get isMissed =>
      presence == JournalPresence.absent || presence == JournalPresence.excused;

  /// Пропуск отработан: преподаватель поставил балл за отработку.
  bool get isMadeUp => isMissed && makeup != null && counts != null;

  /// Без оценки и без отметки: такие занятия сворачиваются в одну строку.
  bool get isQuiet => value == null && presence == null;
}

/// Ответ `GET /api/grades/student/subject`.
class GradeJournal {
  const GradeJournal({
    required this.subjectName,
    required this.attendanceUnavailable,
    required this.makeupsUnavailable,
    required this.classes,
  });

  final String subjectName;
  final bool attendanceUnavailable;
  final bool makeupsUnavailable;

  /// Сначала ранние, как прислал сервер.
  final List<JournalClass> classes;

  /// Виды занятий, которые есть среди показываемых, в порядке перечисления.
  List<WorkKind> get kinds {
    final present = {
      for (final item in classes)
        if (!item.upcoming) item.kind,
    };
    return [
      for (final kind in WorkKind.values)
        if (present.contains(kind)) kind,
    ];
  }
}

/// Часть журнала одного РК. [control] — `1`, `2` или `null` («вне РК»).
class JournalSection {
  const JournalSection({
    required this.control,
    required this.marked,
    required this.quiet,
  });

  final int? control;

  /// Занятия с оценкой или отметкой, новые сверху.
  final List<JournalClass> marked;

  /// Занятия без оценки и отметки, новые сверху.
  final List<JournalClass> quiet;
}

/// Делит занятия по полю `control`: сначала РК2 (новее), затем РК1 и «вне РК».
///
/// Занятия с `upcoming: true` не показываются. Даты с часами телефона не
/// сравниваются: о будущем занятии говорит только сервер. Внутри части новые
/// сверху; сервер присылает занятия по порядку дат, поэтому порядок просто
/// обращается. Пустые части не возвращаются.
List<JournalSection> journalSections(
  List<JournalClass> classes, {
  WorkKind? kind,
}) {
  final groups = <int?, List<JournalClass>>{2: [], 1: [], null: []};
  for (final item in classes) {
    if (item.upcoming) continue;
    if (kind != null && item.kind != kind) continue;
    final control = item.control == 1 || item.control == 2
        ? item.control
        : null;
    groups[control]!.add(item);
  }
  return [
    for (final MapEntry(key: control, value: items) in groups.entries)
      if (items.isNotEmpty)
        JournalSection(
          control: control,
          marked: [
            for (final item in items.reversed)
              if (!item.isQuiet) item,
          ],
          quiet: [
            for (final item in items.reversed)
              if (item.isQuiet) item,
          ],
        ),
  ];
}
