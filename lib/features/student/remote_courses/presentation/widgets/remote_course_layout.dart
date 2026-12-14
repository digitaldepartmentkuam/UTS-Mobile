import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/app_expansion_tile.dart';

import '../../../../../l10n/localization_extensions.dart';
import '../../../../../shared/widgets/app_state_view.dart';
import '../../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../../shared/widgets/student_glass_card.dart';
import '../../../../../shared/widgets/universal_app_bar.dart';
import '../remote_course_formatters.dart';

class RemoteCoursePage extends StatelessWidget {
  const RemoteCoursePage({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16);
    return Scaffold(
      appBar: UniversalAppBar(
        toolbarHeight: scale > 22 ? 2 * scale + 16 : kToolbarHeight,
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(top: false, bottom: false, child: child),
    );
  }
}

EdgeInsets remotePagePadding(BuildContext context) =>
    EdgeInsets.fromLTRB(16, 12, 16, FloatingGlassDock.clearance(context));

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
  Widget build(BuildContext context) => StudentGlassCard(
    child: AppExpansionTile(
      key: PageStorageKey(title),
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      initiallyExpanded: expanded,
      expansionAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
