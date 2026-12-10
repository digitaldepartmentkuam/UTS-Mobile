# UTS_MOBILE.skill

Рабочие правила агента в репозитории UTS-Mobile.

## Источники

- Этот репозиторий: `lib/`, `docs/architecture.md`, корневой `AGENTS.md`.
- Бэкенд: `C:\Users\Islam\Desktop\KUAM\UTS-MS`, ветка `staging`.
- Запросы идут на **gateway**, не на порт отдельного микросервиса.

## Поток изменения

1. Найти экран в `AGENTS/retrieval/screens.md`.
2. Найти путь в `AGENTS/retrieval/api-contracts.md` и репозиторий `lib/features/**/data/`.
3. Сверить путь и JSON-поля с контроллером UTS-MS (таблица в `memory/long/uts-ms-link.md`).
4. Менять domain-модель и UI вместе. Mock оставлять только там, где уже есть `DataSource`.
5. Локализация: строки в `lib/l10n/app_*.arb`, затем `flutter gen-l10n`.
6. Не коммитить секреты, cookie, `.env`.

## Запуск против локального gateway

```powershell
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:5000 --dart-define=DATA_SOURCE=api --dart-define=QR_ORIGIN=http://localhost:5173
```

Смена `dart-define` требует полного перезапуска, не hot reload.

## Границы

- Заявления абитуриента, FAQ, документы, стоимость, календарь приёма в приложении в основном локальные/mock. Публичный каталог программ — единственный admissions-API (`/api/admissions/public/programs`).
- Регистрация абитуриента: `POST /api/auth/applicant/register` (admin-api). После неё сессия студента не выдаётся автоматически — смотреть `applicant_entry` / signup flow.
- `MaterialApp.home` сейчас `LoginScreen` (`lib/app/app.dart`). `WelcomeScreen` есть, но не является home.
