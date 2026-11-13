
class EducationProgram {
  final String id;
  final String courseId;
  final String code;
  final String name;
  final String? description;
  final String educationLevel;
  final String? parentCourseId;
  final String academicYearId;
  final String? academicYear;
  final String? languageTrack;
  final String? profileSubjects;
  final String examType;
  final double? minScorePaid;
  final double? minScoreGrant;

  const EducationProgram({
    required this.id,
    required this.courseId,
    required this.code,
    required this.name,
    required this.educationLevel,
    required this.academicYearId,
    required this.examType,
    this.parentCourseId,
    this.academicYear,
    this.languageTrack,
    this.profileSubjects,
    this.minScorePaid,
    this.minScoreGrant,
    this.description,
  });

  factory EducationProgram.fromJson(Map<String, dynamic> json) {
    double? parseNumber(Object? value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString());
    }

    String requiredString(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('Invalid $key');
      }
      return value;
    }

    return EducationProgram(
      id: requiredString('id_Enc'),
      courseId: requiredString('courseID_Enc'),
      code: json['courseCode'] as String? ?? '',
      name: json['courseName'] as String? ?? '',
      description: json['description'] as String?,
      educationLevel:
          json['educationLevel'] as String? ?? 'bachelor',
      parentCourseId: json['parentCourseID_Enc'] as String?,
      academicYearId: requiredString('academicYearID_Enc'),
      academicYear: json['academicYear'] as String?,
      languageTrack: json['courseLanguageTrack'] as String?,
      profileSubjects: json['profileSubjects'] as String?,
      examType: json['examType'] as String? ?? '',
      minScorePaid: parseNumber(json['minScorePaid']),
      minScoreGrant: parseNumber(json['minScoreGrant']),
    );
  }

  String get educationLevelName {
    switch (educationLevel.toLowerCase()) {
      case 'bachelor':
        return 'Бакалавриат';
      case 'master':
        return 'Магистратура';
      case 'doctorate':
      case 'doctoral':
      case 'phd':
        return 'Докторантура';
      default:
        return educationLevel;
    }
  }
}
