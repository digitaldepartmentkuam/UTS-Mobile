import 'dart:math' as math;

import '../../auth/application/auth_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_colors.dart';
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
  static const _actionWidth = 48.0;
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
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final accent = dark ? AppColors.primaryContainer : AppColors.primary;

    return Scaffold(
      backgroundColor: dark ? colors.surface : AppColors.background,
      appBar: UniversalAppBar(
        title: Tooltip(
          message: l10n.notificationsTitle,
          excludeFromSemantics: true,
          child: Text(l10n.notificationsTitle),
        ),
        showNotifications: false,
        showSupport: false,
        centeredActionsWidth: 2 * _actionWidth,
        actions: [
          IconButton(
            key: const Key('notifications-mark-all-read'),
            constraints: const BoxConstraints.tightFor(
              width: _actionWidth,
              height: _actionWidth,
            ),
            visualDensity: VisualDensity.standard,
            color: accent,
            tooltip: l10n.notificationsMarkAllRead,
            onPressed: state.unread > 0 ? controller.markAllRead : null,
            icon: const Icon(Icons.done_all),
          ),
          if (ref.watch(authStateProvider).user?.isApplicant != true)
            IconButton(
              key: const Key('notifications-settings'),
              constraints: const BoxConstraints.tightFor(
                width: _actionWidth,
                height: _actionWidth,
              ),
              visualDensity: VisualDensity.standard,
              color: accent,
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
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            _Filters(state: state, controller: controller),
            Expanded(child: _body(context, l10n, state, controller)),
          ],
        ),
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
      return Padding(
        padding: EdgeInsets.only(
          bottom: FloatingGlassDock.clearance(context, spacing: 0),
        ),
        child: const AppStateView.loading(compact: false),
      );
    }
    if (state.failure != null && state.items.isEmpty) {
      return _fillState(
        AppStateView(
          compact: false,
          scrollable: false,
          icon: Icons.error_outline,
          tone: AppStateTone.error,
          title: l10n.notificationsLoadError,
          actionKey: const Key('notifications-retry'),
          actionLabel: l10n.notificationsRetry,
          onAction: controller.load,
        ),
      );
    }
    final now = DateTime.now().toLocal();
    final items = notificationsNewestFirst(state.items);
    return RefreshIndicator(
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.primaryContainer
          : AppColors.primary,
      onRefresh: controller.load,
      child: state.items.isEmpty
          ? _fillState(
              AppStateView(
                compact: false,
                scrollable: false,
                icon: Icons.notifications_none,
                title: switch (state.scope) {
                  _ when state.category != null =>
                    l10n.notificationsEmptyCategory,
                  NotificationScope.all => l10n.notificationsEmpty,
                  NotificationScope.unread => l10n.notificationsEmptyUnread,
                  NotificationScope.confirm => l10n.notificationsEmptyConfirm,
                },
              ),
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
              itemCount: items.length + (state.loadingMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (index >= items.length) {
                  return const AppStateView.loading();
                }
                final item = items[index];
                final tile = NotificationTile(
                  key: ValueKey(item.idEnc),
                  item: item,
                  onTap: () => _open(item),
                  onConfirm:
                      item.awaitsConfirmation &&
                          ref.read(authStateProvider).user?.isApplicant != true
                      ? () => _confirm(item)
                      : null,
                );
                final date = item.at.toLocal();
                if (index > 0 &&
                    DateUtils.isSameDay(date, items[index - 1].at.toLocal())) {
                  return tile;
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 8),
                      child: Semantics(
                        header: true,
                        child: Text(
                          _dateHeading(context, date, now),
                          key: ValueKey(
                            'notification-day-${DateUtils.dateOnly(date).toIso8601String()}',
                          ),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    tile,
                  ],
                );
              },
            ),
    );
  }

  Widget _fillState(AppStateView state) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: FloatingGlassDock.clearance(context, spacing: 0),
          ),
          child: state,
        ),
      ),
    ),
  );
}

String _dateHeading(BuildContext context, DateTime date, DateTime now) {
  final l10n = AppLocalizations.of(context)!;
  if (DateUtils.isSameDay(date, now)) return l10n.studentUiToday;
  if (DateUtils.isSameDay(date, DateUtils.addDaysToDate(now, -1))) {
    return l10n.notificationsYesterday;
  }
  final locale = Localizations.localeOf(context).toLanguageTag();
  final format = date.year == now.year
      ? DateFormat.MMMMd(locale)
      : DateFormat.yMMMMd(locale);
  return format.format(date);
}

