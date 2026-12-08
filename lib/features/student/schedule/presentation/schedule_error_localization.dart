import 'package:flutter/widgets.dart';

import '../../../../l10n/localization_extensions.dart';
import '../domain/schedule_repository.dart';

String studentWeekError(BuildContext context, ScheduleFailure failure) {
  final status = failure.statusCode;
  final l10n = context.l10n;
  return status == null
      ? l10n.studentUiWeekLoadFailed
      : l10n.studentUiWeekHttpFailed(status);
}
