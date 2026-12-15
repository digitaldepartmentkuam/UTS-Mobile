import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/notifications/presentation/notification_bell.dart';
import '../features/support/presentation/support_entry_button.dart';
import '../shared/widgets/universal_app_bar.dart';

class AppHeaderActions extends ConsumerWidget {
  const AppHeaderActions({super.key, required this.child});

  final Widget child;

  static Widget _notifications(BuildContext context) =>
      const NotificationBell();

  static Widget _support(BuildContext context) => const SupportEntryButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasAccess = ref.watch(
      authStateProvider.select(
        (auth) =>
            auth.status == AuthStatus.authenticated &&
            auth.user?.hasMobileAccess == true,
      ),
    );
    return UniversalAppBarActions(
      notifications: hasAccess ? _notifications : null,
      support: hasAccess ? _support : null,
      child: child,
    );
  }
}