class _Filters extends StatelessWidget {
  const _Filters({required this.state, required this.controller});
  final InboxState state;
  final InboxController controller;

  Future<void> _chooseCategory(BuildContext context) async {
    final selected =
        await showModalBottomSheet<({NotificationCategory? category})>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .85,
          ),
          backgroundColor: Colors.transparent,
          builder: (sheetContext) {
            final l10n = AppLocalizations.of(sheetContext)!;
            final theme = Theme.of(sheetContext);
            final scheme = theme.colorScheme;
            final dark = scheme.brightness == Brightness.dark;
            final accent = dark
                ? AppColors.primaryContainer
                : AppColors.primary;
            const categories = [null, ...NotificationCategory.values];
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: SizedBox(
                height: MediaQuery.sizeOf(sheetContext).height * .85,
                child: StudentGlassCard(
                  // Keep the route's scrim from tinting the sheet through the glass.
                  color: dark
                      ? scheme.surfaceContainerHigh
                      : AppColors.background,
                  borderColor: dark ? scheme.outlineVariant : null,
                  child: SafeArea(
                    // The route handles the top system inset.
                    top: false,
                    minimum: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Center(
                            child: Container(
                              key: const Key(
                                'notification-sections-drag-handle',
                              ),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: dark
                                    ? scheme.outline
                                    : AppColors.dragHandle,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.notificationsSections,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: dark ? scheme.onSurface : AppColors.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          // ListTile paints selection ink on its nearest Material.
                          // Keep that ink inside the scrolling viewport.
                          child: Material(
                            type: MaterialType.transparency,
                            clipBehavior: Clip.hardEdge,
                            child: ListView.builder(
                              key: const Key('notification-category-list'),
                              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                              itemCount: categories.length,
                              itemBuilder: (context, index) {
                                final category = categories[index];
                                final active = category == state.category;
                                return ListTile(
                                  key: ValueKey(
                                    'notification-category-${category?.id ?? -1}',
                                  ),
                                  title: Text(
                                    category == null
                                        ? l10n.notificationsAllSections
                                        : notificationCategoryLabel(
                                            l10n,
                                            category.id,
                                          ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  minTileHeight: kMinInteractiveDimension,
                                  minVerticalPadding: 4,
                                  leading: Icon(
                                    category == null
                                        ? Icons.apps_outlined
                                        : notificationCategoryIcon(category.id),
                                    color: accent,
                                  ),
                                  titleTextStyle: theme.textTheme.bodyLarge,
                                  textColor: dark
                                      ? scheme.onSurface
                                      : AppColors.text,
                                  selected: active,
                                  selectedColor: accent,
                                  selectedTileColor: AppColors.primary
                                      .withValues(alpha: .12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  trailing: active
                                      ? Icon(Icons.check, color: accent)
                                      : null,
                                  onTap: () =>
                                      Navigator.of(sheetContext)
                                          .pop((category: category)),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
    if (context.mounted && selected != null) {
      await controller.setCategory(selected.category);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final glass = dark
        ? scheme.surfaceContainerHighest.withValues(alpha: .62)
        : AppColors.glassSurface;
    final border = dark ? scheme.outlineVariant : AppColors.glassBorder;
    final text = dark ? scheme.onSurface : AppColors.text;
    final labelStyle = Theme.of(context).textTheme.labelLarge!
        .copyWith(color: text, fontWeight: FontWeight.w600);
    const verticalPadding = 8.0;
    const filterShape = StadiumBorder(side: BorderSide());
    final verticalInsets =
        2 * verticalPadding + filterShape.dimensions.vertical;
    final labelHeight = math.max(
      kMinInteractiveDimension - verticalInsets,
      MediaQuery.textScalerOf(context).scale(labelStyle.fontSize!) *
          (labelStyle.height ?? 1.25),
    );
    final filterHeight = labelHeight + verticalInsets;
    final category = state.category;

    ChoiceChip scopeChip(
      Key key,
      String label,
      NotificationScope scope, {
      double? maxLabelWidth,
    }) {
      final selected = state.scope == scope;
      return ChoiceChip(
        key: key,
        label: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: labelHeight,
            maxWidth: maxLabelWidth ?? double.infinity,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              maxLines: 3,
              softWrap: true,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        selected: selected,
        labelStyle: labelStyle.copyWith(
          color: selected ? AppColors.onPrimary : text,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: verticalPadding,
        ),
        labelPadding: EdgeInsets.zero,
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        showCheckmark: false,
        backgroundColor: glass,
        selectedColor: AppColors.primary,
        side: BorderSide(color: selected ? AppColors.primary : border),
        shape: filterShape,
        onSelected: (_) => controller.setScope(scope),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              scopeChip(
                const Key('notifications-filter-all'),
                l10n.notificationsFilterAll,
                NotificationScope.all,
              ),
              Flexible(
                child: LayoutBuilder(
                  builder: (context, constraints) => scopeChip(
                    const Key('notifications-filter-unread'),
                    state.unread > 0
                        ? '${l10n.notificationsFilterUnread} (${state.unread})'
                        : l10n.notificationsFilterUnread,
                    NotificationScope.unread,
                    maxLabelWidth: math.max(
                      0.0,
                      constraints.maxWidth -
                          24 -
                          filterShape.dimensions.horizontal,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const Key('notifications-category-filter'),
                tooltip: l10n.notificationsSections,
                onPressed: () => _chooseCategory(context),
                icon: const Icon(Icons.filter_list),
                style: IconButton.styleFrom(
                  fixedSize: Size(kMinInteractiveDimension, filterHeight),
                  visualDensity: VisualDensity.standard,
                  backgroundColor: category == null ? glass : AppColors.primary,
                  foregroundColor: category != null
                      ? AppColors.onPrimary
                      : dark
                      ? AppColors.primaryContainer
                      : AppColors.primary,
                  shape: filterShape,
                  side: BorderSide(
                    color: category == null ? border : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          if (state.needConfirm > 0 || state.scope == NotificationScope.confirm)
            scopeChip(
              const Key('notifications-filter-confirm'),
              '${l10n.notificationsFilterConfirm} (${state.needConfirm})',
              NotificationScope.confirm,
              maxLabelWidth: math.max(
                0.0,
                MediaQuery.sizeOf(context).width - 64,
              ),
            ),
          if (category != null)
            DecoratedBox(
              decoration: ShapeDecoration(
                color: glass,
                shape: filterShape.copyWith(side: BorderSide(color: border)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 12,
                        top: 6,
                        bottom: 6,
                      ),
                      child: Text(
                        notificationCategoryLabel(l10n, category.id),
                        style: labelStyle,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('notifications-clear-category'),
                    tooltip: l10n.notificationsClearSection,
                    onPressed: () => controller.setCategory(null),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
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
    final theme = Theme.of(context);
    final unread = !item.isRead;
    const primary = AppColors.primary;
    final accent = item.isEmergency ? AppColors.error : primary;
    final secondaryText = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
    );

    return StudentGlassCard(
      color: unread ? AppColors.primaryContainer.withValues(alpha: .62) : null,
      child: Semantics(
        label: unread ? l10n.notificationsFilterUnread : l10n.notificationsRead,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: accent.withValues(alpha: .12),
                  child: Icon(
                    item.isEmergency
                        ? Icons.warning_amber_rounded
                        : notificationCategoryIcon(item.categoryId),
                    color: accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notificationCategoryLabel(l10n, item.categoryId),
                        style: secondaryText?.copyWith(
                          color: primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (item.isEmergency) ...[
                        Text(
                          l10n.notificationsEmergency.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: AppColors.text,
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
                              margin: const EdgeInsetsDirectional.only(
                                start: 8,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      if (item.text.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.text,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.text,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 2,
                        children: [
                          Text(
                            MaterialLocalizations.of(context).formatTimeOfDay(
                              TimeOfDay.fromDateTime(item.at.toLocal()),
                              alwaysUse24HourFormat: true,
                            ),
                            style: secondaryText,
                          ),
                          if (item.from != null)
                            Text(
                              l10n.notificationsFrom(item.from!),
                              style: secondaryText,
                            ),
                          if (item.count > 1)
                            Text(
                              l10n.notificationsCollapsed(item.count),
                              style: secondaryText,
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
      ),
    );
  }
}
