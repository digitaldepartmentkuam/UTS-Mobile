import '../domain/person_card.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';

Map<String, String> sexLabels(AppLocalizations l10n) => {
  'Male': l10n.studentUiMale,
  'Female': l10n.studentUiFemale,
};

Map<String, String> maritalLabels(AppLocalizations l10n) => {
  'Single': l10n.studentUiSingle,
  'Married': l10n.studentUiMarried,
  'Divorced': l10n.studentUiDivorced,
  'Widowed': l10n.studentUiWidowed,
};

Map<String, String> documentKindLabels(AppLocalizations l10n) => {
  'IdentityCard': l10n.studentUiIdentityCard,
  'Passport': l10n.studentUiPassport,
  'ResidencePermit': l10n.studentUiResidencePermit,
  'BirthCertificate': l10n.studentUiBirthCertificate,
  'Other': l10n.studentUiOtherDocument,
};

Map<String, String> relativeKindLabels(AppLocalizations l10n) => {
  'Mother': l10n.studentUiMother,
  'Father': l10n.studentUiFather,
  'Guardian': l10n.studentUiGuardian,
  'Spouse': l10n.studentUiSpouse,
  'Relative': l10n.studentUiRelative,
  'Other': l10n.studentUiOther,
};

Map<String, String> dormitoryLabels(AppLocalizations l10n) => {
  'NotNeeded': l10n.studentUiNotNeeded,
  'Needed': l10n.studentUiNeeded,
  'Provided': l10n.studentUiPlaceProvided,
};

Map<String, String> languageLabels(AppLocalizations l10n) => {
  'Kazakh': l10n.studentUiKazakh,
  'Russian': l10n.studentUiRussian,
};

Map<String, String> cardStateLabels(AppLocalizations l10n) => {
  'Empty': l10n.studentUiEmptyRecord,
  'Incomplete': l10n.studentUiIncompleteRecord,
  'Waiting': l10n.studentUiWaitingRecord,
  'Verified': l10n.studentUiVerifiedRecord,
};

Map<String, String> cardFieldLabels(AppLocalizations l10n) => {
  'lastNameLatin': l10n.studentUiLatinLastName,
  'firstNameLatin': l10n.studentUiLatinFirstName,
  'middleNameLatin': l10n.studentUiLatinMiddleName,
  'prevLastName': l10n.studentUiPreviousLastNameField,
  'prevFirstName': l10n.studentUiPreviousFirstNameField,
  'prevMiddleName': l10n.studentUiPreviousMiddleNameField,
  'birthDate': l10n.studentUiBirthDateField,
  'sex': l10n.studentUiSexField,
  'nationality': l10n.studentUiNationalityField,
  'citizenship': l10n.studentUiCitizenshipField,
  'maritalStatus': l10n.studentUiMaritalStatusField,
  'cameFromCountry': l10n.studentUiArrivalCountryField,
  'cameFromRegion': l10n.studentUiArrivalRegionField,
  'birthPlace': l10n.studentUiBirthplaceField,
  'regPlace': l10n.studentUiRegisteredLocality,
  'regAddress': l10n.studentUiRegisteredAddress,
  'kind': l10n.studentUiDocumentKindField,
  'number': l10n.studentUiDocumentNumberField,
  'series': l10n.studentUiSeriesField,
  'issuedOn': l10n.studentUiIssueDateField,
  'validUntil': l10n.studentUiValidityField,
  'issuer': l10n.studentUiIssuerField,
  'issuerText': l10n.studentUiIssuerField,
  'email': l10n.studentUiEmailField,
  'email2': l10n.studentUiOtherEmailField,
  'phone2': l10n.studentUiOtherPhoneField,
  'homePhone': l10n.studentUiHomePhoneField,
  'vk': 'VK',
  'facebook': 'Facebook',
  'instagram': 'Instagram',
  'telegram': 'Telegram',
  'resPlace': l10n.studentUiResidentialLocality,
  'resAddress': l10n.studentUiResidentialAddress,
  'relatives': l10n.studentUiContactPersonsField,
  'dormitoryNeed': l10n.studentUiDormitoryField,
};

String? labelOf(Map<String, String> labels, String? key) =>
    key == null ? null : (labels[key] ?? key);

extension RefItemLabel on RefItem {
  /// Название на языке интерфейса; если перевода нет — русское.
  String localizedName(String languageCode) => switch (languageCode) {
    'kk' => (nameKz?.trim().isNotEmpty ?? false) ? nameKz!.trim() : nameRu,
    'en' => (nameEn?.trim().isNotEmpty ?? false) ? nameEn!.trim() : nameRu,
    _ => nameRu,
  };
}
