/// Код языка, который понимает сервер уведомлений (`ru` / `kz` / `en`).
///
/// В приложении казахский — `kk`, на сервере — `kz`. Без этого сопоставления
/// тексты уведомлений и push приходили бы на русском.
String notificationsServerLang(String? appLanguageCode) =>
    switch (appLanguageCode) {
      'kk' => 'kz',
      'en' => 'en',
      _ => 'ru',
    };
