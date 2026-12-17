// Use the same Material API as the application theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../l10n/app_localizations.dart';

enum AppStateTone { neutral, error, success }

/// A presentation-only state for a page, section or card.
class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.actionKey,
    this.actionIcon,
    this.onAction,
    this.details,
    this.busy = false,
    this.compact = true,
    this.scrollable = true,
    this.tone = AppStateTone.neutral,
    this.iconColor,
  }) : loading = false;

  const AppStateView.loading({super.key, this.title, this.compact = true})
    : icon = null,
      description = null,
      actionLabel = null,
      actionKey = null,
      actionIcon = null,
      onAction = null,
      details = null,
      busy = false,
      scrollable = true,
      tone = AppStateTone.neutral,
      iconColor = null,
      loading = true;

  final IconData? icon;
  final String? title;
  final String? description;
  final String? actionLabel;
  final Key? actionKey;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final Widget? details;
  final bool busy;
  final bool compact;
  final AppStateTone tone;
  final Color? iconColor;
  final bool loading;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent =
        iconColor ??
        switch (tone) {
          AppStateTone.neutral => colors.primary,
          AppStateTone.error => colors.error,
          AppStateTone.success =>
            theme.brightness == Brightness.dark
                ? AppColors.successContainer
                : AppColors.success,
        };
    final size = compact ? 44.0 : 72.0;
    final heading = title;
    final action = actionLabel;
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                SizedBox.square(
                  dimension: compact ? 24 : 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    semanticsLabel:
                        heading ??
                        AppLocalizations.of(context)?.appStateLoading,
                  ),
                )
              else
                ExcludeSemantics(
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: .10),
                    ),
                    child: Icon(icon, size: compact ? 24 : 32, color: accent),
                  ),
                ),
              if (heading != null) ...[
                SizedBox(height: compact ? 8 : 14),
                Semantics(
                  header: true,
                  child: Text(
                    heading,
                    textAlign: TextAlign.center,
                    style:
                        (compact
                                ? theme.textTheme.titleSmall
                                : theme.textTheme.headlineSmall)
                            ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              if (description case final text?) ...[
                const SizedBox(height: 8),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (action != null) ...[
                SizedBox(height: compact ? 8 : 16),
                FilledButton(
                  key: actionKey,
                  onPressed: busy ? null : onAction,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      if (busy)
                        const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (actionIcon != null)
                        Icon(actionIcon, size: 18),
                      Text(action, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ],
              if (details case final extra?) ...[
                const SizedBox(height: 8),
                DefaultTextStyle.merge(
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                  child: extra,
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (compact || !scrollable) return content;
    return LayoutBuilder(
      builder: (context, constraints) {
        // A scrollable parent already owns scrolling when height is unbounded.
        if (!constraints.hasBoundedHeight) return content;
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: content,
          ),
        );
      },
    );
  }
}
