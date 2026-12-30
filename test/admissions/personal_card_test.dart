import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_status_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'draft_fixture.dart';

void main() {
  test('16 groups include separate names and separate parents', () {
    final card = completePersonalCard();
    expect(card.completedGroups, hasLength(16));
    expect(card.completedCount, 16);
    expect(card.isComplete, isTrue);
    expect(card.fullName, 'Примеров Тест Примерович');
    final missing = completePersonalCard(
      changes: {PersonalCardField.lastName: ''},
    );
    expect(missing.completedCount, 15);
    expect(missing.isComplete, isFalse);
  });
  test(
    'explicit no patronymic and unavailable parents do not fabricate values',
    () {
      final card = ApplicantPersonalCard(
        values: completePersonalCard(
          changes: {PersonalCardField.middleName: ''},
        ).values,
        noMiddleName: true,
        fatherUnknown: true,
        motherUnknown: true,
        socialStatuses: {ApplicantSocialStatus.none},
      );
      expect(card.isComplete, isTrue);
      expect(card.fullName, 'Примеров Тест');
      expect(card.value(PersonalCardField.fatherName), isEmpty);
    },
  );
  test(
    'date-only validity, future dates and document chronology are checked',
    () {
      expect(cardDate('2026-02-31'), isNull);
      expect(cardDate('2024-02-29'), DateTime(2024, 2, 29));
      final future = completePersonalCard(
        changes: {PersonalCardField.birthDate: '2028-01-01'},
      );
      expect(
        future.issue(PersonalCardField.birthDate, today: DateTime(2026, 1, 1)),
        CardFieldIssue.date,
      );
      final document = completePersonalCard(
        changes: {PersonalCardField.identityIssuedOn: '2000-01-01'},
      );
      expect(
        document.issue(PersonalCardField.identityIssuedOn),
        CardFieldIssue.date,
      );
    },
  );
  test('IIN needs 12 digits and a valid control digit', () {
    expect(completePersonalCard().issue(PersonalCardField.iin), isNull);
    for (final input in ['123', '12345678901x', '1234567890123']) {
      expect(
        completePersonalCard(changes: {PersonalCardField.iin: input})
            .issue(PersonalCardField.iin),
        CardFieldIssue.iin,
      );
    }
    // First weights 1..11.
    expect(iinChecksumValid('900101300017'), isTrue);
    // 123456789012: first pass gives 10, second weights give 3.
    expect(iinChecksumValid('123456789013'), isTrue);
    for (final input in ['900101300018', '123456789012']) {
      expect(
        completePersonalCard(changes: {PersonalCardField.iin: input})
            .issue(PersonalCardField.iin),
        CardFieldIssue.iinChecksum,
      );
    }
  });

  test('server iin_invalid shows the IIN message', () async {
    final l = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(
      admissionFailureText(
        l,
        const SubmissionFailure(400, null, true, 'iin_invalid'),
      ),
      l.studentUiInvalidIin,
    );
    expect(
      admissionFailureText(l, const SubmissionFailure(400, null, true)),
      l.admissionBadFields,
    );
  });
  test('graduation year and each phone number are validated', () {
    expect(
      completePersonalCard(changes: {PersonalCardField.graduationYear: '9999'})
          .issue(PersonalCardField.graduationYear),
      CardFieldIssue.year,
    );
    expect(
      completePersonalCard(
        changes: {PersonalCardField.phones: '+7 700 000 00 00, 12'},
      ).issue(PersonalCardField.phones),
      CardFieldIssue.phone,
    );
    expect(
      completePersonalCard(
        changes: {
          PersonalCardField.phones: '+7 700 000 00 00; +7 701 000 00 00',
        },
      ).issue(PersonalCardField.phones),
      isNull,
    );
  });
  test('mutually incompatible statuses cannot complete the card', () {
    for (final statuses in [
      <ApplicantSocialStatus>{},
      {ApplicantSocialStatus.none, ApplicantSocialStatus.orphan},
      {
        ApplicantSocialStatus.disabilityGroup1,
        ApplicantSocialStatus.disabilityGroup2,
      },
    ]) {
      final card = ApplicantPersonalCard(
        values: completePersonalCard().values,
        fatherUnknown: true,
        motherUnknown: true,
        socialStatuses: statuses,
      );
      expect(card.isComplete, isFalse);
    }
  });
  test('versioned draft round trips without losing opaque program IDs', () {
    final draft = AdmissionsDraft(
      card: completePersonalCard(),
      program: const DraftProgram(
        id: 'opaque+/=',
        courseId: 'course+/=',
        yearId: 'year+/=',
        name: 'Программа',
        code: '6B',
        languageTrack: 'Russian',
      ),
      savedAt: DateTime.utc(2026, 1, 2),
    );
    final restored = AdmissionsDraft.fromJson(
      jsonDecode(jsonEncode(draft.toJson())),
    );
    expect(restored.card.values, isEmpty);
    expect(restored.program!.id, 'opaque+/=');
    expect(restored.program!.key, draft.program!.key);
    expect(restored.savedAt, draft.savedAt);
    expect(
      () => AdmissionsDraft.fromJson({'version': 999}),
      throwsFormatException,
    );
    expect(
      AdmissionsDraft.fromJson({
        'version': 1,
        'card': {'values': []},
      }).card.values,
      isEmpty,
    );
  });
}
