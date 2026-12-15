import '../../../../l10n/app_localizations.dart';
import '../domain/admissions_draft.dart';

String personalCardFieldLabel(AppLocalizations l, PersonalCardField field) =>
    switch (field) {
      PersonalCardField.lastName => l.admissionDraftLastName,
      PersonalCardField.firstName => l.admissionDraftFirstName,
      PersonalCardField.middleName => l.admissionDraftMiddleName,
      PersonalCardField.gender => l.admissionDraftGender,
      PersonalCardField.birthDate => l.admissionDraftBirthDate,
      PersonalCardField.nationality => l.admissionDraftNationality,
      PersonalCardField.citizenship => l.admissionDraftCitizenship,
      PersonalCardField.identityNumber => l.admissionDraftIdentityNumber,
      PersonalCardField.identityIssuer => l.admissionDraftIdentityIssuer,
      PersonalCardField.identityIssuedOn => l.admissionDraftIdentityDate,
      PersonalCardField.iin => l.admissionDraftIin,
      PersonalCardField.institution => l.admissionDraftInstitution,
      PersonalCardField.graduationYear => l.admissionDraftGraduationYear,
      PersonalCardField.studyLanguage => l.admissionDraftStudyLanguage,
      PersonalCardField.registeredAddress => l.admissionDraftAddress,
      PersonalCardField.phones => l.admissionDraftPhones,
      PersonalCardField.fatherName ||
      PersonalCardField.motherName => l.admissionDraftParentName,
      PersonalCardField.fatherWork ||
      PersonalCardField.motherWork => l.admissionDraftParentWork,
      PersonalCardField.fatherAddress ||
      PersonalCardField.motherAddress => l.admissionDraftParentAddress,
    };

String personalCardSocialLabel(
  AppLocalizations l,
  ApplicantSocialStatus status,
) => switch (status) {
  ApplicantSocialStatus.none => l.admissionDraftSocialNone,
  ApplicantSocialStatus.orphan => l.admissionDraftSocialOrphan,
  ApplicantSocialStatus.childhoodDisability =>
    l.admissionDraftSocialChildDisability,
  ApplicantSocialStatus.disabilityGroup1 => l.admissionDraftSocialGroup1,
  ApplicantSocialStatus.disabilityGroup2 => l.admissionDraftSocialGroup2,
  ApplicantSocialStatus.largeFamily => l.admissionDraftSocialLargeFamily,
};
