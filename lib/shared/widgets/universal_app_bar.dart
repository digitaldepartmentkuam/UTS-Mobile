import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/notifications/presentation/notification_bell.dart';
import 'package:flutter_application_1/features/support/presentation/support_entry_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared page header. Student actions follow the confirmed session, not the route.
class UniversalAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const UniversalAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const [],
    this.toolbarHeight = kToolbarHeight,
    this.showNotifications = true,
    this.showSupport = true,
    this.centeredActionsWidth,
    this.transparentOverlay = false,
  });

  final Widget title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final double toolbarHeight;
  final bool showNotifications;
  final double? centeredActionsWidth;
  final bool transparentOverlay;

  /// The headset button next to the bell; the support screens turn it off.
  final bool showSupport;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = showNotifications || showSupport
        ? ref.watch(authStateProvider)
        : null;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = dark ? theme.colorScheme.surface : AppColors.background;
    final foreground = transparentOverlay
        ? Colors.white
        : dark
        ? theme.colorScheme.onSurface
        : AppColors.text;
    final isStudent =
        auth?.status == AuthStatus.authenticated &&
        auth?.user?.hasMobileAccess == true;
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: true,
      titleSpacing: 0,
      toolbarHeight: toolbarHeight,
      leadingWidth: centeredActionsWidth ?? 60,
      actionsPadding: EdgeInsets.zero,
      title: DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: title,
      ),
      titleTextStyle: theme.textTheme.titleMedium?.copyWith(
        color: foreground,
        fontWeight: FontWeight.w800,
      ),
      foregroundColor: foreground,
      systemOverlayStyle: dark || transparentOverlay
          ? SystemUiOverlayStyle.light
          : null,
      backgroundColor: transparentOverlay
          ? Colors.transparent
          : background.withValues(alpha: .80),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace: transparentOverlay
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary.withValues(alpha: .13),
                    AppColors.primary.withValues(alpha: .05),
                    background.withValues(alpha: .05),
                  ],
                ),
              ),
            ),
      leading: Builder(
        builder: (buttonContext) {
          if (onBack == null && ModalRoute.canPopOf(buttonContext) != true) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _HeaderAction(
                key: const Key('universal-header-back'),
                icon: Icons.chevron_left_rounded,
                tooltip: MaterialLocalizations.of(buttonContext)
                    .backButtonTooltip,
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
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showSupport && auth?.user?.isApplicant != true)
                  const SupportEntryButton(),
                const NotificationBell(),
              ],
            ),
          )
        else if (actions.isEmpty)
          SizedBox(width: centeredActionsWidth ?? 60),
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
          child: Icon(icon, color: AppColors.primary, size: 24),
        ),
      ),
    ),
  );
}
