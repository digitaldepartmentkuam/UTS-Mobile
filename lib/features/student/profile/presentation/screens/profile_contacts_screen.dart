part of '../profile_detail_screens.dart';

class ProfileContactsScreen extends ConsumerWidget {
  const ProfileContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).user;
    if (user?.isApplicant == true) {
      final l10n = context.l10n;
      final phone = displayPhone(user?.phoneNumber);
      return _ProfileDetailScaffold(
        title: l10n.studentUiContacts,
        children: [
          _ContactsGroup(
            title: l10n.studentUiPrimaryContacts,
            rows: [
              _ContactRow(
                icon: Icons.phone_outlined,
                label: l10n.studentUiPhone,
                value: phone,
                emptyLabel: l10n.studentUiUnspecified,
                editKey: const Key('contact-account-phone'),
                onEdit: () =>
                    _showPhoneEditDialog(context, ref, currentPhone: phone),
              ),
              _ContactRow(
                icon: Icons.mail_outline_rounded,
                label: l10n.studentUiEmail,
                value: user?.email,
                emptyLabel: l10n.studentUiUnspecified,
              ),
            ],
          ),
        ],
      );
    }
    if (user?.isStudent != true) {
      return _ProfileDetailScaffold(
        title: context.l10n.studentUiContacts,
        children: const [],
      );
    }
    return _CardScaffold(
      title: context.l10n.studentUiContacts,
      builder: (context, ref, card) {
        final c = card.contacts;
        final user = ref.watch(authStateProvider).user;
        final phone = displayPhone(c.phone ?? user?.phoneNumber);
        final canEdit = card.can.editContacts;
        final l10n = context.l10n;
        return [
          _ContactsGroup(
            title: l10n.studentUiPrimaryContacts,
            rows: [
              _ContactRow(
                icon: Icons.phone_outlined,
                label: l10n.studentUiPhone,
                value: phone.isEmpty ? null : phone,
                onEdit: user == null
                    ? null
                    : () => _showPhoneEditDialog(
                        context,
                        ref,
                        currentPhone: phone,
                      ),
              ),
              _contactField(
                context,
                ref,
                enabled: canEdit,
                icon: Icons.mail_outline_rounded,
                title: l10n.studentUiEmail,
                value: c.email,
                fieldKey: CardField.email,
                editKey: const Key('contact-field-email'),
                emptyLabel: l10n.studentUiNotFilled,
                highlightEmpty: true,
                keyboardType: TextInputType.emailAddress,
                validator: (value) => _emailOrEmpty(context, value),
              ),
              _contactField(
                context,
                ref,
                enabled: canEdit,
                icon: Icons.alternate_email_rounded,
                title: l10n.studentUiAdditionalEmail,
                value: c.email2,
                fieldKey: CardField.email2,
                editKey: const Key('contact-field-email2'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) => _emailOrEmpty(context, value),
              ),
              _contactField(
                context,
                ref,
                enabled: canEdit,
                icon: Icons.phone_outlined,
                title: l10n.studentUiAdditionalPhone,
                value: c.phone2,
                fieldKey: CardField.phone2,
                editKey: const Key('contact-field-phone2'),
                keyboardType: TextInputType.phone,
                subtitle: l10n.studentUiAdditionalPhoneHint,
              ),
              _contactField(
                context,
                ref,
                enabled: canEdit,
                icon: Icons.home_outlined,
                title: l10n.studentUiHomePhone,
                value: c.homePhone,
                fieldKey: CardField.homePhone,
                editKey: const Key('contact-field-home-phone'),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ContactsGroup(
            title: l10n.studentUiResidence,
            rows: [
              _contactField(
                context,
                ref,
                enabled: canEdit,
                icon: Icons.location_city_outlined,
                title: l10n.studentUiLocality,
                value: c.resPlace,
                fieldKey: CardField.resPlace,
                editKey: const Key('contact-field-res-place'),
                capitalization: TextCapitalization.sentences,
              ),
              _contactField(
                context,
                ref,
                enabled: canEdit,
                icon: Icons.signpost_outlined,
                title: l10n.studentUiAddress,
                value: c.resAddress,
                fieldKey: CardField.resAddress,
                editKey: const Key('contact-field-res-address'),
                capitalization: TextCapitalization.sentences,
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ContactsGroup(
            title: l10n.studentUiSocialNetworks,
            rows: [
              for (final network in const [
                (CardField.vk, 'VK', Key('contact-field-vk')),
                (CardField.facebook, 'Facebook', Key('contact-field-facebook')),
                (
                  CardField.instagram,
                  'Instagram',
                  Key('contact-field-instagram'),
                ),
                (CardField.telegram, 'Telegram', Key('contact-field-telegram')),
              ])
                _contactField(
                  context,
                  ref,
                  enabled: canEdit,
                  icon: Icons.link_rounded,
                  title: network.$2,
                  value: switch (network.$1) {
                    CardField.vk => c.vk,
                    CardField.facebook => c.facebook,
                    CardField.instagram => c.instagram,
                    _ => c.telegram,
                  },
                  fieldKey: network.$1,
                  editKey: network.$3,
                  subtitle: l10n.studentUiSocialHint,
                ),
            ],
          ),
          const SizedBox(height: 18),
          _ContactsGroup(
            title: l10n.studentUiContactPersons,
            rows: [
              if (c.relatives.isEmpty)
                Text(
                  l10n.studentUiNoContactPersons,
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                )
              else
                for (var i = 0; i < c.relatives.length; i++)
                  _ContactRow(
                    icon: Icons.person_outline_rounded,
                    label:
                        labelOf(
                          relativeKindLabels(l10n),
                          c.relatives[i].kind,
                        ) ??
                        '',
                    value: _joinParts([
                      c.relatives[i].fullName,
                      c.relatives[i].contact,
                    ], sep: ' · '),
                    editKey: Key('contact-relative-$i'),
                    onEdit: canEdit
                        ? () => _showRelativeDialog(
                            context,
                            ref,
                            index: i,
                            current: c.relatives[i],
                          )
                        : null,
                  ),
            ],
            footer: !canEdit
                ? null
                : c.relatives.length >= _maxRelatives
                ? Text(
                    l10n.studentUiContactLimit,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  )
                : _EditButton(
                    label: l10n.studentUiAddContactPerson,
                    icon: Icons.person_add_alt_1_outlined,
                    onPressed: () => _showRelativeDialog(context, ref),
                  ),
          ),
        ];
      },
    );
  }
}

class _ContactsGroup extends StatelessWidget {
  const _ContactsGroup({required this.title, required this.rows, this.footer});

  final String title;
  final List<Widget> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SectionLabel(title),
      StudentGlassCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._withDividers(rows),
              if (footer != null) ...[
                if (rows.isNotEmpty) const SizedBox(height: 12),
                footer!,
              ],
            ],
          ),
        ),
      ),
    ],
  );
}

/// Сведения об учёбе: программа, степень и группа ведутся учебным отделом; общежитие — студентом.
