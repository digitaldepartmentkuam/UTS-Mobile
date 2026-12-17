import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/constants/app_storage_keys.dart';

class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() => null;

  Future<void> loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString(AppStorageKeys.locale);

    if (!ref.mounted || state != null || languageCode == null) return;

    if (['ru', 'kk', 'en'].contains(languageCode)) {
      state = Locale(languageCode);
    }
  }

  Future<void> changeLocale(Locale locale) async {
    state = locale;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppStorageKeys.locale, locale.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(
  LocaleNotifier.new,
);
