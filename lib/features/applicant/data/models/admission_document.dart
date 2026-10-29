enum EducationLevel { bachelor, master, doctorate }

enum DocumentRequirementType { required, conditional, unspecified }

class AdmissionDocument {
  final String id;
  final EducationLevel educationLevel;
  final String title;
  final String description;
  final DocumentRequirementType requirementType;
  final bool originalRequired;
  final int copiesCount;
  final bool uploadAllowed;
  final Uri sourceUrl;

  const AdmissionDocument({
    required this.id,
    required this.educationLevel,
    required this.title,
    required this.description,
    required this.requirementType,
    required this.originalRequired,
    required this.copiesCount,
    required this.uploadAllowed,
    required this.sourceUrl,
  });
}
