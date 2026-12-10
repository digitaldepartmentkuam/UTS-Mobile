import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../schedule/application/schedule_controller.dart';
import '../application/attendance_action_controller.dart';
import '../domain/attendance_location.dart';
import '../domain/attendance_models.dart';
import 'attendance_labels.dart';

class AttendancePanel extends ConsumerStatefulWidget {
  const AttendancePanel({super.key, required this.sessionId, this.startsAt});
  final String sessionId;
  final DateTime? startsAt;
  @override
  ConsumerState<AttendancePanel> createState() => _AttendancePanelState();
}

class _AttendancePanelState extends ConsumerState<AttendancePanel> {
  final _pin = TextEditingController();
  Timer? _lessonStartTimer;

  @override
  void initState() {
    super.initState();
    _scheduleLessonStart();
  }

  @override
  void didUpdateWidget(covariant AttendancePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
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

  Future<void> _submitPin() async {
    final code = _pin.text;
    if (!isValidAttendancePin(code)) return;
    final controller = ref.read(attendanceActionProvider.notifier);
    final result = await controller.submitPin(widget.sessionId, code);
    if (!mounted) return;
    _pin.clear();
    if (result?.askLocation == true) {
      await controller.sendRequestedLocation(
        widget.sessionId,
        explain: () =>
            mounted ? explainAttendanceLocation(context) : Future.value(false),
      );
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
    final action = ref.watch(attendanceActionProvider)[widget.sessionId];
    final sending = action?.isLoading == true;
    final current = status.value;
    final location = ref.watch(
      attendanceLocationProgressProvider,
    )[widget.sessionId];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isUpcoming) ...[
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
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Text(l10n.attendanceEntryUnavailable),
          data: (value) {
            final recordedStatus = AttendanceCheckinStatus.fromServer(
              value.status,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (value.marked || !isUpcoming)
                  Text(
                    value.marked
                        ? switch (recordedStatus) {
                            AttendanceCheckinStatus.present =>
                              l10n.attendanceStatusPresent,
                            AttendanceCheckinStatus.absent =>
                              l10n.attendanceStatusAbsent,
                            AttendanceCheckinStatus.late =>
                              l10n.attendanceStatusLate,
                            AttendanceCheckinStatus.excused =>
                              l10n.attendanceStatusExcused,
                            AttendanceCheckinStatus.unknown =>
                              l10n.attendanceStatusUnknown,
                          }
                        : l10n.attendanceNotMarked,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                if (value.marked && value.markedAt != null)
                  Text(
                    DateFormat.yMd(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).add_jm().format(value.markedAt!.toLocal()),
                  ),
                if (value.marked || !isUpcoming) const SizedBox(height: 5),
                Text(
                  _codeStateText(value, l10n),
                  style: TextStyle(fontSize: 12, color: secondary),
                ),
              ],
            );
          },
        ),
        if (!status.isLoading &&
            !status.hasError &&
            current?.codeState == AttendanceCodeState.open) ...[
          const SizedBox(height: 12),
          TextField(
            key: const Key('attendance-pin-field'),
            controller: _pin,
            enabled: !sending,
            keyboardType: TextInputType.number,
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
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('attendance-pin-submit'),
            onPressed: !sending && isValidAttendancePin(_pin.text)
                ? _submitPin
                : null,
            child: sending
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.attendanceCheckin),
          ),
        ],
        if (action case AsyncData(value: final result?))
          Text(attendanceVerdictText(result.verdict, l10n)),
        if (action case AsyncError(error: final error))
          Text(
            attendanceErrorText(error, l10n),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (location != null)
          Text(switch (location) {
            AttendanceLocationProgress.requesting =>
              l10n.attendanceLocationRequesting,
            AttendanceLocationProgress.saved => l10n.attendanceLocationSaved,
            AttendanceLocationProgress.notSaved =>
              l10n.attendanceLocationNotSaved,
          }),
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
