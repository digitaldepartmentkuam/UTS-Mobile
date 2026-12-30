import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../application/notifications_providers.dart';
import 'notifications_screen.dart';

/// Колокольчик со значком числа непрочитанных; открывает входящие.
///
/// Если число получить не удалось (нет сети, ошибка), значок просто скрыт —
/// сам колокольчик остаётся рабочим.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final unread = ref.watch(unreadCountProvider).value?.unread ?? 0;
    return IconButton(
      key: const Key('notification-bell'),
      tooltip: unread > 0
          ? l10n.notificationsUnreadBadge(unread)
          : l10n.notificationsTitle,
      color: AppColors.primary,
      visualDensity: VisualDensity.standard,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      onPressed: () => Navigator.of(context).push(notificationsRoute()),
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: AppColors.error,
        textColor: Colors.white,
        offset: const Offset(4, -10),
        label: ExcludeSemantics(
          child: Text(
            unread > 99 ? '99+' : '$unread',
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.25),
          ),
        ),
        child: const Icon(Icons.notifications_outlined, size: 26),
      ),
    );
  }
}
