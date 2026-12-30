import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../l10n/localization_extensions.dart';
import '../../../shared/widgets/student_glass_card.dart';
import '../../app_lock/application/app_lock_binding.dart';
import '../../app_lock/application/app_lock_controller.dart';
import '../../auth/application/auth_controller.dart';
import '../application/app_update_controller.dart';

/// Above the app navigation, below the maintenance screen.
///
/// A required update replaces the app with [ForceUpdateScreen]: the navigation
/// stays mounted but hidden and unfocusable, so nothing behind it can be
/// reached. An available update shows a dismissible [SoftUpdatePrompt] over the
/// app, but never over the PIN screen.
class AppUpdateGate extends ConsumerStatefulWidget {
  const AppUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppUpdateGate> createState() => _AppUpdateGateState();
}

class _AppUpdateGateState extends ConsumerState<AppUpdateGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The user may have just come back from the store.
      ref.read(appUpdateProvider.notifier).checkOnResume();
    }
  }

  /// The app is showing the PIN screen or still deciding whether to.
  bool get _covered {
    final auth = ref.watch(authStateProvider.select((state) => state.status));
    final startup = ref.watch(appLockStartupProvider);
    if (startup.isLoading || startup.hasError) return true;
    if (auth != AuthStatus.authenticated) return false;
    final binding = ref.watch(appLockBindingProvider);
    final stage = ref.watch(appLockControllerProvider.select((s) => s.stage));
    return binding.isLoading ||
        binding.hasError ||
        stage != AppLockStage.unlocked;
  }

  @override
  Widget build(BuildContext context) {
    final blocked = ref.watch(appUpdateProvider.select((s) => s.isRequired));
    final prompt = ref.watch(appUpdateProvider.select((s) => s.promptVisible));
    final showPrompt = prompt && !blocked && !_covered;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: blocked,
          child: ExcludeFocus(
            excluding: blocked,
            child: TickerMode(enabled: !blocked, child: widget.child),
          ),
        ),
        if (showPrompt)
          const Align(
            alignment: Alignment.bottomCenter,
            child: SoftUpdatePrompt(),
          ),
        if (blocked) const ForceUpdateScreen(),
      ],
    );
  }
}

class ForceUpdateScreen extends ConsumerStatefulWidget {
  const ForceUpdateScreen({super.key});

  @override
  ConsumerState<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends ConsumerState<ForceUpdateScreen> {
  bool _openFailed = false;

  Future<void> _update() async {
    final opened = await ref.read(appUpdateProvider.notifier).openStore();
    if (mounted) setState(() => _openFailed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final canOpen = ref.read(appUpdateProvider.notifier).storeUri != null;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(
                  0.0,
                  double.infinity,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: StudentGlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.system_update_alt,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'UTS Mobile',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Semantics(
                            header: true,
                            child: Text(
                              l10n.updateRequiredTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.updateRequiredMessage,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          if (canOpen)
                            FilledButton.icon(
                              key: const Key('force-update-button'),
                              onPressed: _update,
                              icon: const Icon(Icons.open_in_new),
                              label: Text(l10n.updateAction),
                            ),
                          if (!canOpen || _openFailed) ...[
                            const SizedBox(height: 12),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                l10n.updateOpenStoreFailed,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SoftUpdatePrompt extends ConsumerWidget {
  const SoftUpdatePrompt({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final controller = ref.read(appUpdateProvider.notifier);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.sizeOf(context).height * 0.5,
            ),
            child: SingleChildScrollView(
              child: StudentGlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.system_update_alt,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                l10n.updateAvailableTitle,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(l10n.updateAvailableMessage),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        children: [
                          TextButton(
                            key: const Key('soft-update-later'),
                            onPressed: controller.postpone,
                            child: Text(l10n.updateLater),
                          ),
                          FilledButton(
                            key: const Key('soft-update-button'),
                            onPressed: controller.openStore,
                            child: Text(l10n.updateAction),
                          ),
                        ],
                      ),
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
}
