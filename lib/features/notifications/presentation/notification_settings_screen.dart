import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../application/notifications_providers.dart';
import '../application/push_controller.dart';
import '../domain/notification_models.dart';
import '../domain/notifications_repository.dart';
import 'notification_category_ui.dart';

/// Настройки уведомлений: те же, что на сайте (хранятся на сервере и общие для
/// сайта и телефона) — разделы, режим push и тихие часы.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final prefs = ref.watch(notificationPrefsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l10n.notificationsSettings),
        showNotifications: false,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: prefs.when(
          loading: () => Padding(
            padding: EdgeInsets.only(
              bottom: FloatingGlassDock.clearance(context),
            ),
            child: const AppStateView.loading(compact: false),
          ),
          error: (_, _) => Padding(
            padding: EdgeInsets.only(
              bottom: FloatingGlassDock.clearance(context),
            ),
            child: AppStateView(
              compact: false,
              icon: Icons.error_outline,
              tone: AppStateTone.error,
              title: l10n.notificationSettingsLoadFailed,
              actionLabel: l10n.notificationsRetry,
              onAction: () => ref.invalidate(notificationPrefsProvider),
            ),
          ),
          data: (value) => _Body(prefs: value),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.prefs});
  final NotificationPrefs prefs;

  void _failed(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.notificationSettingsSaveFailed)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(notificationPrefsProvider.notifier);
    final theme = Theme.of(context);
    final known = {for (final c in NotificationCategory.values) c.id};
    final sections = [
      for (final id in prefs.categories.toSet())
        if (known.contains(id)) id,
    ];

    return ListView(
      key: const Key('notification-settings-list'),
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        FloatingGlassDock.clearance(context, spacing: 32),
      ),
      children: [
        _Header(l10n.notificationSettingsSections, theme),
        _Hint(l10n.notificationSettingsSectionsHint),
        for (final group in NotificationSettingsGroup.values)
          if (sections.any((id) => notificationSettingsGroup(id) == group)) ...[
            _Header(group.label(l10n), theme),
            StudentGlassCard(
              child: Column(
                children: [
                  for (final id in sections.where(
                    (id) => notificationSettingsGroup(id) == group,
                  ))
                    if (!prefs.canMute(id))
                      ListTile(
                        key: Key('notification-section-$id'),
                        leading: Icon(
                          notificationCategoryIcon(id),
                          color: AppColors.primary,
                        ),
                        title: Text(notificationCategoryLabel(l10n, id)),
                        subtitle: Text(l10n.notificationAlwaysOn),
                        trailing: Icon(
                          Icons.lock_outline,
                          color: AppColors.primary,
                          semanticLabel: l10n.notificationAlwaysOn,
                        ),
                      )
                    else
                      SwitchListTile(
                        key: Key('notification-section-$id'),
                        secondary: Icon(notificationCategoryIcon(id)),
                        title: Text(notificationCategoryLabel(l10n, id)),
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        activeThumbColor: AppColors.primary,
                        value: !prefs.isMuted(id),
                        onChanged: (on) async {
                          final ok = await controller.setMuted(id, muted: !on);
                          if (!ok && context.mounted) _failed(context);
                        },
                      ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 8),
        StudentGlassCard(
          child: Column(
            children: [
              _Header(
                l10n.notificationSettingsPush,
                theme,
                icon: Icons.smartphone,
              ),
              _Hint(l10n.notificationSettingsPushHint),
              const _DeviceSwitch(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.notificationSettingsDevices(prefs.pushDevices),
                  key: const Key('notification-devices-count'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              RadioGroup<PushMode>(
                groupValue: prefs.pushMode,
                onChanged: (mode) async {
                  if (mode == null) return;
                  final ok = await controller.setPushMode(mode);
                  if (!ok && context.mounted) _failed(context);
                },
                child: Column(
                  children: [
                    RadioListTile<PushMode>(
                      key: const Key('notification-mode-instant'),
                      value: PushMode.instant,
                      title: Text(l10n.notificationSettingsPushInstant),
                    ),
                    RadioListTile<PushMode>(
                      key: const Key('notification-mode-digest'),
                      value: PushMode.digest,
                      title: Text(
                        l10n.notificationSettingsPushDigest(
                          _hour(prefs.digestHour),
                        ),
                      ),
                    ),
                    RadioListTile<PushMode>(
                      key: const Key('notification-mode-off'),
                      value: PushMode.off,
                      title: Text(l10n.notificationSettingsPushOff),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        StudentGlassCard(
          child: Column(
            children: [
              SwitchListTile(
                key: const Key('notification-quiet-switch'),
                secondary: const Icon(Icons.bedtime_outlined),
                title: Text(l10n.notificationSettingsQuietHours),
                subtitle: Text(l10n.notificationSettingsQuietHint),
                value: prefs.quietEnabled,
                dense: true,
                activeThumbColor: AppColors.primary,
                onChanged: (on) async {
                  final ok = await controller.setQuietEnabled(on);
                  if (!ok && context.mounted) _failed(context);
                },
              ),
              if (prefs.quietEnabled)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked =
                          constraints.maxWidth <
                          MediaQuery.textScalerOf(context).scale(24) * 6 + 60;
                      final width = stacked
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 28) / 2;
                      return Flex(
                        direction: stacked ? Axis.vertical : Axis.horizontal,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: width,
                            child: _TimeTile(
                              key: const Key('notification-quiet-from'),
                              label: l10n.notificationSettingsQuietFrom,
                              minutes: prefs.quietFrom,
                              onPicked: (m) async {
                                final ok = await controller.setQuietRange(
                                  from: m,
                                  to: prefs.quietTo,
                                );
                                if (!ok && context.mounted) _failed(context);
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: ExcludeSemantics(
                              child: Icon(
                                stacked
                                    ? Icons.arrow_downward_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _TimeTile(
                              key: const Key('notification-quiet-to'),
                              label: l10n.notificationSettingsQuietTo,
                              minutes: prefs.quietTo,
                              onPicked: (m) async {
                                final ok = await controller.setQuietRange(
                                  from: prefs.quietFrom,
                                  to: m,
                                );
                                if (!ok && context.mounted) _failed(context);
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}

/// «На этом устройстве» + «Проверить»: включает push на этом телефоне.
class _DeviceSwitch extends ConsumerStatefulWidget {
  const _DeviceSwitch();

  @override
  ConsumerState<_DeviceSwitch> createState() => _DeviceSwitchState();
}

class _DeviceSwitchState extends ConsumerState<_DeviceSwitch>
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

  /// Back from the system settings: the permission may have changed there.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref.read(pushControllerProvider.notifier).refreshPermission().then((_) {
      if (mounted) ref.read(notificationPrefsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = ref.watch(pushControllerProvider);
    final push = ref.read(pushControllerProvider.notifier);
    final theme = Theme.of(context);

    if (status == PushStatus.unavailable) {
      return _Hint(
        l10n.notificationSettingsUnavailable,
        key: const Key('notification-push-unavailable'),
      );
    }

    return Column(
      children: [
        SwitchListTile(
          key: const Key('notification-device-switch'),
          title: Text(l10n.notificationSettingsThisDevice),
          value: status == PushStatus.on,
          dense: true,
          activeThumbColor: AppColors.primary,
          onChanged: (on) async {
            if (on) {
              await push.enable();
            } else {
              await push.disable();
            }
            if (!mounted) return;
            await ref.read(notificationPrefsProvider.notifier).refresh();
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: OutlinedButton(
              key: const Key('notification-test-push'),
              onPressed: status == PushStatus.on
                  ? () => _test(context, ref)
                  : null,
              child: Text(l10n.notificationSettingsCheck),
            ),
          ),
        ),
        if (status == PushStatus.denied) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              l10n.notificationSettingsPermissionDenied,
              key: const Key('notification-push-denied'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton.icon(
                key: const Key('notification-open-settings'),
                onPressed: push.openSettings,
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: Text(l10n.notificationSettingsOpenSettings),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _test(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      final delivered = await ref
          .read(notificationsRepositoryProvider)
          .sendTestPush();
      message = delivered
          ? l10n.notificationSettingsTestSent
          : l10n.notificationSettingsTestFailed;
    } on NotificationsFailure {
      message = l10n.notificationSettingsTestFailed;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    super.key,
    required this.label,
    required this.minutes,
    required this.onPicked,
  });

  final String label;
  final int minutes;
  final ValueChanged<int> onPicked;

  @override
  Widget build(BuildContext context) {
    String two(int v) => v.toString().padLeft(2, '0');
    return Material(
      color: AppColors.primary.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(alwaysUse24HourFormat: true),
              child: child!,
            ),
          );
          if (picked != null) onPicked(picked.hour * 60 + picked.minute);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                '${two(minutes ~/ 60)}:${two(minutes % 60)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text, this.theme, {this.icon});
  final String text;
  final ThemeData theme;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Row(
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppColors.textSecondary),
    ),
  );
}
