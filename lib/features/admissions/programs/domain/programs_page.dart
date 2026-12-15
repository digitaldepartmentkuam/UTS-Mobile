import 'education_program.dart';

class ProgramsPage {
  final List<EducationProgram> items;
  final int totalCount;
  final int pageNumber;
  final int pageSize;
  final String? academicYearId;
  final String? academicYear;

  const ProgramsPage({
    required this.items,
    required this.totalCount,
    required this.pageNumber,
    required this.pageSize,
    this.academicYearId,
    this.academicYear,
  });

  factory ProgramsPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];

    if (rawItems is! List) {
      throw const FormatException('Expected items list');
    }

    int integer(String key, int minimum) {
      final value = json[key];
      if (value is! int || value < minimum) {
        throw FormatException('Invalid $key');
      }
      return value;
    }

    return ProgramsPage(
      academicYearId: json['academicYearID_Enc'] as String?,
      academicYear: json['academicYear'] as String?,
      items: rawItems
          .expand<EducationProgram>((item) {
            if (item is! Map) {
              throw const FormatException('Expected program object');
            }
            final group = Map<String, dynamic>.from(item);
            final variants = group['variants'];
            if (variants == null) return [EducationProgram.fromJson(group)];
            if (variants is! List) {
              throw const FormatException('Expected variants list');
            }
            return variants.map((variant) {
              if (variant is! Map) {
                throw const FormatException('Expected program variant');
              }
              final admission = variant['admission'];
              if (admission != null && admission is! Map) {
                throw const FormatException('Expected admission object');
              }
              return EducationProgram.fromJson({
                'academicYearID_Enc': json['academicYearID_Enc'],
                'academicYear': json['academicYear'],
                ...group,
                ...Map<String, dynamic>.from(variant),
                if (admission is Map) ...Map<String, dynamic>.from(admission),
                'admissionProgramID_Enc': admission is Map
                    ? admission['programID_Enc']
                    : null,
              });
            });
          })
          .toList(growable: false),
      totalCount: integer('totalCount', 0),
      pageNumber: integer('pageNumber', 1),
      pageSize: integer('pageSize', 1),
    );
  }

  bool get hasMore => pageSize > 0 && pageNumber * pageSize < totalCount;
}
