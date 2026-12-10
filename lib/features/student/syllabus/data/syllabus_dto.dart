import '../domain/syllabus_models.dart';
import 'syllabus_json.dart';

List<T> _parseMany<T>(
  Object? value,
  T Function(Map<String, dynamic> json) parse,
) => [for (final json in jsonMapList(value)) parse(json)];

abstract final class SyllabusDetailsDto {
  static SyllabusDetails fromJson(Map<String, dynamic> json) => SyllabusDetails(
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
    instructors: _parseMany(
      json['instructors'],
      SyllabusInstructorDto.fromJson,
    ),
    outcomes: _parseMany(json['outcomes'], SyllabusOutcomeDto.fromJson),
    topics: _parseMany(json['topics'], SyllabusTopicDto.fromJson),
    assessments: _parseMany(
      json['assessments'],
      SyllabusAssessmentDto.fromJson,
    ),
    literature: _parseMany(json['literature'], SyllabusLiteratureDto.fromJson),
    planEntries: _parseMany(json['planEntries'], SyllabusPlanEntryDto.fromJson),
  );
}

abstract final class SyllabusInstructorDto {
  static SyllabusInstructor fromJson(Map<String, dynamic> json) =>
      SyllabusInstructor(
        fullName: jsonText(json['fullName']),
        role: jsonInt(json['role']),
      );
}

abstract final class SyllabusOutcomeDto {
  static SyllabusOutcome fromJson(Map<String, dynamic> json) => SyllabusOutcome(
    code: jsonText(json['outcomeCode']),
    description: jsonText(json['description']),
  );
}

abstract final class SyllabusAssessmentDto {
  static SyllabusAssessment fromJson(Map<String, dynamic> json) =>
      SyllabusAssessment(
        typeName:
            jsonText(json['assessmentTypeName']) ??
            jsonText(json['assessmentType']),
        weight: jsonNumber(json['weight']),
        description: jsonText(json['description']),
      );
}

abstract final class SyllabusLiteratureDto {
  static SyllabusLiterature fromJson(Map<String, dynamic> json) =>
      SyllabusLiterature(
        type: jsonInt(json['literatureType']),
        title: jsonText(json['title']),
        citation: jsonText(json['citation']),
      );
}

abstract final class SyllabusLinkDto {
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
}

abstract final class SyllabusTopicDto {
  static SyllabusTopic fromJson(Map<String, dynamic> json) => SyllabusTopic(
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
    literatureLinks: SyllabusLinkDto.parseAll(json['literatureLinks']),
    deliverableForm: jsonText(json['deliverableForm']),
    allocations: _parseMany(
      json['allocations'],
      SyllabusAllocationDto.fromJson,
    ),
  );
}

abstract final class SyllabusAllocationDto {
  static SyllabusAllocation fromJson(Map<String, dynamic> json) =>
      SyllabusAllocation(
        enrollmentTypeIdEnc: jsonText(json['enrollmentTypeID_Enc']),
        enrollmentTypeName: jsonText(json['enrollmentTypeName']),
        hours: jsonNumber(json['hours']),
        maxPoints: jsonNumber(json['maxPoints']),
      );
}

abstract final class SyllabusPlanEntryDto {
  static SyllabusPlanEntry fromJson(Map<String, dynamic> json) =>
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
}

abstract final class SyllabusListItemDto {
  static List<SyllabusListItem> parseAll(Object? items) {
    final result = <SyllabusListItem>[];
    for (final json in jsonMapList(items)) {
      final subjectId = jsonText(json['subjectID_Enc']);
      if (subjectId == null) continue;
      final versions = SyllabusVersionRefDto.parseAll(json['syllabi']);
      final topId = jsonText(json['syllabusID_Enc']);
      result.add(
        SyllabusListItem(
          subjectIdEnc: subjectId,
          subjectName: jsonText(json['subjectName']),
          lineSemester:
              jsonText(json['lineSemester']) ?? jsonText(json['semester']),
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
}

abstract final class SyllabusVersionRefDto {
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
}

abstract final class StudentSyllabusListDto {
  static StudentSyllabusList fromJson(Map<String, dynamic> json) =>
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
            ?CurriculumDisciplineDto.tryFromJson(item),
        ],
      );
}

abstract final class CurriculumDisciplineDto {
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
          ?CurriculumSyllabusRefDto.tryFromJson(item),
      ],
    );
  }
}

abstract final class CurriculumSyllabusRefDto {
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
}
