import 'syllabus_models.dart';

/// Контракт загрузки силлабусов для студента. Ошибки выбрасываются как `SyllabusFailure`.
abstract interface class SyllabusRepository {
  Future<List<SyllabusListItem>> listSyllabi();

  Future<SyllabusDetails> getSyllabus(String syllabusIdEnc);
}
