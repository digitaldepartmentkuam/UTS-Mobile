import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
    if (code.length != 4) return;
    await ref
        .read(attendanceActionProvider.notifier)
        .submitPin(widget.sessionId, code);
    if (!mounted) return;
    _pin.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = ref.watch(attendanceStatusProvider(widget.sessionId));
    final action = ref.watch(attendanceActionProvider)[widget.sessionId];
    final sending = action?.isLoading == true;
    final current = status.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        status.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Text(l10n.attendanceUnavailable),
          data: (value) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value.marked ? l10n.attendanceMarked : l10n.attendanceNotMarked,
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
        const SizedBox(height: 12),
        TextField(
          key: const Key('attendance-pin-field'),
          controller: _pin,
          enabled: !sending && current?.codeState == AttendanceCodeState.open,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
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
              !sending &&
                  current?.codeState == AttendanceCodeState.open &&
                  _pin.text.length == 4
              ? _submitPin
              : null,
          child: sending
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.attendanceCheckin),
        ),
        if (action case AsyncData(value: final result?))
          Text(_verdictText(result.verdict, l10n)),
        if (action case AsyncError(error: final error))
          Text(
            _errorText(error, l10n),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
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
          ? l10n.attendanceCodeNotYet
          : '${l10n.attendanceCodeNotYet}: ${DateFormat.jm(Localizations.localeOf(context).toLanguageTag()).format(status.codeOpensAt!.toLocal())}',
    AttendanceCodeState.closed => l10n.attendanceCodeClosed,
    AttendanceCodeState.off => l10n.attendanceCodeOff,
    AttendanceCodeState.unavailable => l10n.attendanceUnavailable,
  };

  String _verdictText(CheckinVerdict verdict, AppLocalizations l10n) =>
      switch (verdict) {
        CheckinVerdict.present => l10n.attendancePresent,
        CheckinVerdict.late => l10n.attendanceLate,
        CheckinVerdict.already => l10n.attendanceAlready,
        CheckinVerdict.alreadyTeacher => l10n.attendanceAlreadyTeacher,
        CheckinVerdict.corrected => l10n.attendanceCorrected,
        CheckinVerdict.unknown => l10n.attendanceUnavailable,
      };

  String _errorText(Object error, AppLocalizations l10n) {
    final status = error is AttendanceFailure ? error.statusCode : null;
    return switch (status) {
      400 => l10n.attendanceBadRequest,
      401 => l10n.attendanceUnauthorized,
      403 => l10n.attendanceForbidden,
      429 => l10n.attendanceRateLimited,
      != null && >= 500 => l10n.attendanceServerError,
      _ => l10n.attendanceNetworkError,
    };
  }
}
