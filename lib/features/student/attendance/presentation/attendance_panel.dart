import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/platform/web_support.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../schedule/application/schedule_controller.dart';
import '../application/attendance_action_controller.dart';
import '../domain/attendance_models.dart';
import 'attendance_checkin_result.dart';

class AttendancePanel extends ConsumerStatefulWidget {
  const AttendancePanel({
    super.key,
    required this.sessionId,
    this.startsAt,
    this.lesson,
  });
  final String sessionId;
  final DateTime? startsAt;
  final AttendanceLessonInfo? lesson;
  @override
  ConsumerState<AttendancePanel> createState() => _AttendancePanelState();
}

class _AttendancePanelState extends ConsumerState<AttendancePanel> {
  final _pin = TextEditingController();
  bool _hasResultRoute = false;
  Timer? _lessonStartTimer;

  @override
  void initState() {
    super.initState();
    _scheduleLessonStart();
  }

  @override
  void didUpdateWidget(covariant AttendancePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionId != widget.sessionId) {
      _pin.clear();
    }
    if (widget.startsAt != oldWidget.startsAt) _scheduleLessonStart();
  }

  void _scheduleLessonStart() {
    _lessonStartTimer?.cancel();
    final remaining = widget.startsAt?.difference(
      ref.read(scheduleNowProvider)(),
    );
    if (remaining != null && remaining > Duration.zero) {
      _lessonStartTimer = Timer(remaining, () => setState(() {}));
    }
  }

  @override
  void dispose() {
    _lessonStartTimer?.cancel();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submitPin({bool verifyOnly = false}) async {
    final code = _pin.text;
    if (_hasResultRoute || (!verifyOnly && !isValidAttendancePin(code))) return;
    _hasResultRoute = true;
    final sessionId = widget.sessionId;
    FocusScope.of(context).unfocus();
    final controller = ref.read(attendanceActionProvider.notifier);
    final locationContext = Navigator.of(
      context,
      rootNavigator: true,
    ).overlay!.context;
    final request = verifyOnly ? null : controller.submitPin(sessionId, code);
    late final MaterialPageRoute<void> route;
    route = openAttendanceCheckinScreen(
      context,
      sessionId,
      lesson: widget.lesson,
      canReplaceCode: true,
      onRetry: () => route.navigator?.pop(),
    );
    try {
      if (request != null) {
        final result = await request;
        if (mounted && widget.sessionId == sessionId) {
          final failure = ref.read(attendanceActionProvider)[sessionId]?.error;
          if (result != null ||
              failure is AttendanceFailure &&
                  failure.code == AttendanceFailureCode.wrong) {
            _pin.clear();
          }
        }
        if (route.isCurrent && locationContext.mounted) {
          await requestAttendanceLocation(
            locationContext,
            controller,
            sessionId,
            result,
          );
        }
      }
      await route.completed;
      if (mounted && widget.sessionId == sessionId) {
        controller.dismissResult(sessionId);
      }
    } finally {
      _hasResultRoute = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = dark
        ? Color.lerp(AppColors.primary, theme.colorScheme.onSurface, .60)!
        : AppColors.primary;
    final secondary = dark
        ? theme.colorScheme.onSurfaceVariant
        : AppColors.textMuted;
    final isUpcoming =
        widget.startsAt?.isAfter(ref.watch(scheduleNowProvider)()) ?? false;
    final status = ref.watch(attendanceStatusProvider(widget.sessionId));
    final latestAction = ref.watch(
      attendanceActionProvider.select((map) => map[widget.sessionId]),
    );
    final confirmed = ref.watch(
      confirmedAttendanceProvider.select((map) => map[widget.sessionId]),
    );
    final current = status.value;
    final sending = latestAction?.isLoading == true;
    final awaitingStatus = latestAction?.value?.verification != null;
    final actual = confirmed?.stale == false
        ? confirmed?.status
        : current?.marked == true
        ? AttendanceCheckinStatus.fromServer(current?.status)
        : null;
    final alreadyAttended =
        actual == AttendanceCheckinStatus.present ||
        actual == AttendanceCheckinStatus.late;
    final showUpcoming =
        isUpcoming &&
        !(alreadyAttended && !status.hasError && confirmed?.stale != true);
    final showPin =
        !awaitingStatus &&
        !alreadyAttended &&
        !status.isLoading &&
        !status.hasError &&
        current?.codeState == AttendanceCodeState.open;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showUpcoming) ...[
          Text(
            l10n.attendanceLessonNotStarted,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: secondary,
            ),
          ),
          const SizedBox(height: 5),
        ],
        status.when(
          loading: () => confirmed == null
              ? const LinearProgressIndicator()
              : AttendanceStatusLabel(
                  status: confirmed.status,
                  stale: confirmed.stale,
                ),
          error: (_, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (confirmed != null)
                AttendanceStatusLabel(
                  status: confirmed.status,
                  stale: confirmed.stale,
                ),
              Text(l10n.attendanceEntryUnavailable),
              TextButton(
                onPressed: () async {
                  try {
                    await ref
                        .read(confirmedAttendanceProvider.notifier)
                        .refreshStatus(widget.sessionId);
                  } catch (_) {
                    // The status provider renders the request error.
                  }
                },
                child: Text(l10n.retry),
              ),
            ],
          ),
          data: (value) {
            final recordedStatus = AttendanceCheckinStatus.fromServer(
              value.status,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (value.marked || !isUpcoming)
                  if (value.marked)
                    AttendanceStatusLabel(
                      status: confirmed?.status ?? recordedStatus,
                      stale: confirmed?.stale ?? false,
                    )
                  else
                    Text(l10n.attendanceNotMarked),
                if (value.marked && value.markedAt != null)
                  Text(
                    DateFormat.yMd(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).add_jm().format(value.markedAt!.toLocal()),
                  ),
                if (value.marked || !isUpcoming) const SizedBox(height: 5),
                if (!alreadyAttended)
                  Text(
                    _codeStateText(value, l10n),
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
              ],
            );
          },
        ),
        if (isWebApp) ...[
          const SizedBox(height: 12),
          Text(
            l10n.webFeatureUnavailable,
            key: const Key('attendance-web-unavailable'),
          ),
        ] else if (showPin) ...[
          const SizedBox(height: 12),
          ...[
            Text(l10n.attendanceEnterPin, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(l10n.attendancePinDigits),
            const SizedBox(height: 8),
          ],
          TextField(
            key: const Key('attendance-pin-field'),
            controller: _pin,
            enabled: !sending,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(attendancePinLength),
            ],
            decoration: InputDecoration(
              labelText: l10n.attendancePinLabel,
              prefixIcon: Icon(Icons.pin_outlined, color: accent),
              filled: true,
              fillColor: dark
                  ? theme.colorScheme.surfaceContainer
                  : Colors.white.withValues(alpha: .7),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submitPin(),
          ),
          const SizedBox(height: 8),
          if (!sending)
            FilledButton(
              key: const Key('attendance-pin-submit'),
              onPressed: isValidAttendancePin(_pin.text)
                  ? () => _submitPin()
                  : null,
              child: Text(l10n.attendanceCheckin),
            ),
        ],
        if (awaitingStatus)
          TextButton(
            onPressed: () => _submitPin(verifyOnly: true),
            child: Text(l10n.attendanceCheckStatus),
          ),
      ],
    );
  }

  String _codeStateText(
    MyAttendanceStatus status,
    AppLocalizations l10n,
  ) => switch (status.codeState) {
    AttendanceCodeState.open => l10n.attendanceCheckin,
    AttendanceCodeState.notYet =>
      status.codeOpensAt == null
          ? l10n.attendanceEntryNotYet
          : '${l10n.attendanceEntryNotYet}: ${DateFormat.jm(Localizations.localeOf(context).toLanguageTag()).format(status.codeOpensAt!.toLocal())}',
    AttendanceCodeState.closed => l10n.attendanceEntryClosed,
    AttendanceCodeState.off => l10n.attendanceEntryOff,
    AttendanceCodeState.unavailable => l10n.attendanceEntryUnavailable,
  };
}
