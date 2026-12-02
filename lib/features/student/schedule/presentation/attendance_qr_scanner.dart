import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/domain/attendance_models.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class CameraLease {
  CameraLease({required this.stop, required this.disposeResource});
  final Future<void> Function() stop;
  final Future<void> Function() disposeResource;
  bool _closed = false;
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await stop();
    } finally {
      await disposeResource();
    }
  }
}

/// Always resumes after a failed attempt, but never after disposal or success.
Future<bool> runQrSubmission({
  required Future<void> Function() stop,
  required Future<bool> Function() submit,
  required Future<void> Function() resume,
  required bool Function() isActive,
}) async {
  var accepted = false;
  try {
    await stop();
    if (!isActive()) return false;
    accepted = await submit();
    return accepted;
  } finally {
    if (!accepted && isActive()) await resume();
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

class _AttendanceQrScannerState extends State<AttendanceQrScanner>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final MobileScannerController _controller;
  late final CameraLease _lease;
  late final AnimationController _scanLineController;
  final _gate = QrSubmissionGate();
  bool _sending = false;
  bool _invalid = false;
  bool _torchOn = false;
  bool _appActive = true;
  bool _cameraClosing = false;
  bool _cameraShouldRun = true;
  Future<void> _cameraWork = Future.value();

  // Serialize camera transitions: backgrounding must not race a QR restart.
  Future<void> _updateCamera(bool running) {
    _cameraShouldRun = running;
    final operation = _cameraWork.then((_) async {
      if (_cameraClosing) return;
      if (_cameraShouldRun && _appActive) {
        await _controller.start();
      } else {
        await _controller.stop();
      }
    });
    _cameraWork = operation.catchError((Object error, StackTrace stack) {
      debugPrint('QR camera transition failed: ${error.runtimeType}');
    });
    return operation;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    if (!_controller.value.hasCameraPermission) return;
    unawaited(
      _updateCamera(
        _appActive && !_sending,
      ).catchError((Object error, StackTrace stack) {}),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
    );
    _lease = CameraLease(
      stop: _controller.stop,
      disposeResource: _controller.dispose,
    );
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraClosing = true;
    _scanLineController.dispose();
    unawaited(
      _cameraWork.then((_) => _lease.close()).catchError((
        Object error,
        StackTrace stack,
      ) {
        debugPrint('QR camera cleanup failed: ${error.runtimeType}');
      }),
    );
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } catch (_) {}
  }

  Future<void> _detect(BarcodeCapture capture) async {
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (!mounted ||
        !_appActive ||
        raw == null ||
        _sending ||
        _gate.alreadyHandled(raw)) {
      return;
    }
    final payload = AttendanceQrPayload.parse(
      raw: raw,
      trustedOrigin: Uri.parse(AppConfig.qrOrigin),
      expectedSessionId: widget.sessionId,
    );
    if (payload == null) {
      _gate.remember(raw);
      if (mounted) setState(() => _invalid = true);
      return;
    }
    setState(() {
      _sending = true;
      _invalid = false;
    });
    try {
      final success = await runQrSubmission(
        stop: () => _updateCamera(false),
        submit: () => widget.onToken(payload.token),
        resume: () => _updateCamera(true),
        isActive: () => mounted && !_cameraClosing && _appActive,
      );
      if (!mounted) return;
      if (success) {
        _gate.remember(raw);
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.studentUiCheckConnectionRetry)),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.attendanceScanQr),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: _torchOn ? l10n.studentUiTorchOff : l10n.studentUiTorchOn,
            onPressed: _toggleTorch,
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final cutoutSize =
              math
                  .min(constraints.maxWidth, constraints.maxHeight)
                  .clamp(200.0, 320.0) *
              0.72;
          final frameSize = cutoutSize.clamp(210.0, 280.0);
          final center = Offset(
            constraints.maxWidth / 2,
            constraints.maxHeight * 0.46,
          );
          final frameRect = Rect.fromCenter(
            center: center,
            width: frameSize,
            height: frameSize,
          );
          return Stack(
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
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _scanLineController,
                  builder: (context, _) => CustomPaint(
                    painter: _QrScannerOverlayPainter(
                      frameRect: frameRect,
                      scanProgress: _scanLineController.value,
                      showScanLine: !_sending,
                      accentColor: _invalid
                          ? const Color(0xFFFF5A5F)
                          : AppColors.primary,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: frameRect.bottom + 24,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Text(
                      _invalid
                          ? l10n.attendanceInvalidQr
                          : context.l10n.studentUiPointCamera,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _invalid
                            ? const Color(0xFFFFB4B4)
                            : Colors.white.withValues(alpha: 0.92),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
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
                        const CircularProgressIndicator(color: Colors.white),
                        const SizedBox(height: 12),
                        Text(
                          l10n.attendanceSending,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _QrScannerOverlayPainter extends CustomPainter {
  const _QrScannerOverlayPainter({
    required this.frameRect,
    required this.scanProgress,
    required this.showScanLine,
    required this.accentColor,
  });

  final Rect frameRect;
  final double scanProgress;
  final bool showScanLine;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    const cornerRadius = 24.0;
    final frameRRect = RRect.fromRectAndRadius(
      frameRect,
      const Radius.circular(cornerRadius),
    );

    // Затемнение вокруг квадрата сканирования.
    final fullPath = Path()..addRect(Offset.zero & size);
    final holePath = Path()..addRRect(frameRRect);
    final scrimPath = Path.combine(
      PathOperation.difference,
      fullPath,
      holePath,
    );
    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.58),
    );

    // Тонкая рамка по периметру окна.
    canvas.drawRRect(
      frameRRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Уголки квадрата.
    const bracketLen = 30.0;
    final bracketPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final l = frameRect.left;
    final t = frameRect.top;
    final r = frameRect.right;
    final b = frameRect.bottom;

    void drawCorner(Path path) => canvas.drawPath(path, bracketPaint);

    // Верхний левый.
    drawCorner(
      Path()
        ..moveTo(l, t + cornerRadius + bracketLen)
        ..lineTo(l, t + cornerRadius)
        ..arcToPoint(
          Offset(l + cornerRadius, t),
          radius: const Radius.circular(cornerRadius),
        )
        ..lineTo(l + cornerRadius + bracketLen, t),
    );
    // Верхний правый.
    drawCorner(
      Path()
        ..moveTo(r - cornerRadius - bracketLen, t)
        ..lineTo(r - cornerRadius, t)
        ..arcToPoint(
          Offset(r, t + cornerRadius),
          radius: const Radius.circular(cornerRadius),
        )
        ..lineTo(r, t + cornerRadius + bracketLen),
    );
    // Нижний правый.
    drawCorner(
      Path()
        ..moveTo(r, b - cornerRadius - bracketLen)
        ..lineTo(r, b - cornerRadius)
        ..arcToPoint(
          Offset(r - cornerRadius, b),
          radius: const Radius.circular(cornerRadius),
        )
        ..lineTo(r - cornerRadius - bracketLen, b),
    );
    // Нижний левый.
    drawCorner(
      Path()
        ..moveTo(l + cornerRadius + bracketLen, b)
        ..lineTo(l + cornerRadius, b)
        ..arcToPoint(
          Offset(l, b - cornerRadius),
          radius: const Radius.circular(cornerRadius),
        )
        ..lineTo(l, b - cornerRadius - bracketLen),
    );

    // Анимированная линия сканирования внутри квадрата.
    if (showScanLine) {
      final inset = 16.0;
      final lineY = t + inset + (frameRect.height - inset * 2) * scanProgress;
      final lineRect = Rect.fromLTWH(
        l + inset,
        lineY - 1.5,
        frameRect.width - inset * 2,
        3,
      );
      final linePaint = Paint()
        ..shader = LinearGradient(
          colors: [
            accentColor.withValues(alpha: 0),
            accentColor,
            Colors.white,
            accentColor,
            accentColor.withValues(alpha: 0),
          ],
        ).createShader(lineRect);
      canvas.drawRRect(
        RRect.fromRectAndRadius(lineRect, const Radius.circular(2)),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _QrScannerOverlayPainter oldDelegate) =>
      oldDelegate.frameRect != frameRect ||
      oldDelegate.scanProgress != scanProgress ||
      oldDelegate.showScanLine != showScanLine ||
      oldDelegate.accentColor != accentColor;
}
