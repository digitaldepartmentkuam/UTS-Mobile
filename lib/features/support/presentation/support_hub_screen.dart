import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../l10n/localization_extensions.dart';
import '../../../shared/widgets/student_glass_card.dart';
import '../../../shared/widgets/universal_app_bar.dart';
import '../../admissions/contacts/presentation/contacts_screen.dart';
import '../../admissions/faq/presentation/faq_screen.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_route_scope.dart';
import '../../notifications/domain/notification_link.dart';
import '../application/support_providers.dart';
import 'support_chat_screen.dart';

/// Имя маршрута: по нему оболочка студента понимает, что экран уже открыт.
const kSupportRouteName = '/support';

Route<void> supportRoute() => MaterialPageRoute<void>(
  settings: const RouteSettings(name: kSupportRouteName),
  builder: (_) => const SupportHubScreen(),
);

Route<void> supportChatRoute() => MaterialPageRoute<void>(
  settings: const RouteSettings(name: '/support/chat'),
  builder: (_) => const SupportChatScreen(signedOut: SupportHubScreen()),
);

/// «Служба поддержки»: частые вопросы, чат с колл-центром и телефон.
///
/// Вопросы — те же, что видит абитуриент (раздел приёма). Писать в чат может
/// только вошедший в аккаунт: без входа остаются вопросы и контакты.
class SupportHubScreen extends ConsumerWidget {
  const SupportHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final signedIn =
        ref.watch(authStateProvider).status == AuthStatus.authenticated;
    final support = signedIn ? ref.watch(supportStateProvider) : null;
    final state = support?.value;
    final phone = state?.callCenterPhone ?? '';
    final hours = state?.workingHours ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l10n.supportTitle),
        showSupport: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _HubTile(
              tileKey: const Key('support-hub-faq'),
              icon: Icons.help_outline_rounded,
              title: l10n.supportHubFaqTitle,
              subtitle: l10n.supportHubFaqSubtitle,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const FaqScreen()),
              ),
            ),
            const SizedBox(height: 10),
            if (signedIn)
              _HubTile(
                tileKey: const Key('support-hub-chat'),
                icon: Icons.chat_bubble_outline_rounded,
                title: l10n.supportHubChatTitle,
                subtitle: state != null && !state.enabled
                    ? l10n.supportHubChatOff
                    : l10n.supportHubChatSubtitle,
                unread: state?.unread ?? 0,
                onTap: () => Navigator.of(context).push(supportChatRoute()),
              )
            else ...[
              _HubTile(
                tileKey: const Key('support-hub-chat'),
                icon: Icons.chat_bubble_outline_rounded,
                title: l10n.supportHubChatTitle,
                subtitle: l10n.supportHubChatSignIn,
                onTap: () => Navigator.of(context).push(
                  LoginRouteScope.routeOf(
                    context,
                    initialNotificationTarget: const SupportTarget(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _HubTile(
                tileKey: const Key('support-hub-contacts'),
                icon: Icons.support_agent_outlined,
                title: l10n.contactsTitle,
                subtitle: l10n.contactsSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ContactsScreen(),
                  ),
                ),
              ),
            ],
            if (signedIn && phone.isNotEmpty) ...[
              const SizedBox(height: 10),
              _HubTile(
                tileKey: const Key('support-hub-call'),
                icon: Icons.phone_outlined,
                title: l10n.supportHubCallTitle,
                subtitle: phone,
                onTap: () => _call(phone),
              ),
            ],
            if (hours.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                l10n.supportHubHours(hours),
                key: const Key('support-hub-hours'),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ],
            if (support != null && support.hasError) ...[
              const SizedBox(height: 14),
              Text(
                l10n.supportHubLoadFailed,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Future<void> _call(String phone) {
    final dial = phone.replaceAll(RegExp(r'[^\d+]'), '');
    return launchUrl(Uri(scheme: 'tel', path: dial));
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.tileKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.unread = 0,
  });

  final Key tileKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int unread;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    child: ListTile(
      key: tileKey,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: unread > 0
          ? Semantics(
              label: context.l10n.supportUnreadSemantics(unread),
              child: Badge(
                label: Text(unread > 99 ? '99+' : '$unread'),
                child: const Icon(Icons.chevron_right),
              ),
            )
          : const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}
