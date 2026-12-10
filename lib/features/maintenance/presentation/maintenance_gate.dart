import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config_repository.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/api_providers.dart';
import '../../../l10n/localization_extensions.dart';
import '../../../l10n/localized_formatters.dart';
import '../../../shared/widgets/student_glass_card.dart';
import '../../auth/application/auth_controller.dart';
import '../application/maintenance_controller.dart';

final _savedSessionProvider = FutureProvider.autoDispose<bool>((ref) async {
  ref.watch(authStateProvider.select((auth) => auth.status));
  try {
    return (await ref.watch(apiClientProvider).hasRefreshToken());
  } catch (_) {
    return false;
  }
});

class MaintenanceGate extends ConsumerWidget {
  const MaintenanceGate({super.key, required this.recovering, this.child});

  final bool recovering;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(maintenanceProvider);
    final controller = ref.read(maintenanceProvider.notifier);
    final blocked = state.isActive || recovering;
    final schedule = blocked ? null : controller.visibleSchedule;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (child case final navigation?)
          Offstage(
            offstage: blocked,
            child: ExcludeFocus(
              excluding: blocked,
              child: TickerMode(
                enabled: !blocked,
                child: Column(
                  children: [
                    if (schedule != null)
                      MaintenanceBanner(
                        window: schedule,
                        controller: controller,
                      ),
                    Expanded(
                      child: MediaQuery(
                        data: MediaQuery.of(context)
                            .removePadding(removeTop: schedule != null),
                        child: navigation,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (state.isActive)
          MaintenanceScreen(state: state, controller: controller)
        else if (recovering)
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      ],
    );
  }
}

class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({
    super.key,
    required this.state,
    required this.controller,
  });

  final MaintenanceState state;
  final MaintenanceController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final window = state.window!;
    final ends = window.endsAt;
    final savedSession = ref.watch(_savedSessionProvider).value == true;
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
                            Icons.build_circle_outlined,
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
                              l10n.maintenanceTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            window.message ?? l10n.maintenanceDefaultMessage,
                            textAlign: TextAlign.center,
                          ),
                          if (ends != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              ends.isAfter(controller.estimatedServerTime)
                                  ? l10n.maintenanceEstimatedEnd(
                                      _time(context, ends, controller),
                                    )
                                  : l10n.maintenanceContinues,
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: state.checking ? null : controller.check,
                            icon: state.checking
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh),
                            label: Text(
                              state.checking
                                  ? l10n.maintenanceChecking
                                  : l10n.maintenanceCheck,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (state.phase == MaintenancePhase.unavailable)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                l10n.maintenanceCheckFailed,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          Text(
                            l10n.maintenanceAutoCheck,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                          if (savedSession)
                            Text(
                              l10n.maintenanceSessionSaved,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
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

class MaintenanceBanner extends StatelessWidget {
  const MaintenanceBanner({
    super.key,
    required this.window,
    required this.controller,
  });

  final MaintenanceWindow window;
  final MaintenanceController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final start = _time(context, window.startsAt!, controller);
    final end = window.endsAt;
    // Cap height under large text scaling and in short landscape windows.
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.32,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: StudentGlassCard(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 4, right: 8),
                      child: Icon(
                        Icons.event_outlined,
                        size: 19,
                        color: AppColors.primary,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.maintenanceScheduled,
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            l10n.maintenanceStarts(start),
                            style: theme.textTheme.bodySmall,
                          ),
                          if (end != null)
                            Text(
                              l10n.maintenanceEstimatedEnd(
                                _time(context, end, controller),
                              ),
                              style: theme.textTheme.bodySmall,
                            ),
                          if (window.message case final message?)
                            Text(message, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Semantics(
                      label: l10n.maintenanceDismiss,
                      child: IconButton(
                        onPressed: controller.dismissSchedule,
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _time(
  BuildContext context,
  DateTime utc,
  MaintenanceController controller,
) {
  final offset = controller.campusOffsetMinutes;
  final wallTime = utc.add(Duration(minutes: offset ?? 0));
  final day = localizedDate(context, wallTime.toIso8601String())!;
  final clock = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay(hour: wallTime.hour, minute: wallTime.minute),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  final magnitude = (offset ?? 0).abs();
  final sign = (offset ?? 0) < 0 ? '−' : '+';
  final mins = (magnitude % 60).toString().padLeft(2, '0');
  final zone = offset == null || offset == 0
      ? 'UTC'
      : controller.campusTimeZone ?? 'UTC$sign${magnitude ~/ 60}:$mins';
  return '$day, $clock ($zone)';
}
