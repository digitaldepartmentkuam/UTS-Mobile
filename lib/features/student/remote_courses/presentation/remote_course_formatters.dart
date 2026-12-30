import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../domain/remote_course.dart';
import '../domain/remote_course_failure.dart';

String remoteDate(BuildContext context, String value) {
  final match = RegExp(r'^(\d{4}-\d{2}-\d{2})(?: (\d{2}:\d{2}))?$')
      .firstMatch(value);
  if (match == null) return value;
  final date = localizedDate(context, match[1]) ?? value;
  return match[2] == null
      ? date
      : '$date · ${localizedTime(context, match[2]!)}';
}

String remoteStatus(BuildContext context, AssignmentStatus status) {
  final l = context.l10n;
  return switch (status) {
    AssignmentStatus.assigned => l.remoteAssigned,
    AssignmentStatus.submitted => l.remoteSubmitted,
    AssignmentStatus.returnedForRevision => l.remoteReturned,
    AssignmentStatus.passedAwaitingStudent => l.remoteAwaiting,
    AssignmentStatus.accepted => l.remoteAccepted,
    AssignmentStatus.superseded => l.remoteSuperseded,
    AssignmentStatus.cancelled => l.remoteCancelled,
    AssignmentStatus.unknown => l.remoteUnknownStatus,
  };
}

IconData remoteStatusIcon(AssignmentStatus status) => switch (status) {
  AssignmentStatus.assigned => Icons.assignment_outlined,
  AssignmentStatus.submitted => Icons.schedule_outlined,
  AssignmentStatus.returnedForRevision => Icons.edit_note_outlined,
  AssignmentStatus.passedAwaitingStudent => Icons.fact_check_outlined,
  AssignmentStatus.accepted => Icons.check_circle_outline,
  AssignmentStatus.cancelled ||
  AssignmentStatus.superseded => Icons.block_outlined,
  AssignmentStatus.unknown => Icons.help_outline,
};

Color remoteAccent(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColors.primaryContainer
    : AppColors.primary;

Color remoteStatusColor(
  BuildContext context,
  AssignmentStatus status, {
  bool overdue = false,
  bool opened = true,
}) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  if (!opened) return theme.colorScheme.onSurfaceVariant;
  if (overdue) return dark ? theme.colorScheme.error : AppColors.error;
  return switch (status) {
    AssignmentStatus.accepted || AssignmentStatus.passedAwaitingStudent =>
      dark ? AppColors.successContainer : AppColors.success,
    AssignmentStatus.returnedForRevision =>
      dark ? AppColors.warningContainer : AppColors.warningText,
    AssignmentStatus.assigned ||
    AssignmentStatus.submitted => remoteAccent(context),
    _ => theme.colorScheme.onSurfaceVariant,
  };
}

String remoteFailureText(BuildContext context, Object? error) {
  final l = context.l10n;
  final kind = error is RemoteFailure ? error.kind : error;
  return switch (kind) {
    RemoteFailureKind.unavailable => l.remoteUnavailable,
    RemoteFailureKind.unauthorized => l.remoteUnauthorized,
    RemoteFailureKind.forbidden => l.remoteForbidden,
    RemoteFailureKind.notFound => l.remoteNotFound,
    RemoteFailureKind.invalid => l.remoteInvalid,
    RemoteFailureKind.tooLarge => l.remoteTooLarge,
    RemoteFailureKind.maintenance => l.remoteMaintenance,
    RemoteFailureKind.network => l.remoteNetwork,
    RemoteFailureKind.cancelled => l.studentUiRequestCancelled,
    RemoteFailureKind.storage => l.remoteStorage,
    RemoteFailureKind.incomplete => l.remoteIncomplete,
    _ => l.remoteError,
  };
}

String remoteFormatName(BuildContext context, WorkTextFormat format) {
  final l = context.l10n;
  return switch (format) {
    WorkTextFormat.math => l.remoteMath,
    WorkTextFormat.chemistry => l.remoteChemistry,
    WorkTextFormat.physics => l.remotePhysics,
    WorkTextFormat.code => l.remoteCode,
    _ => l.remotePlain,
  };
}

String remoteFileSize(BuildContext context, int bytes) {
  final mb = bytes / (1024 * 1024);
  if (bytes > 0 && mb < 0.01) {
    return context.l10n.remoteFileSize('< ${localizedNumber(context, 0.01)}');
  }
  return context.l10n.remoteFileSize(
    localizedNumber(context, (mb * 100).round() / 100),
  );
}
