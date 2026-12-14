part of '../profile_detail_screens.dart';

String? _emailOrEmpty(BuildContext context, String value) {
  final text = value.trim();
  if (text.isEmpty || _contactEmail.hasMatch(text)) return null;
  return context.l10n.studentUiInvalidEmail;
}

/// Одно поле контактов. Тело запроса — вся часть: сервер очищает то, что не передано.
_ContactRow _contactField(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? value,
  required CardField fieldKey,
  required Key editKey,
  String? emptyLabel,
  bool highlightEmpty = false,
  String? subtitle,
  String? Function(String value)? validator,
  TextInputType? keyboardType,
  TextCapitalization capitalization = TextCapitalization.none,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: value,
  emptyLabel: emptyLabel ?? context.l10n.studentUiNotSpecified,
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => _showContactFieldDialog(
          context,
          ref,
          icon: icon,
          title: title,
          subtitle: subtitle ?? context.l10n.studentUiClearValueHint,
          current: value ?? '',
          fieldKey: fieldKey,
          validator: validator,
          keyboardType: keyboardType,
          capitalization: capitalization,
        )
      : null,
);

Future<void> _showContactFieldDialog(
  BuildContext context,
  WidgetRef ref, {
  required IconData icon,
  required String title,
  required String subtitle,
  required String current,
  required CardField fieldKey,
  String? Function(String value)? validator,
  TextInputType? keyboardType,
  TextCapitalization capitalization = TextCapitalization.none,
}) => showDialog<void>(
  context: context,
  builder: (_) => _FieldEditDialog(
    icon: icon,
    title: title,
    subtitle: subtitle,
    fieldLabel: title,
    initialValue: current,
    keyboardType: keyboardType,
    capitalization: capitalization,
    validator: validator,
    onSave: (value) => _saveContactsChange(context.l10n, ref, (body) {
      final text = value.trim();
      body[fieldKey] = text.isEmpty ? null : text;
    }),
  ),
);

Future<void> _showRelativeDialog(
  BuildContext context,
  WidgetRef ref, {
  int? index,
  CardRelative? current,
}) => showDialog<void>(
  context: context,
  builder: (_) => _RelativeEditDialog(
    initialKind: current?.kind ?? 'Mother',
    initialName: current?.fullName ?? '',
    initialContact: current?.contact ?? '',
    canDelete: index != null,
    onSave: (kind, name, contact) {
      return _saveRelative(
        context.l10n,
        ref,
        index: index,
        relative: CardRelative(kind: kind, fullName: name, contact: contact),
      );
    },
    onDelete: index == null
        ? null
        : () => _saveRelative(context.l10n, ref, index: index),
  ),
);

Future<String?> _saveRelative(
  AppLocalizations l10n,
  WidgetRef ref, {
  int? index,
  CardRelative? relative,
}) async {
  final failure = await ref
      .read(personCardProvider.notifier)
      .saveRelative(
        index: index,
        relative: relative,
        accountPhone: ref.read(authStateProvider).user?.phoneNumber,
      );
  return failure == null ? null : cardFailureText(failure, l10n);
}

Future<String?> _saveContactsChange(
  AppLocalizations l10n,
  WidgetRef ref,
  void Function(CardChanges body) change,
) async {
  final card = ref.read(personCardProvider).value;
  if (card == null) return l10n.studentUiCardNotLoaded;
  final body = <CardField, Object?>{};
  change(body);
  final failure = await ref
      .read(personCardProvider.notifier)
      .saveContacts(
        body,
        accountPhone: ref.read(authStateProvider).user?.phoneNumber,
      );
  return failure == null ? null : cardFailureText(failure, l10n);
}

Future<void> _showPhoneEditDialog(
  BuildContext context,
  WidgetRef ref, {
  required String currentPhone,
}) => showDialog<void>(
  context: context,
  builder: (_) {
    final l10n = context.l10n;
    return _FieldEditDialog(
      icon: Icons.phone_outlined,
      title: l10n.studentUiEditPhone,
      subtitle: l10n.studentUiPhoneFormat,
      fieldLabel: l10n.studentUiPhoneNumber,
      initialValue: currentPhone.isEmpty ? '+7' : currentPhone,
      keyboardType: TextInputType.phone,
      validator: (value) {
        final trimmed = value.trim();
        if (!RegExp(r'^\+7\d{10}$').hasMatch(trimmed)) {
          return context.l10n.studentUiEnterPhone;
        }
        return null;
      },
      onSave: (value) async {
        final l10n = context.l10n;
        final digits = value.trim().substring(1);
        final result = await ref
            .read(authStateProvider.notifier)
            .updateProfile(AuthProfileUpdate(phoneNumber: digits));
        if (result.isSaved) {
          // Телефон анкеты — это номер аккаунта: после смены перечитываем карточку.
          if (ref.read(authStateProvider).user?.isStudent == true) {
            ref.invalidate(personCardProvider);
          }
          return null;
        }
        return switch (result.issue) {
          AuthProfileUpdateIssue.invalidPhone => l10n.studentUiInvalidPhone,
          AuthProfileUpdateIssue.timeout => l10n.studentUiTimeout,
          AuthProfileUpdateIssue.connection => l10n.studentUiConnection,
          _ => l10n.studentUiSavePhoneFailed,
        };
      },
    );
  },
);
