import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../application/app_lock_controller.dart';
import 'widgets/pin_entry.dart';

class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({
    super.key,
    this.onboarding = false,
    this.changing = false,
  });
  final bool onboarding;
  final bool changing;
  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String? _first;
  bool _confirmedCurrent = false;
  bool _mismatch = false;
  bool _biometricStep = false;
  late final AppLockController _controller;
  bool get _needsCurrent => widget.changing && !_confirmedCurrent;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(appLockControllerProvider.notifier);
  }

  @override
  void dispose() {
    _first = null;
    _controller.revokeChangeAuthorization();
    super.dispose();
  }

  void _finish() {
    _controller.finishSetup();
    if (!widget.onboarding && mounted) Navigator.of(context).pop();
  }

  Future<void> _submit(String pin) async {
    if (_needsCurrent) {
      final accepted = await _controller.checkPin(pin, authorizeChange: true);
      if (mounted && accepted) {
        setState(() {
          _confirmedCurrent = true;
        });
      }
      return;
    }
    if (_first == null) {
      setState(() {
        _first = pin;
        _mismatch = false;
      });
      return;
    }
    if (_first != pin) {
      setState(() {
        _first = null;
        _mismatch = true;
      });
      return;
    }
    _first = null;
    final saved = await _controller.savePin(pin);
    if (!mounted || !saved) return;
    if (ref.read(appLockControllerProvider).biometricAvailable) {
      setState(() {
        _biometricStep = true;
      });
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appLockControllerProvider);
    final l10n = context.l10n;
    return PopScope(
      canPop: !widget.onboarding && !state.busy,
      child: PinLayout(
        title: _biometricStep
            ? l10n.lockBiometricTitle
            : _needsCurrent
            ? l10n.lockCurrentPin
            : _first == null
            ? l10n.lockCreatePin
            : l10n.lockConfirmPin,
        children: [
          if (_biometricStep) ...[
            Text(
              l10n.lockBiometricDescription,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (state.issue != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  appLockIssueText(context, state.issue)!,
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: state.busy
                  ? null
                  : () async {
                      if (await _controller.biometric(
                            l10n.lockBiometricReason,
                            enable: true,
                          ) &&
                          mounted) {
                        _finish();
                      }
                    },
              icon: const Icon(Icons.fingerprint),
              label: Text(l10n.lockBiometricEnable),
            ),
            TextButton(
              onPressed: state.busy ? null : _finish,
              child: Text(l10n.lockNotNow),
            ),
          ] else ...[
            if (widget.onboarding)
              Text(
                l10n.lockSetupDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            PinEntry(
              onCompleted: _submit,
              busy: state.busy,
              blockedUntil: state.settings.blockedUntil,
              message: _mismatch
                  ? l10n.lockMismatch
                  : appLockIssueText(context, state.issue),
            ),
            TextButton(
              onPressed: state.busy
                  ? null
                  : () {
                      if (widget.onboarding) {
                        _controller.skipSetup();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
              child: Text(widget.onboarding ? l10n.lockSkip : l10n.lockCancel),
            ),
          ],
        ],
      ),
    );
  }
}
