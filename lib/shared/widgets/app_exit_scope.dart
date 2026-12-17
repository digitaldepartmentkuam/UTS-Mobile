import 'package:flutter/foundation.dart' show kIsWeb;
// Use the app's Material dialog and buttons.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/platform/mobile_host_channel.dart';
import '../../l10n/localization_extensions.dart';
import 'student_glass_card.dart';

/// Confirms Android exit when the current root has no in-app Back action.
class AppExitScope extends StatefulWidget {
  const AppExitScope({
    super.key,
    required this.canPop,
    required this.child,
    this.onPopInvokedWithResult,
    this.onExitConfirmed,
  });

  final bool canPop;
  final Widget child;
  final PopInvokedWithResultCallback<Object?>? onPopInvokedWithResult;
  final VoidCallback? onExitConfirmed;

  static bool isAndroidRoot(BuildContext context) =>
      !kIsWeb &&
      Theme.of(context).platform == TargetPlatform.android &&
      ModalRoute.isFirstOf(context) == true;

  @override
  State<AppExitScope> createState() => _AppExitScopeState();
}

class _AppExitScopeState extends State<AppExitScope> {
  bool _dialogOpen = false;

  Future<void> _confirmExit() async {
    if (_dialogOpen || ModalRoute.isCurrentOf(context) != true) return;
    _dialogOpen = true;
    try {
      final navigator = Navigator.of(context, rootNavigator: true);
      final route = DialogRoute<bool>(
        context: context,
        themes: InheritedTheme.capture(from: context, to: navigator.context),
        builder: _exitDialog,
      );
      final confirmed = await navigator.push(route);
      await route.completed;
      if (!mounted || confirmed != true) return;
      widget.onExitConfirmed?.call();
      await mobileHostChannel.invokeMethod<void>('finishAndRemoveTask');
    } finally {
      _dialogOpen = false;
    }
  }

  Widget _exitDialog(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = colors.brightness == Brightness.dark;
    return Dialog(
      key: const Key('app-exit-dialog'),
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 440),
      child: StudentGlassCard(
        color: dark
            ? colors.surfaceContainerHigh
            : Color.alphaBlend(AppColors.glassSurface, AppColors.background),
        borderColor: dark ? colors.outlineVariant : null,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Icon(
                        Icons.power_settings_new_rounded,
                        color: dark
                            ? AppColors.primaryContainer
                            : AppColors.primary,
                        size: 28,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.appExitTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: dark ? colors.onSurface : AppColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.appExitDescription,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: dark
                              ? colors.onSurfaceVariant
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 8,
                overflowSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(l10n.studentUiCancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                    ),
                    child: Text(l10n.studentUiClose),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final confirmsExit = widget.canPop && AppExitScope.isAndroidRoot(context);
    return PopScope<Object?>(
      canPop: widget.canPop && !confirmsExit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && confirmsExit) {
          _confirmExit();
        } else {
          widget.onPopInvokedWithResult?.call(didPop, result);
        }
      },
      child: widget.child,
    );
  }
}
