import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/student/attestation/application/grades_providers.dart';
import 'package:flutter_application_1/features/student/attestation/data/grades_dto.dart';
import 'package:flutter_application_1/features/student/attestation/domain/attestation_models.dart';
import 'package:flutter_application_1/features/student/attestation/domain/grades_repository.dart';
import 'package:flutter_application_1/features/student/grade_journal/domain/grade_journal_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'grades_fixture.dart';

/// Отвечает оценками текущей «учётной записи».
class _AccountRepository implements GradesRepository {
  String account = 'first';
  int attestations = 0;
  int journals = 0;

  @override
  Future<AttestationOverview> fetchAttestation({String? termIdEnc}) async {
    attestations++;
    return parseAttestation(
      gradesData(subjects: [gradesSubject(name: 'Предмет $account')]),
    );
  }

  @override
  Future<GradeJournal> fetchJournal({
    required String subjectIdEnc,
    String? termIdEnc,
  }) async {
    journals++;
    return parseJournal({...journalData(), 'subjectName': 'Журнал $account'});
  }
}

void main() {
  test('logout clears the marks of the previous account', () async {
    final repository = _AccountRepository();
    final container = ProviderContainer(
      overrides: [gradesRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    const key = (subjectIdEnc: 's', termIdEnc: null);
    // Keep the screens open while the account changes.
    container.listen(attestationProvider(null), (_, _) {});
    container.listen(gradeJournalProvider(key), (_, _) {});

    final first = await container.read(attestationProvider(null).future);
    expect(first.subjects.single.subjectName, 'Предмет first');
    expect(
      (await container.read(gradeJournalProvider(key).future)).subjectName,
      'Журнал first',
    );

    repository.account = 'second';
    container.read(Provider<void>((ref) => invalidateUserSessionCache(ref)));

    final second = await container.read(attestationProvider(null).future);
    expect(second.subjects.single.subjectName, 'Предмет second');
    expect(
      (await container.read(gradeJournalProvider(key).future)).subjectName,
      'Журнал second',
    );
    expect(repository.attestations, 2);
    expect(repository.journals, 2);
  });

  test('demo marks need an explicit DATA_SOURCE=mock', () {
    // DATA_SOURCE defaults to mock, yet without the define the API is used.
    expect(useMockGrades, isFalse);
  });
}
