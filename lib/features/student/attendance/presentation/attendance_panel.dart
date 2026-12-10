import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/platform/web_support.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../application/attendance_action_controller.dart';
import '../domain/attendance_location.dart';
import '../domain/attendance_models.dart';
import 'attendance_labels.dart';

class AttendancePanel extends ConsumerStatefulWidget {
  const AttendancePanel({super.key, required this.sessionId});
  final String sessionId;
  @override
  ConsumerState<AttendancePanel> createState() => _AttendancePanelState();
}

class _AttendancePanelState extends ConsumerState<AttendancePanel> {
  final _pin = TextEditingController();
  @override
  void dispose() {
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
        status.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Text(l10n.attendanceEntryUnavailable),
          data: (value) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value.marked
                    ? switch (AttendanceCheckinStatus.fromServer(value.status)) {
                        AttendanceCheckinStatus.present => l10n.attendanceStatusPresent,
                        AttendanceCheckinStatus.absent => l10n.attendanceStatusAbsent,
                        AttendanceCheckinStatus.late => l10n.attendanceStatusLate,
                        AttendanceCheckinStatus.excused => l10n.attendanceStatusExcused,
                        AttendanceCheckinStatus.unknown => l10n.attendanceStatusUnknown,
                      }
                    : l10n.attendanceNotMarked,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              if (value.markedAt != null)
                Text(
                  DateFormat.yMd(
                    Localizations.localeOf(context).toLanguageTag(),
                  ).add_jm().format(value.markedAt!.toLocal()),
                ),
              const SizedBox(height: 5),
              Text(
                _codeStateText(value, l10n),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (isWebApp) ...[
          const SizedBox(height: 12),
          Text(
            l10n.webFeatureUnavailable,
            key: const Key('attendance-web-unavailable'),
          ),
        ] else if (!status.isLoading && !status.hasError &&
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
              prefixIcon: const Icon(
                Icons.pin_outlined,
                color: AppColors.primary,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: .7),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('attendance-pin-submit'),
            onPressed:
                !sending && isValidAttendancePin(_pin.text)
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
            AttendanceLocationProgress.requesting => l10n.attendanceLocationRequesting,
            AttendanceLocationProgress.saved => l10n.attendanceLocationSaved,
            AttendanceLocationProgress.notSaved => l10n.attendanceLocationNotSaved,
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
