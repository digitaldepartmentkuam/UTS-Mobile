/// Полный силлабус из ответа `GET /api/syllabus/student/view/{id}`.
///
/// Отсутствующие поля и поля неожиданного типа становятся `null`, коллекции —
/// пустыми списками. Значения по умолчанию не подставляются.
class SyllabusDetails {
  const SyllabusDetails({
    required this.credits,
    required this.languageTrack,
    required this.deliveryFormat,
    required this.status,
    required this.version,
    required this.courseAim,
    required this.description,
    required this.prerequisites,
    required this.postRequisites,
    required this.competencies,
    required this.assessmentMethods,
    required this.researchSkillsTasks,
    required this.teachingApproaches,
    required this.specialNeedsSupport,
    required this.coursePolicy,
    required this.instructors,
    required this.outcomes,
    required this.topics,
    required this.assessments,
    required this.literature,
    required this.planEntries,
  });

  /// Кредиты как текст: сервер может прислать число или строку.
  final String? credits;

  /// Код языка обучения: 0 — казахский, 1 — русский, 2 — английский.
  final int? languageTrack;

  /// Код формата обучения: 0 — очно, 1 — дистанционно, 2 — смешанный.
  final int? deliveryFormat;

  /// Код статуса силлабуса.
  final int? status;
  final String? version;
  final String? courseAim;
  final String? description;
  final String? prerequisites;
  final String? postRequisites;
  final String? competencies;
  final String? assessmentMethods;
  final String? researchSkillsTasks;
  final String? teachingApproaches;
  final String? specialNeedsSupport;
  final String? coursePolicy;
  final List<SyllabusInstructor> instructors;
  final List<SyllabusOutcome> outcomes;
  final List<SyllabusTopic> topics;
  final List<SyllabusAssessment> assessments;
  final List<SyllabusLiterature> literature;

  /// Выписка из учебного плана. Содержит строки по всем типам зачисления.
  final List<SyllabusPlanEntry> planEntries;
}

class SyllabusInstructor {
  const SyllabusInstructor({required this.fullName, required this.role});

  final String? fullName;

  /// Роль: 0 — автор силлабуса.
  final int? role;
}

class SyllabusOutcome {
  const SyllabusOutcome({required this.code, required this.description});

  final String? code;
  final String? description;
}

class SyllabusAssessment {
  const SyllabusAssessment({
    required this.typeName,
    required this.weight,
    required this.description,
  });

  final String? typeName;

  /// Удельный вес в процентах.
  final double? weight;
  final String? description;
}

class SyllabusLiterature {
  const SyllabusLiterature({
    required this.type,
    required this.title,
    required this.citation,
  });

  /// Тип литературы: 0 — основная, 1 — дополнительная, 2 — электронный ресурс.
  final int? type;
  final String? title;
  final String? citation;
}

/// Ссылка из силлабуса: ресурс темы или элемент `literatureLinks`.
class SyllabusLink {
  const SyllabusLink({this.title, this.url});

  /// Принимает строку, объект или список из них. Элементы без текста и URL отбрасываются.

  final String? title;
  final String? url;

  /// Подпись для кнопки: название, а если его нет — сам адрес.
  String get label => title ?? url ?? '';
}

class SyllabusTopic {
  const SyllabusTopic({
    required this.title,
    required this.description,
    required this.activityType,
    required this.displayOrder,
    required this.weekFrom,
    required this.weekTo,
    required this.methodName,
    required this.methodIdEnc,
    required this.deadline,
    required this.resourceUrl,
    required this.literatureLinks,
    required this.deliverableForm,
    required this.allocations,
  });

  final String? title;
  final String? description;

  /// Вид занятия: 0 — лекция, 1 — практика, 2 — лабораторная, 3 — СРО, 4 — СРОП.
  final int? activityType;
  final int? displayOrder;
  final int? weekFrom;
  final int? weekTo;
  final String? methodName;
  final String? methodIdEnc;

  /// Срок в исходном виде; форматируется в презентации.
  final String? deadline;
  final String? resourceUrl;
  final List<SyllabusLink> literatureLinks;
  final String? deliverableForm;

  /// Нагрузка по всем типам зачисления. Фильтруется через `SyllabusEnrollmentView`.
  final List<SyllabusAllocation> allocations;
}

/// Нагрузка темы для одного типа зачисления.
class SyllabusAllocation {
  const SyllabusAllocation({
    required this.enrollmentTypeIdEnc,
    required this.enrollmentTypeName,
    required this.hours,
    required this.maxPoints,
  });

  final String? enrollmentTypeIdEnc;
  final String? enrollmentTypeName;
  final double? hours;
  final double? maxPoints;
}

/// Строка выписки из учебного плана для одного типа зачисления.
class SyllabusPlanEntry {
  const SyllabusPlanEntry({
    required this.enrollmentTypeIdEnc,
    required this.enrollmentTypeName,
    required this.courseYear,
    required this.semester,
    required this.lectureHours,
    required this.practiceHours,
    required this.labHours,
    required this.sropHours,
    required this.sroHours,
    required this.controlFormName,
    required this.controlForm,
    required this.maxTotalPoints,
    required this.maxHours,
    required this.credits,
  });

