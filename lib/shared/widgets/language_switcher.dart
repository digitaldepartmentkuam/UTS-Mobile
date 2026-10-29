import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/locale_provider.dart';

class LanguageSwitcher extends ConsumerWidget {
  const LanguageSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    final selectedLanguage =
        locale?.languageCode ?? Localizations.localeOf(context).languageCode;

    return PopupMenuButton<String>(
      tooltip: 'Выбрать язык',
      icon: const Icon(Icons.language),
      initialValue: selectedLanguage,
      onSelected: (language) {
        ref.read(localeProvider.notifier).changeLocale(Locale(language));
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'ru', child: Text('Русский')),
        PopupMenuItem(value: 'kk', child: Text('Қазақша')),
        PopupMenuItem(value: 'en', child: Text('English')),
      ],
    );
  }
}
