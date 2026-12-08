# Start here — UTS-Mobile

1. `README.md` приложения и `docs/architecture.md`.
2. `AGENTS.md` в корне — UI-токены, док, локализация. Генерируемые `lib/l10n/app_localizations*.dart` не править руками (`flutter gen-l10n`).
3. `lib/core/config/app_config.dart` — `API_BASE_URL` (по умолчанию `https://uts.kuam.kz`).
4. `lib/core/config/data_source.dart` — `DATA_SOURCE=mock|api`. По умолчанию **mock**. Влияет только на каталог программ приёма. Auth, расписание, посещаемость, анкета, силлабус всегда ходят на сервер.
5. HTTP только через `ApiHandler` / `apiHandlerProvider`. Свой Dio в feature не создавать.
6. Новый user-scoped provider добавить в `invalidateUserSessionCache`.
7. Контракт сверять с UTS-MS: `UTS.Gateway/appsettings.json` и контроллер сервиса. Карта связи — `memory/long/uts-ms-link.md`.
8. Локальный стенд UTS-MS: `docs/db/test-env` в UTS-MS, gateway `http://127.0.0.1:5000`, учётка `devadmin` / `default` (студент: `student1` / `default`).
9. Staging-деплой бэкенда: ветка `staging`, playbook `UTS-MS/docs/railway-staging.md`.
