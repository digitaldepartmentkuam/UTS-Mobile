part of '../profile_detail_screens.dart';

const _cream = Color(0xFFF4F2ED);
const _maxRelatives = 8;
DateFormat _dateFormat(BuildContext context) =>
    DateFormat.yMd(Localizations.localeOf(context).toLanguageTag());
final _contactEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
final _latinName = RegExp(r"^[A-Za-z][A-Za-z '\-.]*$");
final _iinDigits = RegExp(r'^\d{12}$');

Map<String, String> _arrivalOptions(BuildContext context) {
  final l10n = context.l10n;
  return {'local': l10n.studentUiLocal, 'came': l10n.studentUiCame};
}

Map<String, String> _bornAbroadOptions(BuildContext context) {
  final l10n = context.l10n;
  return {'yes': l10n.studentUiYesAbroad, 'no': l10n.studentUiNo};
}

const _identityGapLeaves = {
  'lastNameLatin',
  'firstNameLatin',
  'iin',
  'birthDate',
  'sex',
  'nationality',
  'citizenship',
};

/// Подпись пробела из `missing`. Сервер присылает `personal.lastNameLatin` и `iin`.
String? _identityGapLabel(BuildContext context, String key) {
  final leaf = key.split(RegExp(r'[\[.]')).last;
  if (!_identityGapLeaves.contains(leaf)) return null;
  final personal =
      key == leaf || key.startsWith('personal.') || key.startsWith('personal[');
  if (!personal) return null;
  final l10n = context.l10n;
  if (leaf == 'iin') return l10n.studentUiIin;
  return cardFieldLabels(l10n)[leaf];
}

/// Что ещё должен указать студент, чтобы анкета ушла на утверждение.
/// Если сервер прислал `missing`, список берётся оттуда. Иначе — те же семь полей.
List<String> _personalApprovalGaps(BuildContext context, PersonCard card) {
  final fromServer = <String>[
    for (final key in card.missingFields) ?_identityGapLabel(context, key),
  ];
  if (fromServer.isNotEmpty) return fromServer;
  final personal = card.personal;
  final l10n = context.l10n;
  return [
    if ((personal.lastNameLatin ?? '').isEmpty) l10n.studentUiLatinLastName,
    if ((personal.firstNameLatin ?? '').isEmpty) l10n.studentUiLatinFirstName,
    if (!personal.hasIin) l10n.studentUiIin,
    if (personal.birthDate == null) l10n.studentUiBirthDateField,
    if ((personal.sex ?? '').isEmpty) l10n.studentUiSexField,
    if ((personal.nationality ?? '').isEmpty) l10n.studentUiNationalityField,
    if ((personal.citizenship ?? '').isEmpty) l10n.studentUiCitizenshipField,
  ];
}

String _personalNotice(BuildContext context, PersonCard card) {
  final l10n = context.l10n;
  if (!card.personalDataAvailable) {
    return l10n.studentUiPersonalUnavailable;
  }
  final verified = card.personal.verifiedAt != null || card.state == 'Verified';
  if (verified) {
    return l10n.studentUiPersonalVerified;
  }
  if (!card.can.editPersonal) {
    return l10n.studentUiPersonalLocked;
  }
  if (card.state == 'Waiting') {
    return l10n.studentUiPersonalWaiting;
  }
  final intro = l10n.studentUiPersonalIntro;
  final gaps = _personalApprovalGaps(context, card);
  if (gaps.isEmpty) return intro;
  return l10n.studentUiApprovalMissing(intro, gaps.join(', '));
}

/// Личные данные студента: он заполняет их сам, затем ждёт утверждения учебным отделом.
