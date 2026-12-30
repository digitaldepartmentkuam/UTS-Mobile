import 'package:flutter_application_1/app/app_header_actions.dart';
import 'package:flutter_application_1/app/app_login_routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

// Containers stay caller-owned so provider overrides and disposal remain explicit.
Widget localizedTestApp({
  required Widget home,
  Locale? locale,
  ProviderContainer? container,
}) {
  final app = MaterialApp(
    builder: (_, child) => AppLoginRoutes(
      child: container == null ? child! : AppHeaderActions(child: child!),
    ),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
  return container == null
      ? app
      : UncontrolledProviderScope(container: container, child: app);
}
