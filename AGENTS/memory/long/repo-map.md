# Карта репозитория UTS-Mobile

Пакет Dart: `flutter_application_1` (`pubspec.yaml`). UI: Flutter, Riverpod, Dio + cookie session, RU/KK/EN.

```text
lib/
  app/                  MaterialApp, navigator, observer
  core/config/          API_BASE_URL, QR_ORIGIN, DATA_SOURCE
  core/constants/       AppColors, assets, storage keys
  core/network/         ApiClient, ApiHandler, cookies
  core/providers/       session, locale, api providers
  features/welcome/     выбор роли (не home по умолчанию)
  features/auth/        login / me / profile / logout
  features/admissions/  приём: программы, анкета, документы, FAQ, календарь, контакты
  features/student/     shell, home, schedule, attendance, profile, syllabus
  l10n/                 arb-исходники
  shared/widgets/       student_glass_card и общие виджеты
docs/architecture.md    слои и сессия
AGENTS.md               UI-правила (корень репо)
```

Внутри feature: `domain` (модели), `data` (API/mock), `application` (Riverpod), `presentation` (экраны).

Платформы: `android/`, `ios/`, `web/`, `windows/`, `linux/`, `macos/`. Тесты: `test/`.
