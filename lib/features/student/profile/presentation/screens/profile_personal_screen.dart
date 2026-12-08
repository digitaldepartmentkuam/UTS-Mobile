part of '../profile_detail_screens.dart';

class ProfilePersonalDataScreen extends StatelessWidget {
  const ProfilePersonalDataScreen({super.key});

  @override
  Widget build(BuildContext context) => _CardScaffold(
    title: context.l10n.studentUiPersonalData,
    builder: (context, ref, card) {
      final p = card.personal;
      final names = _Names.of(context, ref);
      final verified = p.verifiedAt != null || card.state == 'Verified';
      final editable =
          card.can.editPersonal && card.personalDataAvailable && !verified;
      final l10n = context.l10n;
      return [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeaderRow(
                  icon: verified
                      ? Icons.lock_outline_rounded
                      : Icons.person_outline_rounded,
                  title: l10n.studentUiPersonalData,
                  card: card,
                ),
                const SizedBox(height: 12),
                _Notice(_personalNotice(context, card)),
                if (card.can.writeNote) ...[
                  const SizedBox(height: 8),
                  _EditButton(
                    label: l10n.studentUiReportError,
                    icon: Icons.flag_outlined,
                    onPressed: () => _showReportDialog(context),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        ..._personalFieldGroups(context, ref, card, editable, names),
        if (card.notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          _NotesCard(notes: card.notes),
        ],
      ];
    },
  );
}

List<Widget> _personalFieldGroups(
  BuildContext context,
  WidgetRef ref,
  PersonCard card,
  bool editable,
  _Names names,
) {
  final p = card.personal;
  final arrival = p.isLocal == null ? null : (p.isLocal! ? 'local' : 'came');
  final bornAbroad = p.bornAbroad == null
      ? null
      : (p.bornAbroad! ? 'yes' : 'no');
  final l10n = context.l10n;
  return [
    _ContactsGroup(
      title: l10n.studentUiLatinNames,
      rows: [
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.badge_outlined,
          title: l10n.studentUiLastName,
          value: p.lastNameLatin,
          fieldKey: CardField.lastNameLatin,
          editKey: const Key('personal-field-last-name'),
          highlightEmpty: true,
          validator: (value) => _latinOrEmpty(context, value),
          capitalization: TextCapitalization.words,
          subtitle: l10n.studentUiLatinNameHint,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.badge_outlined,
          title: l10n.studentUiFirstName,
          value: p.firstNameLatin,
          fieldKey: CardField.firstNameLatin,
          editKey: const Key('personal-field-first-name'),
          highlightEmpty: true,
          validator: (value) => _latinOrEmpty(context, value),
          capitalization: TextCapitalization.words,
          subtitle: l10n.studentUiLatinNameHint,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.badge_outlined,
          title: l10n.studentUiMiddleName,
          value: p.middleNameLatin,
          fieldKey: CardField.middleNameLatin,
          editKey: const Key('personal-field-middle-name'),
          validator: (value) => _latinOrEmpty(context, value),
          capitalization: TextCapitalization.words,
          subtitle: l10n.studentUiLatinHint,
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: l10n.studentUiPreviousNames,
      rows: [
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.history_rounded,
          title: l10n.studentUiPreviousLastName,
          value: p.prevLastName,
          fieldKey: CardField.prevLastName,
          editKey: const Key('personal-field-prev-last'),
          capitalization: TextCapitalization.words,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.history_rounded,
          title: l10n.studentUiPreviousFirstName,
          value: p.prevFirstName,
          fieldKey: CardField.prevFirstName,
          editKey: const Key('personal-field-prev-first'),
          capitalization: TextCapitalization.words,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.history_rounded,
          title: l10n.studentUiPreviousMiddleName,
          value: p.prevMiddleName,
          fieldKey: CardField.prevMiddleName,
          editKey: const Key('personal-field-prev-middle'),
          capitalization: TextCapitalization.words,
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: l10n.studentUiBasic,
      rows: [
        if (p.hasIin)
          _RevealRow(
            label: l10n.studentUiIin,
            masked: p.iinMasked,
            editKey: const Key('personal-field-iin'),
            onReveal: card.can.revealIds ? _revealer(ref, 'iin') : null,
            onEdit: editable ? () => _showIinDialog(context, ref, p) : null,
          )
        else
          _ContactRow(
            icon: Icons.pin_outlined,
            label: l10n.studentUiIin,
            value: null,
            emptyLabel: l10n.studentUiNotSpecifiedMasculine,
            highlightEmpty: true,
            editKey: const Key('personal-field-iin'),
            onEdit: editable ? () => _showIinDialog(context, ref, p) : null,
          ),
        _personalDateRow(
          context,
          ref,
          enabled: editable,
          title: l10n.studentUiBirthDate,
          value: p.birthDate,
          fieldKey: CardField.birthDate,
          editKey: const Key('personal-field-birth'),
          lastDate: DateTime.now(),
          highlightEmpty: true,
        ),
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.wc_outlined,
          title: l10n.studentUiSex,
          shown: labelOf(sexLabels(l10n), p.sex),
          current: p.sex,
          options: sexLabels(l10n),
          editKey: const Key('personal-field-sex'),
          fieldKey: CardField.sex,
          highlightEmpty: true,
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.flag_outlined,
          title: l10n.studentUiNationality,
          shown: names.text('nationality', p.nationality),
          current: p.nationality,
          kind: 'nationality',
          editKey: const Key('personal-field-nationality'),
          fieldKey: CardField.nationality,
          highlightEmpty: true,
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.public_outlined,
          title: l10n.studentUiCitizenship,
          shown: names.text('country', p.citizenship),
          current: p.citizenship,
          kind: 'country',
          editKey: const Key('personal-field-citizenship'),
          fieldKey: CardField.citizenship,
          highlightEmpty: true,
        ),
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.favorite_outline_rounded,
          title: l10n.studentUiMaritalStatus,
          shown: labelOf(maritalLabels(l10n), p.maritalStatus),
          current: p.maritalStatus,
          options: maritalLabels(l10n),
          editKey: const Key('personal-field-marital'),
          fieldKey: CardField.maritalStatus,
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: l10n.studentUiArrivalBirthplace,
      rows: [
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.home_work_outlined,
          title: l10n.studentUiArrivalFrom,
          shown: arrival == null ? null : _arrivalOptions(context)[arrival],
          current: arrival,
          options: _arrivalOptions(context),
          editKey: const Key('personal-field-arrival'),
          apply: (body, value) {
            final local = value == null ? null : value == 'local';
            body[CardField.isLocal] = local;
          },
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.public_outlined,
          title: l10n.studentUiArrivalCountry,
          shown: names.text('country', p.cameFromCountry),
          current: p.cameFromCountry,
          kind: 'country',
          editKey: const Key('personal-field-from-country'),
          fieldKey: CardField.cameFromCountry,
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.map_outlined,
          title: l10n.studentUiArrivalRegion,
          shown: names.text('region', p.cameFromRegion),
          current: p.cameFromRegion,
          kind: 'region',
          editKey: const Key('personal-field-from-region'),
          fieldKey: CardField.cameFromRegion,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.place_outlined,
          title: l10n.studentUiBirthplace,
          value: p.birthPlace,
          fieldKey: CardField.birthPlace,
          editKey: const Key('personal-field-birth-place'),
          capitalization: TextCapitalization.sentences,
        ),
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.flight_takeoff_outlined,
          title: l10n.studentUiBornAbroad,
          shown: bornAbroad == null
              ? null
              : _bornAbroadOptions(context)[bornAbroad],
          current: bornAbroad,
          options: _bornAbroadOptions(context),
          editKey: const Key('personal-field-born-abroad'),
          apply: (body, value) => body[CardField.bornAbroad] = value == null
              ? null
              : value == 'yes',
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: l10n.studentUiRegistration,
      rows: [
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.location_city_outlined,
          title: l10n.studentUiLocality,
          value: p.regPlace,
          fieldKey: CardField.regPlace,
          editKey: const Key('personal-field-reg-place'),
          capitalization: TextCapitalization.sentences,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.signpost_outlined,
          title: l10n.studentUiAddress,
          value: p.regAddress,
          fieldKey: CardField.regAddress,
          editKey: const Key('personal-field-reg-address'),
          capitalization: TextCapitalization.sentences,
        ),
      ],
    ),
  ];
}

String? _latinOrEmpty(BuildContext context, String value) {
  final text = value.trim();
  if (text.isEmpty || _latinName.hasMatch(text)) return null;
  return context.l10n.studentUiLatinOnly;
}
