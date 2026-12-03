import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../domain/attendance_models.dart';

String attendanceVerdictText(CheckinVerdict verdict, AppLocalizations l10n) => switch (verdict) {
  CheckinVerdict.present => l10n.attendancePresent,
  CheckinVerdict.late => l10n.attendanceLate,
  CheckinVerdict.already => l10n.attendanceAlready,
  CheckinVerdict.alreadyTeacher => l10n.attendanceAlreadyTeacher,
  CheckinVerdict.corrected => l10n.attendanceCorrected,
  CheckinVerdict.unknown => l10n.attendanceGeneralError,
};

String attendanceErrorText(Object? error, AppLocalizations l10n) {
  if (error is! AttendanceFailure) return l10n.attendanceGeneralError;
  final text = switch (error.serverCode) {
    'device_unavailable' => l10n.attendanceDeviceUnavailable,
    'shared_phone' => l10n.attendanceSharedPhone,
    'stale' => l10n.attendanceStaleQr,
    'bad_link' => l10n.attendanceInvalidQr,
    'bad_id' => l10n.attendanceBadRequest,
    'signin' => l10n.attendanceUnauthorized,
    'not_found' => l10n.attendanceNotFound,
    'not_open' || 'notyet' => l10n.attendanceCodeNotYet,
    'over' || 'closed' => l10n.attendanceCodeClosed,
    'off' => l10n.attendanceCodeOff,
    'not_student' => l10n.attendanceNotStudent,
    'not_in_list' => l10n.attendanceNotInList,
    'digits' => l10n.attendancePinDigits,
    'wrong' => l10n.attendancePinWrong,
    'locked' => l10n.attendancePinLocked,
    'maintenance' => l10n.attendanceMaintenance,
    'not_for_app' => l10n.attendanceNotForApp,
    // Unknown machine codes must not be inferred from English server messages.
    final String _ => l10n.attendanceGeneralError,
    null => switch (error.statusCode) {
      401 => l10n.attendanceUnauthorized,
      403 => l10n.attendanceForbidden,
      429 => l10n.attendanceRateLimited,
      != null && >= 500 => l10n.attendanceServerError,
      null => l10n.attendanceNetworkError,
      _ => l10n.attendanceGeneralError,
    },
  };
  return [text,
    if (error.opensAt != null) l10n.attendanceOpensAt(error.opensAt!),
    if (error.closesAt != null) l10n.attendanceClosesAt(error.closesAt!),
    if (error.minutes != null && error.minutes! >= 0) l10n.attendanceWaitMinutes(error.minutes!),
    if (error.left != null && error.left! >= 0) l10n.attendanceAttemptsLeft(error.left!),
  ].join(' ');
}

Future<bool> explainAttendanceLocation(BuildContext context) async {
  final l10n = context.l10n;
  return await showDialog<bool>(context: context, builder: (context) => AlertDialog(
    title: Text(l10n.attendanceLocationTitle),
    content: Text(l10n.attendanceLocationExplanation),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.attendanceLocationDecline)),
      FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.attendanceLocationAllow)),
    ],
  )) ?? false;
}
