# UTS Mobile

Кроссплатформенное Flutter-приложение университета для абитуриентов и студентов. часть функций поступления пока работает с локальными или Mock-данными.

## Технологии

- Flutter, Dart, Material 3.
- `flutter_riverpod` — состояние и зависимости.
- `dio`, `dio_cookie_manager`, `cookie_jar` — HTTP и серверная cookie-сессия.
- `flutter_secure_storage` — защищённое хранение cookie между запусками.
- `shared_preferences` — локальные настройки и чек-листы.
- `mobile_scanner` — QR-сканер.
- `intl`, Flutter gen-l10n — даты и переводы RU/KK/EN.
- `url_launcher` — внешние ссылки.

Актуальные версии см. в `pubspec.yaml` и `pubspec.lock`.

## Структура проекта

```text
lib/
├── app/                         # MaterialApp, общая конфигурация
├── core/
│   ├── config/                  # API_BASE_URL и конфигурация
│   ├── constants/               # AppColors, AppAssets, AppStorageKeys
│   ├── navigation/
│   ├── network/                 # единый Dio, cookie, secure storage
│   └── providers/
├── features/
│   ├── welcome/
│   ├── auth/                    # серверный вход и выход
│   ├── admissions/              # поступление
│   │   ├── application/         # заявления и A4-предпросмотр
│   │   ├── programs/
│   │   ├── documents/
│   │   ├── calendar/
│   │   ├── tuition/
│   │   ├── faq/
│   │   ├── contacts/
│   │   └── presentation/
│   └── student/
│       ├── shell/               # нижняя навигация
│       ├── home/                # Dashboard
│       ├── schedule/            # расписание, справочники, QR/PIN
│       └── profile/
├── l10n/                        # app_ru.arb, app_kk.arb, app_en.arb
└── shared/widgets/
```

Подмодули при необходимости разделяются на `domain` (модели и контракты), `data` (API/Mock-репозитории), `application` (Riverpod) и `presentation` (UI). Небольшие модули могут использовать упрощённую структуру.

## Реализованные функции

### Абитуриент (Admissions)

| Функция | Источник / статус |
| --- | --- |
| Выбор роли, навигация | Реализовано |
| Образовательные программы и тарифы | Admin API через общий gateway |
| Стоимость обучения, календарь, FAQ | Mock |
| Документы и чек-лист | Локальные данные, SharedPreferences |
| Предварительное заявление | In-memory Mock |
| Предпросмотр заявления | Лист A4, масштабирование; без PDF/DOCX |
| Контакты | GET `/api/admissions/public/contacts` через gateway |

Mock-разделы не являются официальными сведениями приёмной комиссии.

### Студент

`StudentShell` содержит три вкладки Material 3: **Главная**, **Расписание**, **Профиль**. `IndexedStack` сохраняет выбранный день, неделю и состояние вкладок при переключении.

- **Главная:** сведения авторизованного студента, группа, до трёх ближайших занятий из существующего `scheduleProvider`, переход к расписанию.
- **Расписание:** семестры, учебные недели и серверные даты, занятия группы и подгрупп, объединённые занятия, отмены и переносы, карточки и подробности.
- **Справочники:** названия дисциплин, преподавателей, аудиторий и групп по зашифрованным ID; независимая загрузка, кеширование на время кабинета, повторная попытка при ошибке.
- **Посещаемость:** собственный статус, QR-сканирование и ввод четырёхзначного кода преподавателя. Результат проверяется сервером; после отметки статус перечитывается.
- **Профиль:** подтверждённые данные, группа, переключение RU/KK/EN, сведения о приложении и выход с подтверждением.

Список ФИО участников занятия, финансы, оценки, задания и биометрическая разблокировка **пока не реализованы**.

## Конфигурация и запуск

```bash
flutter pub get
flutter gen-l10n
flutter run
```

Для публичного API:

```bash
flutter run --dart-define=API_BASE_URL=https://uts.kuam.kz
```

Каталог и контакты всегда используют общий gateway, отдельный admissions-api не нужен. Production: `https://uts.kuam.kz` (мобильное руководство UTS-MS). Android Emulator: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000`; на хосте gateway доступен как `http://localhost:5000`. Для USB-устройства используйте `adb reverse` ниже.

