part of '../profile_detail_screens.dart';

_ContactRow _personalTextRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? value,
  required CardField fieldKey,
  required Key editKey,
  String? subtitle,
  String? Function(String value)? validator,
  TextCapitalization capitalization = TextCapitalization.none,
  bool highlightEmpty = false,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: value,
  emptyLabel: context.l10n.studentUiNotFilled,
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => showDialog<void>(
          context: context,
          builder: (_) => _FieldEditDialog(
            icon: icon,
            title: title,
            subtitle: subtitle ?? context.l10n.studentUiClearValueHint,
            fieldLabel: title,
            initialValue: value ?? '',
            capitalization: capitalization,
            validator: validator,
            onSave: (text) => _savePersonalChange(context.l10n, ref, (body) {
              final trimmed = text.trim();
              body[fieldKey] = trimmed.isEmpty ? null : trimmed;
            }),
          ),
        )
      : null,
);

_ContactRow _personalDateRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required String title,
  required DateTime? value,
  required CardField fieldKey,
  required Key editKey,
  required DateTime lastDate,
  bool highlightEmpty = false,
}) => _ContactRow(
  icon: Icons.calendar_today_outlined,
  label: title,
  value: _formatDate(context, value),
  emptyLabel: context.l10n.studentUiNotFilled,
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => _showPersonalDateDialog(
          context,
          title: title,
          value: value,
          lastDate: lastDate,
          onSave: (date) => _savePersonalChange(context.l10n, ref, (body) {
            body[fieldKey] = date;
          }),
        )
      : null,
);

_ContactRow _personalChoiceRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? shown,
  required String? current,
  required Map<String, String> options,
  required Key editKey,
  CardField? fieldKey,
  void Function(CardChanges body, String? value)? apply,
  Future<String?> Function(
    WidgetRef ref,
    void Function(CardChanges body) change,
  )?
  save,
  bool highlightEmpty = false,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: shown,
  emptyLabel: context.l10n.studentUiNotSpecified,
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => _showPersonalChoiceDialog(
          context,
          title: title,
          current: current,
          options: options,
          onSave: (value) =>
              (save ??
              ((ref, change) =>
                  _savePersonalChange(context.l10n, ref, change)))(ref, (body) {
                if (apply != null) {
                  apply(body, value);
                } else if (fieldKey != null) {
                  body[fieldKey] = value;
                }
              }),
        )
      : null,
);

_ContactRow _personalListRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? shown,
  required String? current,
  required String kind,
  required CardField fieldKey,
  required Key editKey,
  bool highlightEmpty = false,
  Future<String?> Function(
    WidgetRef ref,
    void Function(CardChanges body) change,
  )?
  save,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: shown,
  emptyLabel: context.l10n.studentUiNotSpecified,
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () async {
          final options = await _refOptions(context, ref, kind);
          if (!context.mounted || options == null) return;
          if (options.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.studentUiNoReferenceValues)),
            );
            return;
          }
          await _showPersonalChoiceDialog(
            context,
            title: title,
            current: current,
            options: options,
            onSave: (value) =>
                (save ??
                ((ref, change) => _savePersonalChange(
                  context.l10n,
                  ref,
                  change,
                )))(ref, (body) {
                  body[fieldKey] = value;
                }),
          );
        }
      : null,
);

/// `null`, если справочник не загрузился: окно выбора тогда не открывается,
/// чтобы пункт «Не указано» не стёр уже сохранённое значение.
Future<Map<String, String>?> _refOptions(
  BuildContext context,
  WidgetRef ref,
  String kind,
) async {
  try {
    final language = Localizations.localeOf(context).languageCode;
    // A failed dictionary is asked for again on every tap.
    if (ref.read(cardListsProvider).hasError) ref.invalidate(cardListsProvider);
    final lists = await ref.read(cardListsProvider.future);
    return {
      for (final item in lists[kind] ?? const <RefItem>[])
        if (item.isActive) item.code: item.localizedName(language),
    };
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.studentUiReferenceLoadFailed)),
      );
    }
    return null;
  }
}

