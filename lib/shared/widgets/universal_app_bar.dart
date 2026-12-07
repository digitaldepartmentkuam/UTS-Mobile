import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared page header. Student actions follow the confirmed session, not the route.
class UniversalAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const UniversalAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const [],
    this.toolbarHeight = kToolbarHeight,
  });

  final Widget title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final double toolbarHeight;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final isStudent =
        auth.status == AuthStatus.authenticated && auth.user?.isStudent == true;
    final locale = Localizations.localeOf(context).languageCode;
    final backLabel = switch (locale) {
      'kk' => 'Артқа',
      'en' => 'Back',
      _ => 'Назад',
    };
    final notificationLabel = switch (locale) {
      'kk' => 'Хабарландырулар',
      'en' => 'Notifications',
      _ => 'Уведомления',
    };
    final inDevelopment = switch (locale) {
      'kk' => 'Әзірленуде',
      'en' => 'In development',
      _ => 'В разработке',
    };

    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: true,
      titleSpacing: 0,
      toolbarHeight: toolbarHeight,
      title: DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: title,
      ),
      titleTextStyle: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: AppColors.text, fontWeight: FontWeight.w800),
      backgroundColor: AppColors.background.withValues(alpha: .80),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: .13),
              AppColors.primary.withValues(alpha: .05),
              AppColors.background.withValues(alpha: .05),
            ],
          ),
        ),
      ),
      leading: Builder(
        builder: (buttonContext) {
          if (onBack == null && !Navigator.of(buttonContext).canPop()) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Center(
              child: _HeaderAction(
                key: const Key('universal-header-back'),
                icon: Icons.arrow_back_ios_new_rounded,
                tooltip: backLabel,
                onPressed:
                    onBack ?? () => Navigator.of(buttonContext).maybePop(),
              ),
            ),
          );
        },
      ),
      actions: [
        ...actions,
        if (isStudent)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: _HeaderAction(
                key: const Key('universal-header-notifications'),
                icon: Icons.notifications_none_rounded,
                tooltip: notificationLabel,
                onPressed: () {
                  final messenger = ScaffoldMessenger.of(context);
                  messenger.hideCurrentSnackBar();
                  messenger.showSnackBar(
                    SnackBar(content: Text(inDevelopment)),
                  );
                },
              ),
            ),
          )
        else if (actions.isEmpty)
          const SizedBox(width: 56),
      ],
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.glassSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.glassBorder),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onPressed,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Tooltip(
          message: tooltip,
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
      ),
    ),
  );
}
