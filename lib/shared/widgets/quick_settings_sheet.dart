import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/locale_provider.dart';
import '../../l10n/localization_extensions.dart';

class QuickSettingsSheet extends ConsumerWidget {
  const QuickSettingsSheet({super.key, this.closeOnSelection = false});

  final bool closeOnSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code =
        ref.watch(localeProvider)?.languageCode ??
        Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.appLanguage,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            for (final (value, name) in const [
              ('kk', 'Қазақша'),
              ('ru', 'Русский'),
              ('en', 'English'),
            ]) ...[
              Material(
                color: code == value
                    ? (dark
                          ? colors.primaryContainer
                          : AppColors.primaryContainer)
                    : (dark
                          ? colors.surfaceContainerHigh
                          : AppColors.glassSurface),
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  key: ValueKey('language-$value'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  selected: code == value,
                  leading: Icon(Icons.language_rounded, color: colors.primary),
                  title: Text(name),
                  trailing: Icon(
                    code == value
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked,
                    color: code == value
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                  onTap: () async {
                    await ref
                        .read(localeProvider.notifier)
                        .changeLocale(Locale(value));
                    if (context.mounted && closeOnSelection) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
