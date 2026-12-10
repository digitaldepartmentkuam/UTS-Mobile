import 'package:flutter/material.dart';

import '../../../../l10n/localization_extensions.dart';
import '../application/attendance_action_controller.dart';
import '../domain/attendance_models.dart';
import 'attendance_labels.dart';

void showAttendanceQrError(BuildContext context, Object? error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(attendanceErrorText(error, context.l10n))),
  );
}

Future<void> showAttendanceQrSuccess(
  BuildContext context,
  AttendanceActionController controller,
  String sessionId,
  CheckinResult result,
) async {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(attendanceVerdictText(result.verdict, context.l10n)),
    ),
  );
  if (result.askLocation) {
    await controller.sendRequestedLocation(
      sessionId,
      explain: () => context.mounted
          ? explainAttendanceLocation(context)
          : Future.value(false),
    );
  }
}
