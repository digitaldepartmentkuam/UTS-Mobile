import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/data_source.dart';
import '../../../../core/providers/api_providers.dart';
import '../../grade_journal/domain/grade_journal_models.dart';
import '../data/api_grades_repository.dart';
import '../data/mock_grades_repository.dart';
import '../domain/attestation_models.dart';
import '../domain/grades_repository.dart';

bool get useMockGrades => DataSourceConfig.isExplicitDemo;

final gradesRepositoryProvider = Provider<GradesRepository>((ref) {
  if (useMockGrades) return const MockGradesRepository();
  return ApiGradesRepository(ref.watch(apiHandlerProvider));
});

/// Показывать ли на экранах пометку о демо-данных.
final gradesDemoProvider = Provider<bool>(
  (ref) => ref.watch(gradesRepositoryProvider) is MockGradesRepository,
);

/// «Текущая аттестация» семестра. Ключ `null` — текущий семестр.
///
/// Данные освобождаются, когда экран закрыт, и очищаются при выходе
/// (`invalidateUserSessionCache`). Повтор выполняет экран через `ref.invalidate`.
final attestationProvider = FutureProvider.autoDispose
    .family<AttestationOverview, String?>(
      (ref, termIdEnc) => ref
          .watch(gradesRepositoryProvider)
          .fetchAttestation(termIdEnc: termIdEnc),
      retry: (_, _) => null,
    );

/// Ключ журнала успеваемости одной дисциплины.
typedef GradeJournalKey = ({String subjectIdEnc, String? termIdEnc});

/// «Журнал успеваемости» одной дисциплины.
final gradeJournalProvider = FutureProvider.autoDispose
    .family<GradeJournal, GradeJournalKey>(
      (ref, key) => ref
          .watch(gradesRepositoryProvider)
          .fetchJournal(
            subjectIdEnc: key.subjectIdEnc,
            termIdEnc: key.termIdEnc,
          ),
      retry: (_, _) => null,
    );
