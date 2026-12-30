import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../../maintenance/application/maintenance_controller.dart';
import '../application/attendance_action_controller.dart';
import '../domain/attendance_models.dart';
import '../domain/attendance_location.dart';
import 'attendance_labels.dart';

typedef AttendanceLessonInfo = ({
  String? subject,
  String? dateTime,
  String? location,
});

MaterialPageRoute<void> openAttendanceCheckinScreen(
  BuildContext context,
  String sessionId, {
  AttendanceLessonInfo? lesson,
  VoidCallback? onRetry,
  bool canReplaceCode = false,
  bool replace = false,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = MaterialPageRoute<void>(
    builder: (_) => AttendanceCheckinResultScreen(
      sessionId: sessionId,
      lesson: lesson,
      onRetry: onRetry,
      canReplaceCode: canReplaceCode,
    ),
  );
  if (replace) {
    navigator.pushReplacement(route);
  } else {
    navigator.push(route);
  }
  return route;
}

class AttendanceCheckinResultScreen extends ConsumerWidget {
  const AttendanceCheckinResultScreen({
    super.key,
    required this.sessionId,
    this.lesson,
    this.onRetry,
    this.canReplaceCode = false,
  });
  final String sessionId;
  final AttendanceLessonInfo? lesson;
  final VoidCallback? onRetry;
  final bool canReplaceCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() {
      if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
    }

    ref.listen(maintenanceProvider.select((state) => state.isActive), (
      _,
      active,
    ) {
      if (active) close();
    });
    return Scaffold(
      appBar: UniversalAppBar(
        title: Text(context.l10n.attendanceCheckinTitle),
        onBack: close,
        showNotifications: false,
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: AttendanceCheckinResultView(
                    sessionId: sessionId,
                    lesson: lesson,
                    onDone: close,
                    onScanAgain: onRetry,
                    canReplaceCode: canReplaceCode,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> requestAttendanceLocation(
  BuildContext context,
  AttendanceActionController controller,
  String sessionId,
  CheckinResult? receipt,
) async {
  if (receipt?.askLocation != true || !context.mounted) return;
  await controller.sendRequestedLocation(
    sessionId,
    explain: () => context.mounted
        ? explainAttendanceLocation(context)
        : Future.value(false),
  );
}

/// Shared feedback for the full-screen QR, PIN and incoming-link flows.
class AttendanceCheckinResultView extends ConsumerStatefulWidget {
  const AttendanceCheckinResultView({
    super.key,
    required this.sessionId,
    this.lesson,
    this.onDone,
    this.onScanAgain,
    this.canReplaceCode = false,
  });

  final String sessionId;
  final AttendanceLessonInfo? lesson;
  final VoidCallback? onDone;
  final VoidCallback? onScanAgain;
  final bool canReplaceCode;

  @override
  ConsumerState<AttendanceCheckinResultView> createState() =>
      _AttendanceCheckinResultViewState();
}

class _AttendanceCheckinResultViewState
    extends ConsumerState<AttendanceCheckinResultView> {
  Timer? _retryTimer;
  DateTime? _retryAt;

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sessionId = widget.sessionId;
    final onDone = widget.onDone;
    final onScanAgain = widget.onScanAgain;
    final lesson = widget.lesson;
    final action = ref.watch(
      attendanceActionProvider.select((map) => map[sessionId]),
    );
    if (action == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final outcome = action.value;
    if (action.isLoading ||
        outcome?.verification == AttendanceVerification.checking) {
      return AppStateView.loading(
        title: action.isLoading
            ? l10n.attendanceSending
            : l10n.attendanceVerifying,
      );
    }
    if (outcome?.verification case final verification?) {
      final canRetry = verification == AttendanceVerification.retryAvailable;
      final checkFailed = verification == AttendanceVerification.checkFailed;
      return AppStateView(
        icon: Icons.help_outline,
        title: l10n.attendanceUnconfirmed,
        description: checkFailed
            ? l10n.attendanceStatusCheckFailed
            : canRetry
            ? l10n.attendanceRetryAfterCheck
            : l10n.attendanceUnconfirmedBody,
        actionLabel: sessionId.isEmpty ? null : l10n.attendanceCheckStatus,
        actionKey: const Key('attendance-check-status'),
        onAction: () =>
            ref.read(attendanceActionProvider.notifier).checkStatus(sessionId),
        details: Wrap(
          alignment: WrapAlignment.center,
          children: [
            if (canRetry && onScanAgain != null)
              TextButton(
                onPressed: () {
                  if (ref
                      .read(attendanceActionProvider.notifier)
                      .allowRetryAfterVerification(sessionId)) {
                    onScanAgain();
                  }
                },
                child: Text(l10n.retry),
              ),
            if (onDone != null)
              TextButton(onPressed: onDone, child: Text(l10n.studentUiClose)),
          ],
        ),
      );
    }
    if (action.hasError) {
      final error = action.error;
      final retryAt = error is AttendanceFailure ? error.retryAt : null;
      if (_retryAt != retryAt) {
        _retryAt = retryAt;
        _retryTimer?.cancel();
        final delay = retryAt?.difference(DateTime.now());
        if (delay != null && !delay.isNegative) {
          _retryTimer = Timer(delay, () => setState(() {}));
        }
      }
      final waiting = retryAt?.isAfter(DateTime.now()) == true;
      final canScanAgain =
          onScanAgain != null &&
          error is AttendanceFailure &&
          (error.isRetryableCheckin ||
              widget.canReplaceCode &&
                  switch (error.code) {
                    AttendanceFailureCode.stale ||
                    AttendanceFailureCode.badLink ||
                    AttendanceFailureCode.notFound ||
                    AttendanceFailureCode.wrong => true,
                    _ => false,
                  });
      return AppStateView(
        icon: Icons.error_outline,
        tone: AppStateTone.error,
        title: l10n.attendanceCheckinFailed,
        description: attendanceErrorText(error, l10n),
        actionLabel: canScanAgain
            ? l10n.retry
            : onDone == null
            ? null
            : l10n.studentUiClose,
        onAction: canScanAgain ? (waiting ? null : onScanAgain) : onDone,
        details: canScanAgain && onDone != null
            ? TextButton(onPressed: onDone, child: Text(l10n.studentUiClose))
            : null,
      );
    }

    final receipt = outcome?.receipt;
    final verified = outcome?.verified;
    if (receipt == null && verified == null) return const SizedBox.shrink();
    final status = AttendanceCheckinStatus.fromServer(
      receipt?.status ?? verified?.status,
    );
    final previous = AttendanceCheckinStatus.fromServer(
      receipt?.previousStatus,
    );
    final title = switch (receipt?.verdict) {
      CheckinVerdict.present => l10n.attendanceCheckedIn,
      final verdict? => attendanceVerdictText(verdict, l10n),
      null => l10n.attendanceVerifiedStatus,
    };
    final location = ref.watch(
      attendanceLocationProgressProvider.select((map) => map[sessionId]),
    );
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final statusColor = attendanceStatusColor(context, status);
    return AppStateView(
      icon: attendanceStatusIcon(status),
      iconColor: statusColor,
      title: title,
      details: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StudentGlassCard(
            color: dark ? colors.surfaceContainerHigh : null,
            borderColor: dark ? colors.outlineVariant : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 6,
                children: [
                  if (lesson?.subject case final subject?)
                    Text(
                      subject,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (lesson?.dateTime case final dateTime?
                      when dateTime.isNotEmpty)
                    Text(dateTime),
                  if (lesson?.location case final room?) Text(room),
                  Text(
                    attendanceStatusText(status, l10n),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (receipt?.verdict == CheckinVerdict.corrected &&
                      previous != AttendanceCheckinStatus.unknown)
                    Text(
                      l10n.attendancePreviousStatus(
                        attendanceStatusText(previous, l10n),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (location == AttendanceLocationProgress.notSaved) ...[
            const SizedBox(height: 10),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.attendanceLocationNotSaved,
                        textAlign: TextAlign.start,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (location != null || receipt?.askLocation == true) ...[
            const SizedBox(height: 10),
            Text(switch (location) {
              AttendanceLocationProgress.saved => l10n.attendanceLocationSaved,
              _ => l10n.attendanceLocationRequesting,
            }),
          ],
          if (onDone != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('attendance-result-done'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: onDone,
              child: Text(l10n.attendanceDone, textAlign: TextAlign.center),
            ),
          ],
        ],
      ),
    );
  }
}

class AttendanceStatusLabel extends StatelessWidget {
  const AttendanceStatusLabel({
    super.key,
    required this.status,
    this.stale = false,
  });

  final AttendanceCheckinStatus status;
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = attendanceStatusColor(context, status, stale: stale);
    final l10n = context.l10n;
    final label = attendanceStatusText(status, l10n);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      children: [
        ExcludeSemantics(
          child: Icon(attendanceStatusIcon(status), size: 16, color: color),
        ),
        Text(
          stale ? l10n.attendanceLastKnown(label) : label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
