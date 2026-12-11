import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../application/attendance_action_controller.dart';
import 'attendance_checkin_result.dart';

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

class AttendanceQrScanner extends ConsumerStatefulWidget {
  const AttendanceQrScanner({super.key, required this.sessionId, this.lesson});
  final String sessionId;
  final AttendanceLessonInfo? lesson;

  @override
  ConsumerState<AttendanceQrScanner> createState() =>
      _AttendanceQrScannerState();
}

class _AttendanceQrScannerState extends ConsumerState<AttendanceQrScanner>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _maxFrameExtent = 280.0;
  static const _frameCenterHeightRatio = 0.46;
  late final MobileScannerController _controller;
  late final CameraLease _lease;
  late final AnimationController _scanLineController;
  final _gate = QrSubmissionGate();
  bool _sending = false;
  bool _cameraTransitionFailed = false;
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
      _updateCamera(_appActive && !_sending)
          .catchError((Object error, StackTrace stack) {}),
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
    final controller = ref.read(attendanceActionProvider.notifier);
    controller.dismissResult(widget.sessionId);
    setState(() {
      _sending = true;
      _invalid = false;
      _cameraTransitionFailed = false;
    });
    try {
      await _updateCamera(false);
      if (!mounted || !_appActive) return;
      _gate.remember(raw);
      final navigator = Navigator.of(context, rootNavigator: true);
      final locationContext = navigator.overlay!.context;
      final sessionId = widget.sessionId;
      final lesson = widget.lesson;
      final request = controller.submitQr(sessionId, payload.token);
      final route = openAttendanceCheckinScreen(
        context,
        sessionId,
        lesson: lesson,
        replace: true,
        canReplaceCode: true,
        onRetry: () {
          controller.dismissResult(sessionId);
          navigator.pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) =>
                  AttendanceQrScanner(sessionId: sessionId, lesson: lesson),
            ),
          );
        },
      );
      final result = await request;
      if (route.isCurrent && locationContext.mounted) {
        await requestAttendanceLocation(
          locationContext,
          controller,
          sessionId,
          result,
        );
      }
      await route.completed;
    } catch (_) {
      if (mounted) setState(() => _cameraTransitionFailed = true);
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        if (ModalRoute.of(context)?.isCurrent == true && _appActive) {
          unawaited(_updateCamera(true).catchError((Object _) {}));
        }
      }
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
        leading: IconButton(
          tooltip: l10n.attendanceClose,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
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
          final frameSize = math.min(
            _maxFrameExtent,
            math.min(constraints.maxWidth * .76, constraints.maxHeight * .46),
          );
          final center = Offset(
            constraints.maxWidth / 2,
            constraints.maxHeight * _frameCenterHeightRatio,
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
                          ? AppColors.scannerError
                          : AppColors.primary,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 12,
                child: SafeArea(
                  top: false,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight * .28,
                    ),
                    child: SingleChildScrollView(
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
                            _cameraTransitionFailed
                                ? l10n.studentUiCheckConnectionRetry
                                : _invalid
                                ? l10n.attendanceInvalidQr
                                : l10n.studentUiPointCamera,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _invalid
                                  ? AppColors.onScannerError
                                  : Colors.white.withValues(alpha: 0.92),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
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
  static const _cornerRadius = 24.0;
  static const _corner = Radius.circular(_cornerRadius);
  static const _bracketLength = 30.0;
  static const _bracketReach = _cornerRadius + _bracketLength;
  static const _scanLineInset = 16.0;
  static const _scanLineHeight = 3.0;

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
    final frameRRect = RRect.fromRectAndRadius(frameRect, _corner);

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
        ..moveTo(l, t + _bracketReach)
        ..lineTo(l, t + _cornerRadius)
        ..arcToPoint(Offset(l + _cornerRadius, t), radius: _corner)
        ..lineTo(l + _bracketReach, t),
    );
    // Верхний правый.
    drawCorner(
      Path()
        ..moveTo(r - _bracketReach, t)
        ..lineTo(r - _cornerRadius, t)
        ..arcToPoint(Offset(r, t + _cornerRadius), radius: _corner)
        ..lineTo(r, t + _bracketReach),
    );
    // Нижний правый.
    drawCorner(
      Path()
        ..moveTo(r, b - _bracketReach)
        ..lineTo(r, b - _cornerRadius)
        ..arcToPoint(Offset(r - _cornerRadius, b), radius: _corner)
        ..lineTo(r - _bracketReach, b),
    );
    // Нижний левый.
    drawCorner(
      Path()
        ..moveTo(l + _bracketReach, b)
        ..lineTo(l + _cornerRadius, b)
        ..arcToPoint(Offset(l, b - _cornerRadius), radius: _corner)
        ..lineTo(l, b - _bracketReach),
    );

    // Анимированная линия сканирования внутри квадрата.
    if (showScanLine) {
      final lineY =
          t +
          _scanLineInset +
          (frameRect.height - _scanLineInset * 2) * scanProgress;
      final lineRect = Rect.fromLTWH(
        l + _scanLineInset,
        lineY - _scanLineHeight / 2,
        frameRect.width - _scanLineInset * 2,
        _scanLineHeight,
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
