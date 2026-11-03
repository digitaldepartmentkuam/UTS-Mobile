/// Нормализованная запись образовательной программы admissions API.
class EducationProgram {
  final String id;
  final String code;
  final String name;
  final String category;
  final String? description;
  final String? departmentName;
  final String? parentProgramName;
  final String languageTrack;
  final bool hasSpecializations;

  const EducationProgram({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    this.description,
    this.departmentName,
    this.parentProgramName,
    this.languageTrack = 'NONE',
    this.hasSpecializations = false,
  });

  factory EducationProgram.fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String? ?? '';

    return EducationProgram(
      id: code,
      code: code,
      name: json['name'] as String? ?? '',
      category: json['departmentName'] as String? ?? 'Без категории',
      description: json['description'] as String?,
      departmentName: json['departmentName'] as String?,
      parentProgramName: json['parentProgramName'] as String?,
      languageTrack: json['languageTrack'] as String? ?? 'NONE',
      hasSpecializations: json['hasSpecializations'] as bool? ?? false,
    );
  }
}
