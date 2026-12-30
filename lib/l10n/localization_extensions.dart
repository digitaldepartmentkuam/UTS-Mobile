import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';

/// Presentation helpers over Flutter's generated localization catalogue.
extension LocalizationContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
