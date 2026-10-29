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
    String languageCode,
  ) => _entries[level]!
      .map((entry) {
        final title = entry.titles[languageCode] ?? entry.titles['ru']!;
        final description = switch (languageCode) {
          'kk' => 'Түпнұсқа жарияланған тізімдегі талап.',
          'en' => 'Requirement from the original published list.',
          _ => 'Требование из оригинального опубликованного перечня.',
        };
        return AdmissionDocument(
          id: entry.id,
          educationLevel: level,
          title: title,
          description: description,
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
    this.titles, {
    this.type = DocumentRequirementType.required,
    this.original = false,
    this.copies = 0,
  });
  final String id;
  final Map<String, String> titles;
  final DocumentRequirementType type;
  final bool original;
  final int copies;
}

Map<String, String> _t(String ru, String kk, String en) => {
  'ru': ru,
  'kk': kk,
  'en': en,
};

final _application = _Entry(
  'rector_application',
  _t(
    'Заявление на имя ректора',
    'Ректор атына өтініш',
    'Application to the rector',
  ),
  original: true,
);
final _photos = _Entry(
  'photos_3x4',
  _t(
    'Фотографии 3×4 — 6 штук',
    '3×4 фотосурет — 6 дана',
    'Six 3×4 photographs',
  ),
);
final _medical = _Entry(
  'medical_075',
  _t(
    'Медицинская справка № 075-У, включая флюорографию',
    '№ 075-У медициналық анықтама, флюорографиясымен',
    'Medical certificate No. 075-U, including fluorography',
  ),
  original: true,
);

final _entries = <EducationLevel, List<_Entry>>{
  EducationLevel.bachelor: [
    _application,
    _Entry(
      'bachelor_education',
      _t(
        'Аттестат или диплом с приложением',
        'Қосымшасы бар аттестат немесе диплом',
        'School certificate or diploma with supplement',
      ),
      original: true,
      copies: 1,
    ),
    _Entry(
      'bachelor_identity',
      _t(
        'Копия удостоверения личности',
        'Жеке куәліктің көшірмесі',
        'Copy of identity document',
      ),
      copies: 1,
    ),
    _photos,
    _medical,
    _Entry(
      'bachelor_ent',
      _t('Сертификат ЕНТ', 'ҰБТ сертификаты', 'UNT certificate'),
      original: true,
      copies: 1,
    ),
  ],
  EducationLevel.master: [
    _application,
    _Entry(
      'master_diploma',
      _t(
        'Диплом с приложениями',
        'Қосымшалары бар диплом',
        'Diploma with supplements',
      ),
      original: true,
      copies: 1,
    ),
    _Entry(
      'master_employment',
      _t(
        'Документ о трудовой деятельности',
        'Еңбек қызметі туралы құжат',
        'Employment record',
      ),
      type: DocumentRequirementType.conditional,
    ),
    _photos,
    _medical,
    _Entry(
      'master_identity',
      _t(
        'Копия удостоверения личности — 2 штуки',
        'Жеке куәлік көшірмесі — 2 дана',
        'Two identity document copies',
      ),
      copies: 2,
    ),
    _Entry(
      'master_publications',
      _t(
        'Список научных работ',
        'Ғылыми жұмыстар тізімі',
        'List of academic works',
      ),
      type: DocumentRequirementType.conditional,
    ),
    _Entry(
      'master_test',
      _t(
        'Сертификат комплексного тестирования',
        'Кешенді тестілеу сертификаты',
        'Comprehensive testing certificate',
      ),
      original: true,
    ),
  ],
  EducationLevel.doctorate: [
    _application,
    _Entry(
      'doctorate_diploma',
      _t(
        'Диплом с приложениями',
        'Қосымшалары бар диплом',
        'Diploma with supplements',
      ),
      original: true,
      copies: 1,
    ),
    _Entry(
      'doctorate_employment',
      _t(
        'Документ о трудовой деятельности',
        'Еңбек қызметі туралы құжат',
        'Employment record',
      ),
      type: DocumentRequirementType.conditional,
    ),
    _photos,
    _medical,
    _Entry(
      'doctorate_identity',
      _t(
        'Копия удостоверения личности — 2 штуки',
        'Жеке куәлік көшірмесі — 2 дана',
        'Two identity document copies',
      ),
      copies: 2,
    ),
    _Entry(
      'doctorate_research',
      _t(
        'Публикации за 3 года, план исследования и эссе',
        '3 жылдағы жарияланымдар, зерттеу жоспары және эссе',
        'Publications for 3 years, research plan and essay',
      ),
      type: DocumentRequirementType.conditional,
    ),
    _Entry(
      'doctorate_kaztest',
      _t('Сертификат КАЗТЕСТ', 'ҚАЗТЕСТ сертификаты', 'KAZTEST certificate'),
      original: true,
    ),
  ],
};
