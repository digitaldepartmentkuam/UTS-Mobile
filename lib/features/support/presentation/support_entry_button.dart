import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../l10n/localization_extensions.dart';
import '../application/support_providers.dart';
import 'support_hub_screen.dart';

/// Кнопка «Служба поддержки» в шапке рядом с колокольчиком: число непрочитанных
/// ответов колл-центра и вход в раздел. Если число получить не удалось, значок
/// скрыт. Размер и цвет те же, что у колокольчика.
class SupportEntryButton extends ConsumerWidget {
  const SupportEntryButton({super.key, this.color = AppColors.primary});

  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final unread = ref.watch(supportStateProvider).value?.unread ?? 0;
    return IconButton(
      key: const Key('support-entry'),
      tooltip: unread > 0
          ? l10n.supportUnreadSemantics(unread)
          : l10n.supportTitle,
      color: color,
      visualDensity: VisualDensity.standard,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      onPressed: () => Navigator.of(context).push(supportRoute()),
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
        child: const Icon(Icons.support_agent_outlined, size: 26),
      ),
    );
  }
}

/// Строка «Служба поддержки» в профиле (с числом непрочитанных ответов).
class SupportProfileTile extends ConsumerWidget {
  const SupportProfileTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final unread = ref.watch(supportStateProvider).value?.unread ?? 0;
    return ListTile(
      key: const Key('profile-support'),
      leading: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: AppColors.error,
        textColor: Colors.white,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.support_agent_outlined),
      ),
      title: Text(l10n.supportTitle),
      subtitle: Text(l10n.supportHubChatSubtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(supportRoute()),
    );
  }
}
