import 'package:flutter/material.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';

class GlobalSettingsButton extends StatelessWidget {
  const GlobalSettingsButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Material(
      color: AppColors.primary,
      shape: const CircleBorder(),
      elevation: 4,
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: l10n.settingsTitle,
        onPressed: onPressed,
        icon: const Icon(Icons.settings_outlined, color: Colors.white),
        iconSize: 24,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      ),
    );
  }
}
