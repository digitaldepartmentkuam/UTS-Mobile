import 'dart:convert';

class EducationProgram {
  final String id;
  final String? admissionId;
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
  final List<ProgramTuition> tuitions;

  const EducationProgram({
    required this.id,
    this.admissionId,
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
    this.tuitions = const [],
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

    String? encoded(String key) {
      final value = json[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    return EducationProgram(
      admissionId: encoded('admissionProgramID_Enc'),
      id:
          encoded('programID_Enc') ??
          encoded('id_Enc') ??
          requiredString('courseID_Enc'),
      courseId: requiredString('courseID_Enc'),
      code: json['courseCode'] as String? ?? '',
      name: json['courseName'] as String? ?? '',
      description: json['description'] as String?,
      educationLevel: json['educationLevel'] as String? ?? 'bachelor',
      parentCourseId: json['parentCourseID_Enc'] as String?,
      academicYearId: requiredString('academicYearID_Enc'),
      academicYear: json['academicYear'] as String?,
      languageTrack: json['courseLanguageTrack'] as String?,
      profileSubjects: switch (json['profileSubjects']) {
        final String value => value,
        final List values when values.every((v) => v is String) => values.join(
          ', ',
        ),
        final Object value => jsonEncode(value),
        null => null,
      },
      examType: json['examType'] as String? ?? '',
      minScorePaid: parseNumber(json['minScorePaid']),
      minScoreGrant: parseNumber(json['minScoreGrant']),
      tuitions: (json['tuitions'] as List? ?? const [])
          .map(
            (item) =>
                ProgramTuition.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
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

class ProgramTuition {
  const ProgramTuition({
    required this.enrollmentTypeName,
    required this.amount,
    required this.currency,
  });

  final String enrollmentTypeName;
  final double amount;
  final String currency;

  factory ProgramTuition.fromJson(Map<String, dynamic> json) {
    final raw = json['amount'];
    final amount = raw is num ? raw.toDouble() : double.tryParse('$raw');
    if (amount == null || !amount.isFinite || amount < 0) {
      throw const FormatException('Invalid tuition amount');
    }
    return ProgramTuition(
      enrollmentTypeName: json['enrollmentTypeName'] as String? ?? '',
      amount: amount,
      currency: json['currency'] as String? ?? 'KZT',
    );
  }
}
