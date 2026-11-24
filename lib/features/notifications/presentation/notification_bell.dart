import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../application/notifications_providers.dart';
import 'notifications_screen.dart';

/// Колокольчик со значком числа непрочитанных; открывает входящие.
///
/// Если число получить не удалось (нет сети, ошибка), значок просто скрыт —
/// сам колокольчик остаётся рабочим.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final unread = ref.watch(unreadCountProvider).value?.unread ?? 0;
    return IconButton(
      key: const Key('notification-bell'),
      tooltip: unread > 0
          ? l10n.notificationsUnreadBadge(unread)
          : l10n.notificationsTitle,
      color: color,
      onPressed: () => Navigator.of(context).push(notificationsRoute()),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
