import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/app_expansion_tile.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../../../../shared/widgets/app_state_view.dart';
import '../../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../../shared/widgets/student_glass_card.dart';
import '../../../../../shared/widgets/universal_app_bar.dart';
import '../remote_course_formatters.dart';

class RemoteCoursePage extends StatelessWidget {
  const RemoteCoursePage({
    super.key,
    required this.title,
    required this.child,
    this.showHeaderActions = true,
  });
  final String title;
  final Widget child;
  final bool showHeaderActions;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16);
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surface
          : AppColors.background,
      appBar: UniversalAppBar(
        showNotifications: showHeaderActions,
        showSupport: showHeaderActions,
        toolbarHeight: scale > 22 ? 2 * scale + 16 : kToolbarHeight,
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(top: false, bottom: false, child: child),
    );
  }
}

EdgeInsets remotePagePadding(BuildContext context) =>
    EdgeInsets.fromLTRB(20, 12, 20, FloatingGlassDock.clearance(context));

class RemoteGlassCard extends StatelessWidget {
  const RemoteGlassCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = colors.brightness == Brightness.dark;
    return StudentGlassCard(
      color: dark ? colors.surfaceContainerHigh.withValues(alpha: .85) : null,
      borderColor: dark ? colors.outlineVariant : null,
      child: dark
          ? ListTileTheme.merge(
              iconColor: remoteAccent(context),
              titleTextStyle: theme.textTheme.titleSmall,
              subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              child: child,
            )
          : child,
    );
  }
}

LinearProgressIndicator remoteProgressBar({
  double? value,
  String? label,
  Color color = AppColors.primary,
}) => LinearProgressIndicator(
  value: value,
  semanticsLabel: label,
  minHeight: 6,
  borderRadius: BorderRadius.circular(3),
  color: color,
  backgroundColor: color.withValues(alpha: .16),
);

class RemoteLoadError extends StatelessWidget {
  const RemoteLoadError(this.error, this.retry, {super.key});
  final Object? error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => AppStateView(
    icon: Icons.error_outline,
    title: remoteFailureText(context, error),
    actionLabel: context.l10n.retry,
    onAction: retry,
    tone: AppStateTone.error,
  );
}

class RemoteSection extends StatelessWidget {
  const RemoteSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.expanded = false,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final bool expanded;

  @override
  Widget build(BuildContext context) => RemoteGlassCard(
    child: AppExpansionTile(
      key: PageStorageKey(title),
      leading: Icon(icon, color: remoteAccent(context)),
      iconColor: remoteAccent(context),
      collapsedIconColor: remoteAccent(context),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      initiallyExpanded: expanded,
      expansionAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
