import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

// Containers stay caller-owned so provider overrides and disposal remain explicit.
Widget localizedTestApp({
  required Widget home,
  Locale? locale,
  ProviderContainer? container,
}) {
  final app = MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
  return container == null
      ? app
      : UncontrolledProviderScope(container: container, child: app);
}
