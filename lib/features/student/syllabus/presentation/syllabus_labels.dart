import 'package:flutter/widgets.dart';

import '../../../../l10n/localization_extensions.dart';

String? syllabusLanguageLabel(BuildContext context, int? code) {
  final l10n = context.l10n;
  return switch (code) {
    0 => l10n.studentUiKazakh,
    1 => l10n.studentUiRussian,
    2 => l10n.studentUiEnglish,
    _ => null,
  };
}
