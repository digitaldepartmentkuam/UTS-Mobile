# Текущий контекст (2026-12-04)

- Бэкенд UTS-MS: ветка `staging` запушена (`origin/staging`). Локальный стек `uts-test` поднимался с admissions-api.
- Тип аккаунта абитуриента на сервере есть: `POST /api/auth/applicant/register`, login телефоном, `userType=APPLICANT`.
- После merge контракт admissions находится в Admin. Каталог, детали (`catalog/get?courseIdEnc=...`) и контакты идут через общий gateway `/api/admissions/public/*`; отдельный admissions-api не использовать. Программы всегда API, DATA_SOURCE больше не переключает их на mock.
- Год: academicYearIdEnc; без параметра сервер выбирает настроенный или текущий год. Пагинация: pageNumber/pageSize, totalCount считает группы.
- В локальную uts-test-admin-db-1 добавочно применён `04-mobile-api-paths.sql` без сброса БД/volumes. Публичные каталог и контакты проверены через localhost:5000. Проверка с реальным мобильным токеном не завершена: student1/default — 401, devadmin/default — password_change_required. 403 not_for_app не вызывает refresh/logout (регрессионный тест).
- Production gateway https://uts.kuam.kz; Android Emulator http://10.0.2.2:5000.
- Заявки абитуриента в приложении ещё не привязаны к серверной очереди (её на UTS-MS ещё нет — следующая фаза после каталога).
- Карта агента UTS-MS (другой репозиторий): `C:\Users\Islam\Desktop\KUAM\AGENTS`.