_ContactRow _documentTextRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required String title,
  required String? value,
  required CardField fieldKey,
  required Key editKey,
  TextCapitalization capitalization = TextCapitalization.none,
}) => _ContactRow(
  icon: Icons.badge_outlined,
  label: title,
  value: value,
  emptyLabel: context.l10n.studentUiNotFilled,
  editKey: editKey,
  onEdit: enabled
      ? () => showDialog<void>(
          context: context,
          builder: (_) => _FieldEditDialog(
            icon: Icons.badge_outlined,
            title: title,
            subtitle: context.l10n.studentUiClearValueHint,
            fieldLabel: title,
            initialValue: value ?? '',
            capitalization: capitalization,
            onSave: (text) => _saveDocumentChange(context.l10n, ref, (body) {
              final trimmed = text.trim();
              body[fieldKey] = trimmed.isEmpty ? null : trimmed;
            }),
          ),
        )
      : null,
);

_ContactRow _documentDateRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required String title,
  required DateTime? value,
  required CardField fieldKey,
  required Key editKey,
  required DateTime lastDate,
}) => _ContactRow(
  icon: Icons.calendar_today_outlined,
  label: title,
  value: _formatDate(context, value),
  emptyLabel: context.l10n.studentUiNotFilled,
  editKey: editKey,
  onEdit: enabled
      ? () => _showPersonalDateDialog(
          context,
          title: title,
          value: value,
          lastDate: lastDate,
          onSave: (date) => _saveDocumentChange(context.l10n, ref, (body) {
            body[fieldKey] = date;
          }),
        )
      : null,
);

Future<void> _showDocumentNumberDialog(
  BuildContext context,
  WidgetRef ref,
  CardDocument document,
) => showDialog<void>(
  context: context,
  builder: (_) {
    final l10n = context.l10n;
    return _MaskedValueDialog(
      title: l10n.studentUiDocumentNumber,
      subtitle: document.hasNumber
          ? l10n.studentUiExistingNumber(
              document.numberMasked ?? l10n.studentUiNumber,
            )
          : l10n.studentUiNumberEmptyHint,
      hasValue: document.hasNumber,
      clearLabel: l10n.studentUiDeleteNumber,
      onSave: (number, clear) => _saveDocumentChange(context.l10n, ref, (body) {
        body[CardField.number] = clear ? null : number;
        body[CardField.clearNumber] = clear;
      }),
    );
  },
);

Future<String?> _saveDocumentChange(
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
      .saveDocument(body);
  return failure == null ? null : cardFailureText(failure, l10n);
}

Future<String?> _savePersonalChange(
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
      .savePersonal(body);
  return failure == null ? null : cardFailureText(failure, l10n);
}

Future<void> _showPersonalChoiceDialog(
  BuildContext context, {
  required String title,
  required String? current,
  required Map<String, String> options,
  required Future<String?> Function(String? value) onSave,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ChoiceEditDialog(
    title: title,
    current: current,
    options: options,
    onSave: onSave,
  ),
);

Future<void> _showPersonalDateDialog(
  BuildContext context, {
  required String title,
  required DateTime? value,
  required DateTime lastDate,
  required Future<String?> Function(DateTime? value) onSave,
}) => showDialog<void>(
  context: context,
  builder: (_) => _DateEditDialog(
    title: title,
    value: value,
    lastDate: lastDate,
    onSave: onSave,
  ),
);

Future<void> _showIinDialog(
  BuildContext context,
  WidgetRef ref,
  CardPersonal personal,
) => showDialog<void>(
  context: context,
  builder: (_) => _IinEditDialog(
    hasIin: personal.hasIin,
    masked: personal.iinMasked,
    onSave: (iin, clear) => _savePersonalChange(context.l10n, ref, (body) {
      body[CardField.iin] = clear ? null : iin;
      body[CardField.clearIin] = clear;
    }),
  ),
);

/// Документ, удостоверяющий личность. Каждое поле сохраняется отдельно.
