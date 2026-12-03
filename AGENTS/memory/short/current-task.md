# Текущий контекст (2026-12-02)

- Бэкенд UTS-MS: ветка `staging` запушена (`origin/staging`). Локальный стек `uts-test` поднимался с admissions-api.
- Тип аккаунта абитуриента на сервере есть: `POST /api/auth/applicant/register`, login телефоном, `userType=APPLICANT`.
- Каталог приёма на сервере: `UTS.MS-Admissions`, публичный GET `/api/admissions/public/*`. Без активного учебного года — 503.
- В приложении программы ходят в этот API только при `DATA_SOURCE=api` (дефолт mock).
- Заявки абитуриента в приложении ещё не привязаны к серверной очереди (её на UTS-MS ещё нет — следующая фаза после каталога).
- Карта агента UTS-MS (другой репозиторий): `C:\Users\Islam\Desktop\KUAM\AGENTS`.
