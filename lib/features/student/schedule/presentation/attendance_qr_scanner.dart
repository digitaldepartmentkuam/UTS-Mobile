import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/config/app_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../domain/attendance_models.dart';

class CameraLease {
  CameraLease({required this.stop, required this.disposeResource});
  final Future<void> Function() stop;
  final Future<void> Function() disposeResource;
  bool _closed = false;
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await stop();
    await disposeResource();
  }
}

class AttendanceQrScanner extends StatefulWidget {
  const AttendanceQrScanner({
    super.key,
    required this.sessionId,
    required this.onToken,
  });
  final String sessionId;
  final Future<bool> Function(String token) onToken;

  @override
  State<AttendanceQrScanner> createState() => _AttendanceQrScannerState();
}

class _AttendanceQrScannerState extends State<AttendanceQrScanner> {
  late final MobileScannerController _controller;
  late final CameraLease _lease;
  final _gate = QrSubmissionGate();
  bool _sending = false;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
    );
    _lease = CameraLease(
      stop: _controller.stop,
      disposeResource: _controller.dispose,
    );
  }

  @override
  void dispose() {
    unawaited(_lease.close());
    super.dispose();
  }

  Future<void> _detect(BarcodeCapture capture) async {
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || _sending || !_gate.accept(raw)) return;
    final payload = AttendanceQrPayload.parse(
      raw: raw,
      trustedOrigin: Uri.parse(AppConfig.qrOrigin),
      expectedSessionId: widget.sessionId,
    );
    if (payload == null) {
      if (mounted) setState(() => _invalid = true);
      return;
    }
    setState(() {
      _sending = true;
      _invalid = false;
    });
    await _controller.stop();
    final success = await widget.onToken(payload.token);
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop();
    } else {
      setState(() => _sending = false);
      await _controller.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.attendanceScanQr)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _detect,
            errorBuilder: (_, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.attendanceCameraPermission,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          if (_sending)
            ColoredBox(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(
                      l10n.attendanceSending,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          if (_invalid)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 100),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.attendanceInvalidQr),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
