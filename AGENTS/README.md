# UTS Mobile — карта агента

Контекст для разработки Flutter-приложения `D:\KUAM\UTS-Mobile` и его связи с бэкендом **UTS-MS**.

Приложение не владеет данными. Источник истины по API, ролям и схемам — репозиторий `C:\Users\Islam\Desktop\KUAM\UTS-MS` (ветка деплоя **`staging`**, gateway).

## Читать первым

1. `AGENTS/START_HERE.md`
2. `AGENTS/skills/UTS_MOBILE.skill.md`
3. Корневой `AGENTS.md` — постоянные правила UI (не дублировать)
4. `docs/architecture.md` — слои feature / Dio / session
5. `AGENTS/memory/long/uts-ms-link.md` — какой сервис UTS-MS отвечает за какой путь
6. `AGENTS/retrieval/api-contracts.md` — HTTP-пути, которые вызывает приложение
7. `AGENTS/retrieval/screens.md` — экраны и навигация

## Правило

Сначала контракт UTS-MS (gateway path + DTO), потом Dart-модель в `domain/`, потом UI. Не выдумывать поля и не хардкодить числовые id: в ответах id приходят как `*_Enc`.
