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
| Образовательные программы | API или Mock (`DATA_SOURCE`) |
| Стоимость обучения, календарь, FAQ | Mock |
| Документы и чек-лист | Локальные данные, SharedPreferences |
| Предварительное заявление | In-memory Mock |
| Предпросмотр заявления | Лист A4, масштабирование; без PDF/DOCX |
| Контакты | Локальная реализация |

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
flutter run --dart-define=API_BASE_URL=https://example.com --dart-define=DATA_SOURCE=api
```

`DATA_SOURCE=mock|api` относится к источнику образовательных программ; авторизация, расписание и посещаемость всегда используют серверные API. Значения по умолчанию проверяйте в `lib/core/config/app_config.dart`.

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