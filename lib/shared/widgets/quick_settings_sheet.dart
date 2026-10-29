import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

class QuickSettingsSheet extends ConsumerWidget {
  const QuickSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);

    final languageCode =
        locale?.languageCode ?? Localizations.localeOf(context).languageCode;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.quickSettingsTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 24),

            Text(
              l10n.appLanguage,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 12),

            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ru', label: Text('РУС')),
                ButtonSegment(value: 'kk', label: Text('ҚАЗ')),
                ButtonSegment(value: 'en', label: Text('ENG')),
              ],
              selected: {languageCode},
              onSelectionChanged: (selection) {
                ref
                    .read(localeProvider.notifier)
                    .changeLocale(Locale(selection.first));
              },
            ),

            const SizedBox(height: 24),

            const Divider(),

            const SizedBox(height: 12),

            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.info_outline),
              title: Text('UTS Mobile'),
              subtitle: Text('Университетская мобильная система'),
            ),
          ],
        ),
      ),
    );
  }
}
