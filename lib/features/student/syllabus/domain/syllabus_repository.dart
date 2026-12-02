import 'syllabus_models.dart';

/// Контракт загрузки силлабусов для студента. Ошибки выбрасываются как `SyllabusFailure`.
abstract interface class SyllabusRepository {
  Future<List<SyllabusListItem>> listSyllabi();

  /// Учебный план года. `semester` оставляет один семестр этого года.
  Future<StudentSyllabusList> listPlan({int? semester});

  Future<SyllabusDetails> getSyllabus(String syllabusIdEnc);
}
