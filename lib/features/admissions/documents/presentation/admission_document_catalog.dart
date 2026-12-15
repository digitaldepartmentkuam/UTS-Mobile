import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/documents/domain/admission_document.dart';

class AdmissionDocumentCatalog {
  const AdmissionDocumentCatalog();

  static final sources = <EducationLevel, Uri>{
    EducationLevel.bachelor: Uri.parse(
      'https://old.kuam.kz/sites/default/files/2025/ep/docB.pdf',
    ),
    EducationLevel.master: Uri.parse('https://kuam.edu.kz/media/master_ro.pdf'),
    EducationLevel.doctorate: Uri.parse(
      'https://kuam.edu.kz/media/doctor_doc_ro.pdf',
    ),
  };

  List<AdmissionDocument> documents(
    EducationLevel level,
    AppLocalizations l10n,
  ) => _entries[level]!
      .map((entry) {
        return AdmissionDocument(
          id: entry.id,
          educationLevel: level,
          title: entry.title(l10n),
          description: l10n.admissionChecklistRequirementDescription,
          requirementType: entry.type,
          originalRequired: entry.original,
          copiesCount: entry.copies,
          uploadAllowed: true,
          sourceUrl: sources[level]!,
        );
      })
      .toList(growable: false);
}

class _Entry {
  const _Entry(
    this.id,
    this.title, {
    this.type = DocumentRequirementType.required,
    this.original = false,
    this.copies = 0,
  });
  final String id;
  final String Function(AppLocalizations) title;
  final DocumentRequirementType type;
  final bool original;
  final int copies;
}

final _application = _Entry(
  'rector_application',
  (l10n) => l10n.admissionChecklistApplication,
  original: true,
);
final _photos = _Entry('photos_3x4', (l10n) => l10n.admissionChecklistPhotos);
final _medical = _Entry(
  'medical_075',
  (l10n) => l10n.admissionChecklistMedical,
  original: true,
);

final _entries = <EducationLevel, List<_Entry>>{
  EducationLevel.bachelor: [
    _application,
    _Entry(
      'bachelor_education',
      (l10n) => l10n.admissionChecklistBachelorEducation,
      original: true,
      copies: 1,
    ),
    _Entry(
      'bachelor_identity',
      (l10n) => l10n.admissionChecklistBachelorIdentity,
      copies: 1,
    ),
    _photos,
    _medical,
    _Entry(
      'bachelor_ent',
      (l10n) => l10n.admissionChecklistEnt,
      original: true,
      copies: 1,
    ),
  ],
  EducationLevel.master: [
    _application,
    _Entry(
      'master_diploma',
      (l10n) => l10n.admissionChecklistDiploma,
      original: true,
      copies: 1,
    ),
    _Entry(
      'master_employment',
      (l10n) => l10n.admissionChecklistEmployment,
      type: DocumentRequirementType.conditional,
    ),
    _photos,
    _medical,
    _Entry(
      'master_identity',
      (l10n) => l10n.admissionChecklistIdentityCopies,
      copies: 2,
    ),
    _Entry(
      'master_publications',
      (l10n) => l10n.admissionChecklistPublications,
      type: DocumentRequirementType.conditional,
    ),
    _Entry(
      'master_test',
      (l10n) => l10n.admissionChecklistComprehensiveTest,
      original: true,
    ),
  ],
  EducationLevel.doctorate: [
    _application,
    _Entry(
      'doctorate_diploma',
      (l10n) => l10n.admissionChecklistDiploma,
      original: true,
      copies: 1,
    ),
    _Entry(
      'doctorate_employment',
      (l10n) => l10n.admissionChecklistEmployment,
      type: DocumentRequirementType.conditional,
    ),
    _photos,
    _medical,
    _Entry(
      'doctorate_identity',
      (l10n) => l10n.admissionChecklistIdentityCopies,
      copies: 2,
    ),
    _Entry(
      'doctorate_research',
      (l10n) => l10n.admissionChecklistResearch,
      type: DocumentRequirementType.conditional,
    ),
    _Entry(
      'doctorate_kaztest',
      (l10n) => l10n.admissionChecklistKaztest,
      original: true,
    ),
  ],
};