  final String? enrollmentTypeIdEnc;
  final String? enrollmentTypeName;
  final String? courseYear;
  final String? semester;
  final double? lectureHours;
  final double? practiceHours;
  final double? labHours;
  final double? sropHours;
  final double? sroHours;
  final String? controlFormName;
  final String? controlForm;
  final double? maxTotalPoints;
  final double? maxHours;
  final double? credits;

  /// Форма контроля: сначала `controlFormName`, затем `controlForm`.
  String? get controlFormLabel => controlFormName ?? controlForm;
}

/// Элемент списка `GET /api/syllabus/student/list`.
class SyllabusListItem {
  const SyllabusListItem({
    required this.subjectIdEnc,
    required this.lineSemester,
    required this.credits,
    required this.authorNames,
    required this.syllabi,
    this.subjectName,
  });

  /// Разбирает элементы списка. Элементы без `subjectID_Enc` пропускаются.

  final String subjectIdEnc;
  final String? subjectName;
  final String? lineSemester;
  final String? credits;
  final List<String> authorNames;

  /// Варианты силлабуса (обычно по одному на тип зачисления).
  final List<SyllabusVersionRef> syllabi;
}

/// Ссылка на конкретный силлабус из списка с его типом зачисления.
class SyllabusVersionRef {
  const SyllabusVersionRef({
    required this.syllabusIdEnc,
    required this.enrollmentTypeIdEnc,
    required this.enrollmentTypeName,
    this.status,
  });

  /// Пропускает элементы без `syllabusID_Enc`: без него открыть силлабус нельзя.

  final String syllabusIdEnc;
  final String? enrollmentTypeIdEnc;
  final String? enrollmentTypeName;
  final int? status;
}

/// Варианты силлабуса дисциплины для перехода из занятия.
///
/// Утверждённые (status 2) важнее остальных. Если их несколько, возвращаются
/// все: экран спрашивает тип зачисления и не открывает первый попавшийся.
List<SyllabusVersionRef> syllabusCandidatesForSubject(
  List<SyllabusListItem> items,
  String subjectIdEnc,
) {
  final target = subjectIdEnc.trim();
  if (target.isEmpty) return const [];
  final versions = <SyllabusVersionRef>[
    for (final item in items)
      if (item.subjectIdEnc.trim() == target) ...item.syllabi,
  ];
  final approved = [
    for (final version in versions)
      if (version.status == 2) version,
  ];
  return approved.isNotEmpty ? approved : versions;
}

/// Ответ `GET /api/syllabus/student/list`: учебный план года и утверждённые силлабусы.
class StudentSyllabusList {
  const StudentSyllabusList({
    this.yearOfStudy,
    this.semesters = const [],
    this.currentSemester,
    this.academicYear,
    this.programmeCode,
    this.programmeName,
    this.enrollmentTypeIdEnc,
    this.enrollmentTypeName,
    this.items = const [],
  });

  /// Курс, 1–5. Пусто, если сервер его не прислал.
  final int? yearOfStudy;

  /// Семестры этого курса в плане студента.
  final List<int> semesters;

  /// Семестр, который идёт сейчас. Пусто, если календарь его не определяет.
  final int? currentSemester;
  final String? academicYear;
  final String? programmeCode;
  final String? programmeName;
  final String? enrollmentTypeIdEnc;
  final String? enrollmentTypeName;
  final List<CurriculumDiscipline> items;
}

/// Дисциплина плана в одном семестре и её часы.
class CurriculumDiscipline {
  const CurriculumDiscipline({
    required this.semester,
    required this.subjectIdEnc,
    required this.subjectName,
    required this.credits,
    required this.hours,
    required this.lectures,
    required this.seminars,
    required this.labs,
    required this.srsp,
    required this.srs,
    required this.syllabi,
  });

  /// Пропускает строку без `subjectID_Enc`: такую дисциплину не открыть.

  final int? semester;
  final String subjectIdEnc;
  final String? subjectName;
  final double? credits;
  final double? hours;
  final double? lectures;
  final double? seminars;
  final double? labs;
  final double? srsp;
  final double? srs;
  final List<CurriculumSyllabusRef> syllabi;
}

/// Утверждённый силлабус дисциплины из списка плана.
class CurriculumSyllabusRef {
  const CurriculumSyllabusRef({
    required this.syllabusIdEnc,
    this.version,
    this.languageTrack,
    this.authorNames = const [],
  });

  final String syllabusIdEnc;
  final int? version;

  /// 0 — казахский, 1 — русский, 2 — английский.
  final int? languageTrack;
  final List<String> authorNames;
}

/// Семестры в порядке плана. Семестр без номера остаётся последним.
List<int?> curriculumSemesters(StudentSyllabusList list) {
  final present = <int?>{for (final item in list.items) item.semester};
  final ordered = <int?>[
    for (final semester in list.semesters)
      if (present.contains(semester)) semester,
  ];
  final known = ordered.toSet();
  final extra = [
    for (final semester in present)
      if (semester != null && !known.contains(semester)) semester,
  ]..sort();
  return [...ordered, ...extra, if (present.contains(null)) null];
}

/// Абсолютный http/https адрес или `null`. Другие схемы (`javascript:`, `intent:`, относительные пути) не открываются.
Uri? safeWebUri(String? raw) {
  final text = raw?.trim();
  if (text == null || text.isEmpty || text == 'null') return null;
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  return uri.scheme == 'https' || uri.scheme == 'http' ? uri : null;
}
