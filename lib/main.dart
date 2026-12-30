import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_startup.dart';
import 'app/environment_guard.dart';
import 'core/providers/locale_provider.dart';
import 'features/admissions/application/application/admissions_draft_providers.dart';
import 'features/app_update/application/app_update_controller.dart';
import 'features/maintenance/application/maintenance_controller.dart';
import 'features/notifications/application/push_controller.dart';
import 'features/notifications/data/firebase_push_gateway.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final pushGateway = FirebasePushGateway();
  final container = ProviderContainer(
    overrides: [pushGatewayProvider.overrideWithValue(pushGateway)],
  );
  final environment = EnvironmentGuard(
    resetPush: pushGateway.resetForEnvironmentChange,
  );

  final mobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  final attendanceLinks = mobile
      ? AppLinks().uriLinkStream
      : const Stream<Uri>.empty();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: AppStartup(
        prepare: () async {
          await container.read(localeProvider.notifier).loadLocale();
          await environment.prepare();
          // A damaged guest record must not block access to the rest of the app.
          unawaited(
            container
                .read(admissionsDraftRepositoryProvider)
                .read()
                .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
          );
          await Future.wait([
            container.read(maintenanceProvider.notifier).check(),
            container.read(appUpdateProvider.notifier).check(force: true),
          ]);
        },
        child: UtsApp(attendanceLinks: attendanceLinks),
      ),
    ),
  );
}
