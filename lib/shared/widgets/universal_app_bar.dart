import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';

/// Supplies optional header actions from the application's widget composition.
class UniversalAppBarActions extends InheritedWidget {
  const UniversalAppBarActions({
    super.key,
    this.notifications,
    this.support,
    required super.child,
  });

  final WidgetBuilder? notifications;
  final WidgetBuilder? support;

  static UniversalAppBarActions? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UniversalAppBarActions>();

  @override
  bool updateShouldNotify(UniversalAppBarActions oldWidget) =>
      notifications != oldWidget.notifications || support != oldWidget.support;
}

/// Below it a [UniversalAppBar] only keeps its place: one header shared by several pages
/// is drawn there instead.
class SharedHeaderScope extends InheritedWidget {
  const SharedHeaderScope({super.key, required super.child});

  static bool covers(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SharedHeaderScope>() != null;

  @override
  bool updateShouldNotify(SharedHeaderScope oldWidget) => false;
}

class UniversalAppBar extends StatelessWidget implements PreferredSizeWidget {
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
    this.fadeBack = false,
  });

  final Widget title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final double toolbarHeight;
  final bool showNotifications;
  final double? centeredActionsWidth;
  final bool transparentOverlay;

  /// The back button comes and goes smoothly, for a header whose page changes under it.
  final bool fadeBack;

  /// The headset button next to the bell; the support screens turn it off.
  final bool showSupport;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    if (SharedHeaderScope.covers(context)) {
      return SizedBox(
        height: MediaQuery.paddingOf(context).top + toolbarHeight,
      );
    }
    final scope = showNotifications || showSupport
        ? UniversalAppBarActions.maybeOf(context)
        : null;
    final support = showSupport ? scope?.support : null;
    final notifications = showNotifications ? scope?.notifications : null;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = dark ? theme.colorScheme.surface : AppColors.background;
    final foreground = transparentOverlay
        ? Colors.white
        : dark
        ? theme.colorScheme.onSurface
        : AppColors.text;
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
          final hidden =
              onBack == null && ModalRoute.canPopOf(buttonContext) != true;
          final button = hidden
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _HeaderAction(
                      key: const Key('universal-header-back'),
                      icon: Icons.chevron_left_rounded,
                      tooltip: MaterialLocalizations.of(buttonContext)
                          .backButtonTooltip,
                      onPressed:
                          onBack ??
                          () => Navigator.of(buttonContext).maybePop(),
                    ),
                  ),
                );
          if (!fadeBack || MediaQuery.disableAnimationsOf(buttonContext)) {
            return button;
          }
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: button,
          );
        },
      ),
      actions: [
        ...actions,
        if (support != null || notifications != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (support != null) Builder(builder: support),
                if (notifications != null) Builder(builder: notifications),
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
