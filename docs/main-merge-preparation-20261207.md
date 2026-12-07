# Подготовка main: текущая версия имеет приоритет

Дата: 2026-12-07. Исходная ветка feature/umkd (8efefdf) сохранена.
Подготовительная ветка: prepare/main-current-20261207.
Коммит со всеми принятыми правками ревью: 37fcab9.
Актуальный origin/main: d805b0c; локальный main не изменялся.

## Выбранное разрешение

По прямому указанию пользователя сохраняется текущая реализация всех 15
конфликтующих файлов из [отчёта ревью](frontend-review-20261207.md).
Это заменяет прежнюю рекомендацию переносить новый визуал календаря из main.
Текущий календарь, постоянная нижняя навигация, порядок Главная/Учёба/Профиль,
ARB и тесты остаются нашими. Генерируемые переводы проверяются gen-l10n.

В main отсутствует у нас один коммит — редизайн календаря d805b0c (20 файлов).
Помимо 15 текстовых конфликтов он меняет ещё пять связанных файлов:

- lib/features/student/academic_calendar/domain/academic_calendar.dart
- lib/features/student/academic_calendar/presentation/calendar_formatters.dart
- lib/features/student/academic_calendar/presentation/widgets/calendar_month_view.dart
- lib/features/student/academic_calendar/presentation/widgets/calendar_year_view.dart
- test/academic_calendar/academic_calendar_models_test.dart

Эти пять файлов тоже сохраняются в текущей версии: main удаляет month/year
widgets и части модели/форматирования, а наш academic_calendar_screen использует
CalendarMonthView. Смешивание вариантов сломает текущую реализацию.
Других, не связанных с этим редизайном, входящих изменений main не найдено.
Поэтому выбранный результат совпадает с текущим деревом приложения;
для будущей локальной интеграции подходит стратегия ours (именно стратегия,
не -X ours: последняя может принять несовместимые неконфликтующие удаления).

## Сохранность и способ проверки

Перед действиями через Android Studio прочитаны и сохранены 49 изменённых/новых
файлов в .local-backups/pre-conflict-resolution-20261207-ide.
Резервная папка игнорируется Git и не входит в коммит.
Computer Use не используется. Изменения документации сделаны IDE tools.
Обычный merge-tree подтверждает 15 конфликтов. Для выбранной стратегии ours
создан отдельный resolution.index командой read-tree HEAD в резервной папке.
Это снимок выбранного текущего дерева со stage-0 entries, а не выполненное
слияние и не доказательство отсутствия конфликтов обычного автоматического merge.
История слияния и реальный индекс при моделировании не изменяются.

## Статус

Слияние ещё не выполнено, main и remote не изменены. Автоматическая проверка
отклонила команду создания merge-коммита в подготовительной ветке, потому что
исходная задача запрещала само слияние. Этот запрет не обходился через commit-tree,
update-ref или другой способ изменения истории слияния.
Нужна явная авторизация только на локальную интеграцию origin/main в
prepare/main-current-20261207; слияние в main и push остаются отдельными действиями.

После разрешения финальный шаг из чистой подготовительной ветки:

```text
git merge --no-ff -s ours origin/main -m "Merge origin/main preserving current frontend and calendar"
```

Это намеренно сохраняет текущие файлы и записывает origin/main как предка.
Команда приведена для проверки выбранного действия; в рамках этой подготовки
она не выполнилась. Если origin/main изменится, сначала заново проверить его diff.

## Проверки

| Проверка | Результат |
|---|---|
| flutter gen-l10n | exit=0; shell-78 |
| Calendar / student shell / Back targeted tests | 117 passed, 0 failed; exit=0; shell-79 |
| flutter analyze --no-pub | 120 info, 0 warning, 0 error; exit=1; shell-80 |
| flutter test --no-pub | 672 passed, 0 failed, 4 skipped; exit=0; shell-81 |
| flutter build apk --debug --no-pub | exit=0; build/app/outputs/flutter-apk/app-debug.apk; shell-82 |

117 из 120 info — deprecated Material API; три оставшихся style lints перечислены
в отчёте ревью. Предупреждения Gradle/AGP/Kotlin и KGP в плагинах не скрывались.
Отдельная матрица физических устройств здесь не выполнялась.
Тестируется сохранённая текущая реализация, не несуществующий merge-коммит.
После разрешения локального merge нужно проверить идентичность дерева до/после,
чистый git status, отсутствие unmerged entries и ancestry origin/main.
Main, origin/main и feature/umkd не перемещались; push не выполнялся.
