import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/api_providers.dart';
import '../features/admissions/application/application/admissions_draft_providers.dart';
import '../features/notifications/application/push_controller.dart';

/// Starts guest push only after the submission has been persisted.
final submitAdmissionsApplicationProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    final sessions = ref.read(sessionCoordinatorProvider);
    final generation = sessions.generation;
    await ref.read(admissionsDraftProvider.notifier).submit();
    if (ref.mounted && sessions.isCurrent(generation)) {
      unawaited(ref.read(pushControllerProvider.notifier).startGuest());
    }
  },
);
