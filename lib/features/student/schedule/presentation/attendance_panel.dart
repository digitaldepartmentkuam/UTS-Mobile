import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../application/schedule_controller.dart';
import '../domain/attendance_models.dart';
import 'attendance_qr_scanner.dart';

class AttendancePanel extends ConsumerStatefulWidget {
  const AttendancePanel({super.key, required this.sessionId});
  final String sessionId;
  @override
  ConsumerState<AttendancePanel> createState() => _AttendancePanelState();
}

class _AttendancePanelState extends ConsumerState<AttendancePanel> {
  final _pin = TextEditingController();
  Timer? _timer;
  int? _seconds;

  @override
  void dispose() {
    _timer?.cancel();
    _pin.dispose();
    super.dispose();
  }

  void _startCountdown(int? seconds) {
    if (seconds == null || seconds == _seconds) return;
    _timer?.cancel();
    _seconds = seconds;
    if (seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      final next = (_seconds ?? 1) - 1;
      setState(() => _seconds = next);
      if (next <= 0) {
        timer.cancel();
        ref.invalidate(attendanceStatusProvider(widget.sessionId));
      }
    });
  }

  Future<void> _submitPin() async {
    final code = _pin.text;
    if (code.length != 4) return;
    await ref
        .read(attendanceActionProvider.notifier)
        .submitPin(widget.sessionId, code);
    _pin.clear();
  }

  Future<void> _scanQr() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AttendanceQrScanner(
          sessionId: widget.sessionId,
          onToken: (token) async =>
              await ref
                  .read(attendanceActionProvider.notifier)
                  .submitQr(widget.sessionId, token) !=
              null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = ref.watch(attendanceStatusProvider(widget.sessionId));
    final action = ref.watch(attendanceActionProvider)[widget.sessionId];
    final sending = action?.isLoading == true;
    final current = status.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startCountdown(current?.codeSecondsToChange);
    });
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
              ),
              if (value.markedAt != null)
                Text(
                  DateFormat('dd.MM.yyyy HH:mm')
                      .format(value.markedAt!.toLocal()),
                ),
              Text(_codeStateText(value, l10n)),
              if ((_seconds ?? 0) > 0) Text(l10n.attendanceSeconds(_seconds!)),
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
            border: const OutlineInputBorder(),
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
        OutlinedButton.icon(
          onPressed: sending ? null : _scanQr,
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l10n.attendanceScanQr),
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
          : '${l10n.attendanceCodeNotYet}: ${DateFormat('HH:mm').format(status.codeOpensAt!.toLocal())}',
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
