import 'syllabus_json.dart';

List<T> _parseMany<T>(
  Object? value,
  T Function(Map<String, dynamic> json) parse,
) => [for (final json in jsonMapList(value)) parse(json)];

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

  factory SyllabusDetails.fromJson(
    Map<String, dynamic> json,
  ) => SyllabusDetails(
    credits: jsonText(json['credits']),
    languageTrack: jsonInt(json['languageTrack']),
    deliveryFormat: jsonInt(json['deliveryFormat']),
    status: jsonInt(json['status']),
    version: jsonText(json['version']),
    courseAim: jsonText(json['courseAim']),
    description: jsonText(json['description']),
    prerequisites: jsonText(json['prerequisites']),
    postRequisites: jsonText(json['postRequisites']),
    competencies: jsonText(json['competencies']),
    assessmentMethods: jsonText(json['assessmentMethods']),
    researchSkillsTasks: jsonText(json['researchSkillsTasks']),
    teachingApproaches: jsonText(json['teachingApproaches']),
    specialNeedsSupport: jsonText(json['specialNeedsSupport']),
    coursePolicy: jsonText(json['coursePolicy']),
    instructors: _parseMany(json['instructors'], SyllabusInstructor.fromJson),
    outcomes: _parseMany(json['outcomes'], SyllabusOutcome.fromJson),
    topics: _parseMany(json['topics'], SyllabusTopic.fromJson),
    assessments: _parseMany(json['assessments'], SyllabusAssessment.fromJson),
    literature: _parseMany(json['literature'], SyllabusLiterature.fromJson),
    planEntries: _parseMany(json['planEntries'], SyllabusPlanEntry.fromJson),
  );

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

  factory SyllabusInstructor.fromJson(Map<String, dynamic> json) =>
      SyllabusInstructor(
        fullName: jsonText(json['fullName']),
        role: jsonInt(json['role']),
      );

  final String? fullName;

  /// Роль: 0 — автор силлабуса.
  final int? role;
}

class SyllabusOutcome {
  const SyllabusOutcome({required this.code, required this.description});

  factory SyllabusOutcome.fromJson(Map<String, dynamic> json) =>
      SyllabusOutcome(
        code: jsonText(json['outcomeCode']),
        description: jsonText(json['description']),
      );

  final String? code;
  final String? description;
}

class SyllabusAssessment {
  const SyllabusAssessment({
    required this.typeName,
    required this.weight,
    required this.description,
  });

  factory SyllabusAssessment.fromJson(Map<String, dynamic> json) =>
      SyllabusAssessment(
        typeName:
            jsonText(json['assessmentTypeName']) ??
            jsonText(json['assessmentType']),
        weight: jsonNumber(json['weight']),
        description: jsonText(json['description']),
      );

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

  factory SyllabusLiterature.fromJson(Map<String, dynamic> json) =>
      SyllabusLiterature(
        type: jsonInt(json['literatureType']),
        title: jsonText(json['title']),
        citation: jsonText(json['citation']),
      );

  /// Тип литературы: 0 — основная, 1 — дополнительная, 2 — электронный ресурс.
  final int? type;
  final String? title;
  final String? citation;
}

/// Ссылка из силлабуса: ресурс темы или элемент `literatureLinks`.
class SyllabusLink {
  const SyllabusLink({this.title, this.url});

  /// Принимает строку, объект или список из них. Элементы без текста и URL отбрасываются.
  static List<SyllabusLink> parseAll(Object? value) {
    final items = value is List ? value : [value];
    final links = <SyllabusLink>[];
    for (final item in items) {
      final link = switch (item) {
        String() => _fromText(item),
        Map() => _fromMap(jsonMap(item) ?? const {}),
        _ => null,
      };
      if (link != null) links.add(link);
    }
    return links;
  }

  static SyllabusLink? _fromText(String text) {
    final value = jsonText(text);
    if (value == null) return null;
    return SyllabusLink(
      title: value,
      url: safeWebUri(value) == null ? null : value,
    );
  }

  static SyllabusLink? _fromMap(Map<String, dynamic> json) {
    final title =
        jsonText(json['title']) ??
        jsonText(json['name']) ??
        jsonText(json['description']);
    final url =
        jsonText(json['url']) ??
        jsonText(json['link']) ??
        jsonText(json['resourceUrl']);
    if (title == null && url == null) return null;
    return SyllabusLink(title: title, url: url);
  }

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

  factory SyllabusTopic.fromJson(Map<String, dynamic> json) => SyllabusTopic(
    title: jsonText(json['title']),
    description: jsonText(json['description']),
    activityType: jsonInt(json['activityType']),
    displayOrder: jsonInt(json['displayOrder']),
    weekFrom: jsonInt(json['weekFrom']),
    weekTo: jsonInt(json['weekTo']),
    methodName: jsonText(json['methodName']),
    methodIdEnc: jsonText(json['methodID_Enc']),
    deadline: jsonText(json['deadline']),
    resourceUrl: jsonText(json['resourceUrl']),
    literatureLinks: SyllabusLink.parseAll(json['literatureLinks']),
    deliverableForm: jsonText(json['deliverableForm']),
    allocations: _parseMany(json['allocations'], SyllabusAllocation.fromJson),
  );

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

