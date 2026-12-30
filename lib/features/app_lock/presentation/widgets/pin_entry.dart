import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/constants/app_assets.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../application/app_lock_controller.dart';
import '../../domain/app_lock_settings.dart';

String? appLockIssueText(BuildContext context, AppLockIssue? issue) {
  final l10n = context.l10n;
  return switch (issue) {
    AppLockIssue.wrongPin => l10n.lockWrongPin,
    AppLockIssue.storage => l10n.lockStorageError,
    AppLockIssue.biometricCanceled => l10n.lockBiometricCanceled,
    AppLockIssue.biometricUnavailable => l10n.lockBiometricUnavailable,
    AppLockIssue.biometricLocked => l10n.lockBiometricLocked,
    AppLockIssue.biometricError => l10n.lockBiometricError,
    null => null,
  };
}

class PinLayout extends StatelessWidget {
  const PinLayout({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 48),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      AppAssets.utsTransparentLogo,
                      width: 55,
                      height: 55,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 16),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Owns only transient masked input. PIN is never a TextField, route argument,
/// semantics value or log message, and submission is single-flight.
class PinEntry extends StatefulWidget {
  const PinEntry({
    super.key,
    required this.onCompleted,
    this.busy = false,
    this.cooldown,
    this.message,
    this.onBiometric,
  });
  final Future<void> Function(String) onCompleted;
  final bool busy;
  final PinCooldown? cooldown;
  final String? message;
  final VoidCallback? onBiometric;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  String _pin = '';
  bool _submitting = false;
  Timer? _timer;
  int get _seconds => math.max(
    0,
    ((widget.cooldown?.remaining.inMicroseconds ?? 0) /
            Duration.microsecondsPerSecond)
        .ceil(),
  );

  @override
  void initState() {
    super.initState();
    _updateTimer();
  }

  @override
  void didUpdateWidget(PinEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateTimer();
  }

  void _updateTimer() {
    if (_seconds > 0) {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (_seconds == 0) {
          _timer?.cancel();
          _timer = null;
        }
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _pin = '';
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _digit(int digit) async {
    if (widget.busy || _submitting || _seconds > 0) return;
    setState(() {
      _pin += '$digit';
    });
    if (_pin.length != 4) return;
    setState(() {
      _submitting = true;
    });
    try {
      await widget.onCompleted(_pin);
    } finally {
      if (mounted) {
        setState(() {
          _pin = '';
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final disabled = widget.busy || _submitting || _seconds > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: l10n.lockPinProgress(_pin.length),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                4,
                (index) => Container(
                  margin: const EdgeInsets.all(8),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < _pin.length
                        ? AppColors.primary
                        : AppColors.subtleSurface,
                    border: Border.all(color: AppColors.primary),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_seconds > 0) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(l10n.lockWait(_seconds), textAlign: TextAlign.center),
        ] else if (widget.message != null)
          Semantics(
            liveRegion: true,
            child: Text(
              widget.message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        if (widget.busy)
          const Padding(
            padding: EdgeInsets.all(8),
            child: CircularProgressIndicator(),
          ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1,
          mainAxisExtent: math.max(
            64,
            MediaQuery.textScalerOf(context).scale(24) + 32,
          ),
          children: [
            for (var digit = 1; digit <= 9; digit++) _key(digit, disabled),
            if (widget.onBiometric != null)
              IconButton(
                key: const Key('pin-biometric'),
                tooltip: l10n.lockBiometricUse,
                onPressed: widget.busy || _submitting
                    ? null
                    : widget.onBiometric,
                icon: const Icon(Icons.fingerprint, color: AppColors.primary),
              )
            else
              const SizedBox.shrink(),
            _key(0, disabled),
            IconButton(
              key: const Key('pin-delete'),
              tooltip: l10n.lockDeleteDigit,
              onPressed: disabled || _pin.isEmpty
                  ? null
                  : () => setState(() {
                      _pin = _pin.substring(0, _pin.length - 1);
                    }),
              icon: const Icon(
                Icons.backspace_outlined,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _key(int digit, bool disabled) => TextButton(
    key: Key('pin-digit-$digit'),
    onPressed: disabled ? null : () => _digit(digit),
    style: TextButton.styleFrom(
      foregroundColor: AppColors.text,
      textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
    ),
    child: Text('$digit'),
  );
}