Каталог: `GET /api/admissions/public/catalog?pageNumber=1&pageSize=20&academicYearIdEnc=...`. Без года сервер выбирает настроенный год приёма либо текущий учебный год. `ProgramsScreen(academicYearId: encryptedYear)` позволяет передать выбранный год без подстановки числового ID. Пагинация считает группы, UI показывает их языковые варианты. Поиск и фильтры UI применяются к текущей странице. Детали: `GET /api/admissions/public/catalog/get?courseIdEnc=...&academicYearIdEnc=...`; передаются ID курса и год из каталога, а не ID admission_program. Отсутствующие тарифы не превращаются в нулевую стоимость.

Публичные запросы приложения не требуют Authorization. При явном мобильном токене доступ определяет таблица `mobile_api_path`; 403 `not_for_app` не означает истечение сессии и не вызывает refresh/logout. 400/404/429/503 сохраняют `details.code`; ошибки каталога показываются с возможностью ручного повтора. В существующей локальной БД перед мобильной проверкой нужен добавочный `UTS-MS/docs/db/admin-admissions/04-mobile-api-paths.sql` после схемы mobile-access. Не переимпортировать БД и не удалять volumes.

Опциональная проверка живого локального gateway: `flutter test --no-pub test/admissions/gateway_contract_test.dart --dart-define=LIVE_ADMISSIONS=true --dart-define=LIVE_USERNAME=<test-user> --dart-define=LIVE_PASSWORD=<test-password>`. Нужна тестовая учётка, которой разрешён мобильный вход и не требуется смена пароля; тест завершает только созданную им сессию. Без флага live-тест пропускается.

Для Android устройства с USB-отладкой:

```powershell
& "C:\Android\platform-tools\adb.exe" reverse tcp:5000 tcp:5000
& "C:\Android\platform-tools\adb.exe" reverse --list
```

Пример запуска при QR преподавателя с `http://localhost:5173/checkin`:

```powershell
flutter run --debug `
  --dart-define=API_BASE_URL=http://127.0.0.1:5000 `
  --dart-define=QR_ORIGIN=http://localhost:5173
```

`API_BASE_URL` — куда Dio отправляет запросы; `QR_ORIGIN` — откуда разрешено принимать QR-ссылки. При изменении `dart-define` нужен полный перезапуск приложения. Локальный HTTP — только для изолированной debug-среды с соответствующей Android-конфигурацией; для production используйте HTTPS и проверку TLS.

### Окно повтора мобильного refresh

`MOBILE_REFRESH_REPEAT_WINDOW_SECONDS` задаётся при сборке приложения и по умолчанию равно `0`. Указывайте только значение, подтверждённое для развёрнутого Backend конкретного окружения. Значение в репозитории Backend само по себе не подтверждает конфигурацию развёртывания.

Запуск staging-mobile в PowerShell. Сохраните `0`, пока окно staging не подтверждено.

```powershell
$stagingRefreshRepeatSeconds = 0
flutter run --dart-define=API_BASE_URL=https://staging-mobile.uts.kuam.kz --dart-define=MOBILE_REFRESH_REPEAT_WINDOW_SECONDS=$stagingRefreshRepeatSeconds
```

Для production используйте `https://uts.kuam.kz` и отдельно подтверждённое production-значение. Клиент допускает один безопасный повтор внутри окна с запасом в две секунды. За пределами окна для неопределённой ротации требуется новый вход.

## Дизайн и локализация

- Material 3, фирменный цвет `#2456B8`.
- Цветовые токены централизованы в `lib/core/constants/app_colors.dart` (`AppColors`); поверхности, границы и текст берутся преимущественно из `ThemeData` / `ColorScheme`.
- Не дублируйте HEX-цвета в виджетах.
- Переводы: `lib/l10n/app_ru.arb`, `app_kk.arb`, `app_en.arb`.
- Генерация: `flutter gen-l10n`.
- На WelcomeScreen глобальная смена языка доступна отдельно; внутри `StudentShell` настройки находятся в профиле.

## Проверки

```bash
dart format lib test
flutter gen-l10n
flutter analyze
flutter test
flutter build apk --debug
git diff --check
```
