
import 'models/admission_document.dart';

class MockDocumentsRepository {
  Future<List<AdmissionDocument>> getDocuments() async {
    return const [
      AdmissionDocument(
        id: 'identity',
        title: 'Документ, удостоверяющий личность',
        description: 'Пример категории документа.',
        isRequired: false,
      ),
      AdmissionDocument(
        id: 'education',
        title: 'Документ об образовании',
        description: 'Пример категории документа.',
        isRequired: false,
      ),
      AdmissionDocument(
        id: 'photos',
        title: 'Фотографии',
        description: 'Количество и формат уточняются.',
        isRequired: false,
      ),
      AdmissionDocument(
        id: 'medical',
        title: 'Медицинские документы',
        description: 'Необходимость уточняется.',
        isRequired: false,
      ),
    ];
  }
}
