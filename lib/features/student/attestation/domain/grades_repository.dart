import '../../grade_journal/domain/grade_journal_models.dart';
import 'attestation_models.dart';

/// Оценки текущего студента. Чьи оценки, сервер берёт из токена.
///
/// Ошибки приходят как `GradesFailure`.
abstract interface class GradesRepository {
  /// `GET /api/grades/student`. [termIdEnc] `null` — текущий семестр.
  Future<AttestationOverview> fetchAttestation({String? termIdEnc});

  /// `GET /api/grades/student/subject`. [termIdEnc] `null` — текущий семестр.
  Future<GradeJournal> fetchJournal({
    required String subjectIdEnc,
    String? termIdEnc,
  });
}
