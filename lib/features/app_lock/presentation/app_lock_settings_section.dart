import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../application/app_lock_controller.dart';
import 'app_lock_screen.dart';
import 'pin_setup_screen.dart';
import 'widgets/pin_entry.dart';

class AppLockSettingsSection extends ConsumerStatefulWidget {
  const AppLockSettingsSection({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<AppLockSettingsSection> createState() =>
      _AppLockSettingsSectionState();
}

class _AppLockSettingsSectionState extends ConsumerState<AppLockSettingsSection>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshBiometrics();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the system settings: biometrics may have been set up there.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshBiometrics();
  }

  void _refreshBiometrics() => unawaited(
    ref.read(appLockControllerProvider.notifier).refreshBiometricAvailability(),
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appLockControllerProvider);
    final controller = ref.read(appLockControllerProvider.notifier);
    final settings = state.settings;
    final l10n = context.l10n;
    final ready = state.stage == AppLockStage.unlocked && !state.busy;
    final content = Column(
      children: [
        ListTile(
          leading: const Icon(Icons.pin_outlined),
          title: Text(
            settings.pinEnabled ? l10n.lockPinEnabled : l10n.lockPinDisabled,
          ),
          subtitle: Text(
            settings.pinEnabled ? l10n.lockDisablePin : l10n.lockEnablePin,
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: !ready
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => settings.pinEnabled
                        ? const AppLockScreen(confirmDisable: true)
                        : const PinSetupScreen(),
                  ),
                ),
        ),
        if (settings.pinEnabled) ...[
          ListTile(
            leading: const Icon(Icons.password_outlined),
            title: Text(l10n.lockChangePin),
            trailing: const Icon(Icons.chevron_right),
            onTap: !ready
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PinSetupScreen(changing: true),
                    ),
                  ),
          ),
          if (state.biometricAvailable)
            SwitchListTile(
              key: const Key('app-lock-biometrics'),
              title: Text(l10n.lockBiometrics),
              subtitle: Text(
                settings.biometricEnabled ? l10n.lockOn : l10n.lockOff,
              ),
              secondary: const Icon(
                Icons.fingerprint,
                color: AppColors.primary,
              ),
              value: settings.biometricEnabled,
              activeThumbColor: AppColors.primary,
              onChanged: !ready
                  ? null
                  : (enabled) {
                      if (enabled) {
                        controller.biometric(
                          l10n.lockBiometricReason,
                          enable: true,
                        );
                      } else {
                        controller.disableBiometric();
                      }
                    },
            ),
        ],
        if (state.issue != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              appLockIssueText(context, state.issue)!,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
      ],
    );
    if (widget.embedded) return content;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              l10n.lockTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          StudentGlassCard(child: content),
        ],
      ),
    );
  }
}