  factory SyllabusAllocation.fromJson(Map<String, dynamic> json) =>
      SyllabusAllocation(
        enrollmentTypeIdEnc: jsonText(json['enrollmentTypeID_Enc']),
        enrollmentTypeName: jsonText(json['enrollmentTypeName']),
        hours: jsonNumber(json['hours']),
        maxPoints: jsonNumber(json['maxPoints']),
      );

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

  factory SyllabusPlanEntry.fromJson(Map<String, dynamic> json) =>
      SyllabusPlanEntry(
        enrollmentTypeIdEnc: jsonText(json['enrollmentTypeID_Enc']),
        enrollmentTypeName: jsonText(json['enrollmentTypeName']),
        courseYear: jsonText(json['courseYear']),
        semester: jsonText(json['semester']),
        lectureHours: jsonNumber(json['lectureHours']),
        practiceHours: jsonNumber(json['practiceHours']),
        labHours: jsonNumber(json['labHours']),
        sropHours: jsonNumber(json['sropHours']),
        sroHours: jsonNumber(json['sroHours']),
        controlFormName: jsonText(json['controlFormName']),
        controlForm: jsonText(json['controlForm']),
        maxTotalPoints: jsonNumber(json['maxTotalPoints']),
        maxHours: jsonNumber(json['maxHours']),
        credits: jsonNumber(json['credits']),
      );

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
  });

  /// Разбирает элементы списка. Элементы без `subjectID_Enc` пропускаются.
  static List<SyllabusListItem> parseAll(Object? items) {
    final result = <SyllabusListItem>[];
    for (final json in jsonMapList(items)) {
      final subjectId = jsonText(json['subjectID_Enc']);
      if (subjectId == null) continue;
      final versions = SyllabusVersionRef.parseAll(json['syllabi']);
      final topId = jsonText(json['syllabusID_Enc']);
      result.add(
        SyllabusListItem(
          subjectIdEnc: subjectId,
          lineSemester: jsonText(json['lineSemester']),
          credits: jsonText(json['credits']),
          authorNames: [
            for (final author in jsonMapList(json['authors']))
              ?jsonText(author['fullName']),
          ],
          syllabi: versions.isNotEmpty
              ? versions
              : [
                  if (topId != null)
                    SyllabusVersionRef(
                      syllabusIdEnc: topId,
                      enrollmentTypeIdEnc: jsonText(
                        json['enrollmentTypeID_Enc'],
                      ),
                      enrollmentTypeName: jsonText(json['enrollmentTypeName']),
                      status: jsonInt(json['status']),
                    ),
                ],
        ),
      );
    }
    return result;
  }

  final String subjectIdEnc;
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
  static List<SyllabusVersionRef> parseAll(Object? value) => [
    for (final json in jsonMapList(value))
      if (jsonText(json['syllabusID_Enc']) case final id?)
        SyllabusVersionRef(
          syllabusIdEnc: id,
          enrollmentTypeIdEnc: jsonText(json['enrollmentTypeID_Enc']),
          enrollmentTypeName: jsonText(json['enrollmentTypeName']),
          status: jsonInt(json['status']),
        ),
  ];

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

  factory StudentSyllabusList.fromJson(Map<String, dynamic> json) =>
      StudentSyllabusList(
        yearOfStudy: jsonInt(json['yearOfStudy']),
        semesters: [
          for (final value
              in json['semesters'] is List
                  ? json['semesters'] as List
                  : const [])
            ?jsonInt(value),
        ],
        currentSemester: jsonInt(json['currentSemester']),
        academicYear: jsonText(json['academicYear']),
        programmeCode: jsonText(json['programmeCode']),
        programmeName: jsonText(json['programmeName']),
        enrollmentTypeIdEnc: jsonText(json['enrollmentTypeID_Enc']),
        enrollmentTypeName: jsonText(json['enrollmentTypeName']),
        items: [
          for (final item in jsonMapList(json['items']))
            ?CurriculumDiscipline.tryFromJson(item),
        ],
      );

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
  static CurriculumDiscipline? tryFromJson(Map<String, dynamic> json) {
    final subjectId = jsonText(json['subjectID_Enc']);
    if (subjectId == null) return null;
    return CurriculumDiscipline(
      semester: jsonInt(json['semester']),
      subjectIdEnc: subjectId,
      subjectName: jsonText(json['subjectName']),
      credits: jsonNumber(json['credits']),
      hours: jsonNumber(json['hours']),
      lectures: jsonNumber(json['lectures']),
      seminars: jsonNumber(json['seminars']),
      labs: jsonNumber(json['labs']),
      srsp: jsonNumber(json['srsp']),
      srs: jsonNumber(json['srs']),
      syllabi: [
        for (final item in jsonMapList(json['syllabi']))
          ?CurriculumSyllabusRef.tryFromJson(item),
      ],
    );
  }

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

  static CurriculumSyllabusRef? tryFromJson(Map<String, dynamic> json) {
    final id = jsonText(json['syllabusID_Enc']);
    if (id == null) return null;
    return CurriculumSyllabusRef(
      syllabusIdEnc: id,
      version: jsonInt(json['version']),
      languageTrack: jsonInt(json['languageTrack']),
      authorNames: [
        for (final author in jsonMapList(json['authors']))
          ?jsonText(author['fullName']),
      ],
    );
  }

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
