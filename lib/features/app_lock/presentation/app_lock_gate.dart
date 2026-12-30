import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../auth/application/auth_controller.dart';
import '../application/app_lock_binding.dart';
import '../application/app_lock_controller.dart';
import 'app_lock_screen.dart';
import 'pin_setup_screen.dart';
import 'widgets/pin_entry.dart';

/// Above the entire root Navigator (including overlays and nested navigators).
/// While closed the protected Navigator is absent, not merely covered. Back and
/// incoming routes cannot reveal it. Opening creates a fresh student route tree.
class AppLockGate extends ConsumerWidget {
  const AppLockGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final startup = ref.watch(appLockStartupProvider);
    if (startup.isLoading || startup.hasError) return _barrierNavigator();
    if (auth.status != AuthStatus.authenticated) {
      return KeyedSubtree(
        key: const ValueKey('public-navigation'),
        child: child,
      );
    }
    final binding = ref.watch(appLockBindingProvider);
    final state = ref.watch(appLockControllerProvider);
    if (!binding.hasError &&
        !binding.isLoading &&
        state.stage == AppLockStage.unlocked) {
      return KeyedSubtree(
        key: const ValueKey('student-navigation'),
        child: child,
      );
    }
    // A separate, disposable navigator supports confirmation dialogs without
    // mounting the application's root navigator behind the lock.
    return _barrierNavigator();
  }

  Widget _barrierNavigator() => Navigator(
    onGenerateRoute: (_) =>
        MaterialPageRoute<void>(builder: (_) => const _LockBarrierContent()),
  );
}

class _LockBarrierContent extends ConsumerWidget {
  const _LockBarrierContent();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final binding = ref.watch(appLockBindingProvider);
    final state = ref.watch(appLockControllerProvider);
    final startup = ref.watch(appLockStartupProvider);
    if (startup.hasError ||
        binding.hasError ||
        state.stage == AppLockStage.failure) {
      return PinLayout(
        title: context.l10n.lockTitle,
        children: [
          Text(context.l10n.lockStorageError, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              if (startup.hasError) {
                ref.invalidate(appLockStartupProvider);
              } else if (binding.hasError) {
                ref.invalidate(appLockBindingProvider);
              } else {
                ref.read(appLockControllerProvider.notifier).retry();
              }
            },
            child: Text(context.l10n.lockRetry),
          ),
          TextButton(
            onPressed: () => confirmForgotPin(context, ref),
            child: Text(context.l10n.lockSignOut),
          ),
        ],
      );
    }
    if (startup.isLoading ||
        binding.isLoading ||
        state.stage == AppLockStage.loading) {
      return PinLayout(
        title: context.l10n.lockTitle,
        children: const [CircularProgressIndicator()],
      );
    }
    if (state.stage == AppLockStage.setup) {
      return const PinSetupScreen(onboarding: true);
    }
    return const AppLockScreen();
  }
}
