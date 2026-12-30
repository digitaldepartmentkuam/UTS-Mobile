import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../auth/application/auth_controller.dart';
import '../application/app_lock_controller.dart';
import '../application/app_lock_binding.dart';
import 'widgets/pin_entry.dart';

Future<void> confirmForgotPin(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.lockForgotPin),
      content: Text(l10n.lockForgotDescription),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.lockCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.lockSignOut),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final controller = ref.read(authStateProvider.notifier);
  final startupFailed = ref.read(appLockStartupProvider).hasError;
  ref.read(appLockLoginRequestedProvider.notifier).request();
  try {
    await controller.logout();
    if (startupFailed && context.mounted) {
      ref.invalidate(appLockStartupProvider);
    }
  } catch (_) {
    /* AuthController exposes cleanup failure; protected UI stays closed. */
  }
}

class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key, this.confirmDisable = false});
  final bool confirmDisable;
  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.confirmDisable) return;
      final state = ref.read(appLockControllerProvider);
      if (state.settings.biometricEnabled && state.biometricAvailable) {
        ref
            .read(appLockControllerProvider.notifier)
            .biometric(context.l10n.lockBiometricReason, automatic: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appLockControllerProvider);
    final controller = ref.read(appLockControllerProvider.notifier);
    final l10n = context.l10n;
    return PopScope(
      canPop: widget.confirmDisable && !state.busy,
      child: PinLayout(
        title: widget.confirmDisable ? l10n.lockCurrentPin : l10n.lockEnterPin,
        children: [
          PinEntry(
            busy: state.busy,
            cooldown: state.settings.cooldown,
            message: appLockIssueText(context, state.issue),
            onCompleted: (pin) async {
              final accepted = await controller.checkPin(
                pin,
                disable: widget.confirmDisable,
              );
              if (widget.confirmDisable && accepted && context.mounted) {
                Navigator.pop(context);
              }
            },
            onBiometric:
                !widget.confirmDisable &&
                    state.settings.biometricEnabled &&
                    state.biometricAvailable
                ? () {
                    controller.biometric(l10n.lockBiometricReason);
                  }
                : null,
          ),
          TextButton(
            onPressed: state.busy ? null : () => confirmForgotPin(context, ref),
            child: Text(l10n.lockForgotPin),
          ),
          if (widget.confirmDisable)
            TextButton(
              onPressed: state.busy ? null : () => Navigator.pop(context),
              child: Text(l10n.lockCancel),
            ),
        ],
      ),
    );
  }
}
