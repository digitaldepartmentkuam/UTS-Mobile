import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../l10n/app_localizations.dart';
import '../application/notifications_providers.dart';
import '../application/push_controller.dart';
import '../domain/notification_link.dart';
import '../domain/notification_models.dart';
import 'notification_category_ui.dart';
import 'notification_settings_screen.dart';

/// Имя маршрута входящих: по нему оболочка студента понимает, что экран уже открыт.
const kNotificationsRouteName = '/notifications';

Route<void> notificationsRoute() => MaterialPageRoute<void>(
  settings: const RouteSettings(name: kNotificationsRouteName),
  builder: (_) => const NotificationsScreen(),
);

/// Входящие уведомления: те же данные и правила, что у колокольчика на сайте.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) {
        ref.read(inboxProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _open(AppNotification item) {
    ref.read(inboxProvider.notifier).markRead(item);
    final target = resolveNotificationLink(
      item.link,
      trustedHost: Uri.parse(AppConfig.apiBaseUrl).host,
    );
    if (target is! InboxTarget) {
      ref.read(notificationNavigationProvider.notifier).request(target);
    }
  }

  Future<void> _confirm(AppNotification item) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref.read(inboxProvider.notifier).confirm(item);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? l10n.notificationsConfirmed : l10n.notificationsConfirmFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(inboxProvider);
    final controller = ref.read(inboxProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          IconButton(
            key: const Key('notifications-mark-all-read'),
            tooltip: l10n.notificationsMarkAllRead,
            onPressed: state.unread > 0 ? controller.markAllRead : null,
            icon: const Icon(Icons.done_all),
          ),
          IconButton(
            key: const Key('notifications-settings'),
            tooltip: l10n.notificationsSettings,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NotificationSettingsScreen(),
              ),
            ),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: Column(
        children: [
          _Filters(state: state, controller: controller),
          Expanded(child: _body(context, l10n, state, controller)),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    InboxState state,
    InboxController controller,
  ) {
    if (state.loading && state.items.isEmpty) {
      return const AppStateView.loading(compact: false);
    }
    if (state.failure != null && state.items.isEmpty) {
      return AppStateView(
        compact: false,
        icon: Icons.error_outline,
        tone: AppStateTone.error,
        title: l10n.notificationsLoadError,
        actionKey: const Key('notifications-retry'),
        actionLabel: l10n.notificationsRetry,
        onAction: controller.load,
      );
    }
    return RefreshIndicator(
      onRefresh: controller.load,
      child: state.items.isEmpty
          ? CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: FloatingGlassDock.clearance(context, spacing: 0),
                    ),
                    child: AppStateView(
                      compact: false,
                      scrollable: false,
                      icon: Icons.notifications_none,
                      title: switch (state.scope) {
                        NotificationScope.all => l10n.notificationsEmpty,
                        NotificationScope.unread =>
                          l10n.notificationsEmptyUnread,
                        NotificationScope.confirm =>
                          l10n.notificationsEmptyConfirm,
                      },
                    ),
                  ),
                ),
              ],
            )
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                12,
                4,
                12,
                FloatingGlassDock.clearance(context, spacing: 24),
              ),
              itemCount: state.items.length + (state.loadingMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (index >= state.items.length) {
                  return const AppStateView.loading();
                }
                final item = state.items[index];
                return NotificationTile(
                  key: ValueKey(item.idEnc),
                  item: item,
                  onTap: () => _open(item),
                  onConfirm: item.awaitsConfirmation
                      ? () => _confirm(item)
                      : null,
                );
              },
            ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.state, required this.controller});
  final InboxState state;
  final InboxController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          ChoiceChip(
            key: const Key('notifications-filter-all'),
            label: Text(l10n.notificationsFilterAll),
            selected: state.scope == NotificationScope.all,
            onSelected: (_) => controller.setScope(NotificationScope.all),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            key: const Key('notifications-filter-unread'),
            label: Text(
              state.unread > 0
                  ? '${l10n.notificationsFilterUnread} (${state.unread})'
                  : l10n.notificationsFilterUnread,
            ),
            selected: state.scope == NotificationScope.unread,
            onSelected: (_) => controller.setScope(NotificationScope.unread),
          ),
          if (state.needConfirm > 0 ||
              state.scope == NotificationScope.confirm) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              key: const Key('notifications-filter-confirm'),
              label: Text(
                '${l10n.notificationsFilterConfirm} (${state.needConfirm})',
              ),
              selected: state.scope == NotificationScope.confirm,
              onSelected: (_) => controller.setScope(NotificationScope.confirm),
            ),
          ],
          const SizedBox(width: 8),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              key: const Key('notifications-category-filter'),
              value: state.category?.id ?? -1,
              items: [
                DropdownMenuItem(
                  value: -1,
                  child: Text(l10n.notificationsAllSections),
                ),
                for (final c in NotificationCategory.values)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(notificationCategoryLabel(l10n, c.id)),
                  ),
              ],
              onChanged: (id) =>
                  controller.setCategory(NotificationCategory.fromId(id)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Одно уведомление в списке.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.item,
    required this.onTap,
    this.onConfirm,
  });

  final AppNotification item;
  final VoidCallback onTap;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final unread = !item.isRead;
    final accent = item.isEmergency
        ? scheme.error
        : item.isHigh
        ? scheme.tertiary
        : scheme.primary;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: unread
          ? scheme.primaryContainer.withValues(alpha: .35)
          : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: item.isEmergency
              ? scheme.error
              : scheme.outlineVariant.withValues(alpha: .6),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: accent.withValues(alpha: .12),
                child: Icon(
                  item.isEmergency
                      ? Icons.warning_amber_rounded
                      : notificationCategoryIcon(item.categoryId),
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (item.isEmergency) ...[
                          Text(
                            l10n.notificationsEmergency.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: scheme.error,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            item.title,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  fontWeight: unread
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                          ),
                        ),
                        if (unread)
                          Container(
                            key: const Key('notification-unread-dot'),
                            width: 9,
                            height: 9,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    if (item.text.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.text,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Text(
                          formatNotificationTime(item.at),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        if (item.from != null)
                          Text(
                            l10n.notificationsFrom(item.from!),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        if (item.count > 1)
                          Text(
                            l10n.notificationsCollapsed(item.count),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                    if (onConfirm != null) ...[
                      const SizedBox(height: 8),
                      FilledButton.tonal(
                        key: Key('notification-confirm-${item.idEnc}'),
                        onPressed: onConfirm,
                        child: Text(l10n.notificationsConfirm),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `дд.мм.гггг чч:мм` по местному времени устройства.
String formatNotificationTime(DateTime at) {
  final t = at.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(t.day)}.${two(t.month)}.${t.year} ${two(t.hour)}:${two(t.minute)}';
}
