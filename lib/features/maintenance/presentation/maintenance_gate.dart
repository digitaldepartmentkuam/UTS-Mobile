import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config_repository.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/api_providers.dart';
import '../../../l10n/localization_extensions.dart';
import '../../../l10n/localized_formatters.dart';
import '../../../shared/widgets/app_state_view.dart';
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
          Scaffold(
            body: AppStateView.loading(
              title: context.l10n.maintenanceChecking,
              compact: false,
            ),
          ),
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
        child: AppStateView(
          compact: false,
          icon: Icons.build_outlined,
          title: l10n.maintenanceTitle,
          description: window.message ?? l10n.maintenanceDefaultMessage,
          actionIcon: Icons.refresh,
          actionLabel: state.checking
              ? l10n.maintenanceChecking
              : l10n.maintenanceCheck,
          onAction: controller.check,
          busy: state.checking,
          details: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ends != null)
                Text(
                  ends.isAfter(controller.estimatedServerTime)
                      ? l10n.maintenanceEstimatedEnd(
                          _time(context, ends, controller),
                        )
                      : l10n.maintenanceContinues,
                  textAlign: TextAlign.center,
                ),
              if (state.phase == MaintenancePhase.unavailable)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.maintenanceCheckFailed,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              Text(l10n.maintenanceAutoCheck, textAlign: TextAlign.center),
              if (savedSession)
                Text(l10n.maintenanceSessionSaved, textAlign: TextAlign.center),
            ],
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
