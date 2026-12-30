import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/locale_provider.dart';
import '../../l10n/localization_extensions.dart';
import 'quick_settings_sheet.dart';

class LanguageSelectorButton extends ConsumerWidget {
  const LanguageSelectorButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code =
        ref.watch(localeProvider)?.languageCode ??
        Localizations.localeOf(context).languageCode;
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Center(
        child: Material(
          color: dark ? colors.surfaceContainerHigh : AppColors.glassSurface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const Key('language-selector-button'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              useRootNavigator: true,
              isScrollControlled: true,
              useSafeArea: true,
              showDragHandle: true,
              builder: (_) => const QuickSettingsSheet(closeOnSelection: true),
            ),
            child: Tooltip(
              message: context.l10n.appLanguage,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.language_rounded,
                        size: 20,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        code.toUpperCase(),
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
