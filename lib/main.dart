import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/providers/locale_provider.dart';
import 'features/maintenance/application/maintenance_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();

  final mobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  final attendanceLinks = mobile
      ? AppLinks().uriLinkStream
      : const Stream<Uri>.empty();
  await Future.wait([
    container.read(localeProvider.notifier).loadLocale(),
    container.read(maintenanceProvider.notifier).check(),
  ]);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: UtsApp(attendanceLinks: attendanceLinks),
    ),
  );
}
