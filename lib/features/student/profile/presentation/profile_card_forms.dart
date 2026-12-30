import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart';
import '../domain/person_card_failure.dart';
import '../../../../l10n/app_localizations.dart';
import 'profile_labels.dart';

/// Код языка для подписей справочников.
String cardLanguageCode(BuildContext context, WidgetRef ref) =>
    ref.watch(localeProvider)?.languageCode ??
    Localizations.localeOf(context).languageCode;

/// Formats known profile errors using the selected app locale.
String cardFailureText(PersonCardFailure failure, AppLocalizations l10n) =>
    switch (failure.type) {
      PersonCardFailureType.tooManyRelatives => l10n.studentUiMaxContacts(8),
      PersonCardFailureType.relativeChanged => l10n.studentUiContactChanged,
      PersonCardFailureType.locked => l10n.studentUiPersonalVerified,
      PersonCardFailureType.iinInvalid => l10n.studentUiInvalidIin,
      PersonCardFailureType.iinMismatch => l10n.studentUiIinMismatch,
      PersonCardFailureType.iinTaken => l10n.studentUiIinTaken,
      PersonCardFailureType.invalid =>
        failure.fields.isEmpty
            ? l10n.studentUiCheckFields
            : l10n.studentUiInvalidFields(
                failure.fields.keys
                    .map(
                      (key) =>
                          cardFieldLabels(l10n)[key
                              .split(RegExp(r'[\[.]'))
                              .first] ??
                          key,
                    )
                    .toSet()
                    .join(', '),
              ),
      PersonCardFailureType.tooManyNotes => l10n.studentUiTooManyNotes,
      PersonCardFailureType.dataKeyUnavailable =>
        l10n.studentUiPersonalUnavailable,
      PersonCardFailureType.forbidden => l10n.studentUiActionForbidden,
      PersonCardFailureType.unauthorized => l10n.profileSessionEnded,
      PersonCardFailureType.timeout => l10n.profileUpdateTimeout,
      PersonCardFailureType.connection => l10n.profileUpdateConnection,
      _ => l10n.studentUiSaveFailed,
    };
