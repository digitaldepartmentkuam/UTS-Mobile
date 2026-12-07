# Ревью Flutter frontend перед main — 2026-12-07

Этот отчёт фиксирует состояние до подготовки конфликтов. Последующее указание
пользователя — сохранить текущую ветку во всех конфликтах — и актуальные результаты
описаны в [подготовке main](main-merge-preparation-20261207.md). Рекомендации ниже
о переносе нового визуала main являются историческими, а не текущим решением.

## Решение

Рабочее дерево feature/umkd проверяется целиком, включая новые/незакоммиченные
файлы. Слияние, push и публикация не выполнялись. До разрешения конфликтов
с origin/main версия не готова к фактическому слиянию. Готовность к debug-сборке
не означает готовность к публикации приложения.

## Сохранность

- Save All выполнен в Android Studio (Ctrl+S); правки исходников — через IDE tools.
- Проверена предыдущая .local-backups/pre-main-review-20261207-102251.
- До новых правок создан снимок .local-backups/pre-main-review-20261207-105005:
  13 содержательно изменённых/новых файлов. Изменения metadata/line-ending,
  отображавшиеся Git для generated registrants, содержательного diff не имели.
- .local-backups/ добавлен в .gitignore. Каталог не отслеживается Git.
- Ветка и пользовательские изменения не сбрасывались. Сгенерированные переводы
  менялись только flutter gen-l10n после правок ARB.
- История ветки не переписывалась, merge/rebase/checkout/stash не применялись.

## Объём

Инвентаризация lib/app, core, shared, всех features, тестов и Android-конфигурации;
поиск сетевых вызовов/таймеров/подписок, async UI, логирования и открытия URL;
адресное чтение auth/refresh/storage/gate, обоих shell, application controllers,
API repositories, документов, профиля, расписания, attendance, syllabus,
академического календаря и публичных admissions flows. Выполнен полный suite.
Это статическое ревью и автоматические проверки, не построчное доказательство
корректности всего кода, не аудит сторонних бинарников и не penetration test.

Не выполнялась матрица физических iOS/foldable/desktop устройств, TalkBack,
реальные биометрия/permission dialogs и Office export в сторонние приложения.
LIVE endpoints обычным полным suite не проверяются. Новые backend routes в
production не считаются развёрнутыми только на основании локального контракта.

## Подтверждённые дефекты и исправления

Приоритет P1 — нарушение основных действий/сессии; P2 — ограниченный сбой,
лишняя нагрузка или несовместимость; P3 — сопровождение.

| ID | Приоритет, сценарий и подтверждение | Исправление / проверка |
|---|---|---|
| D01 | P1. На главной абитуриента вложенный Navigator.canPop=false, внешний LoginScreen невидим для app bar. [Shell](../lib/features/admissions/presentation/admissions_home_screen.dart) | onBack использует внешний context State; NavigatorPopHandler оставлен для вложенного системного Back. widget_test проверяет дочерний Back, постоянный dock и оба способа возврата на login. |
| D02 | P1. Два document.id с одинаковым template.name перезаписывают один temp-файл. [Экран](../lib/features/admissions/documents/presentation/documents_screen.dart) | [DocumentTemplateStore](../lib/features/admissions/documents/data/document_template_store.dart): SHA-256 ID как каталог, исходное безопасное имя и расширение сохраняются. Тест сверяет разные байты обоих файлов, повторную запись одного ID и запрещённые имена. |
| D03 | P1. AuthController молча отклоняет login до retryAt, а форма позволяла повторные попытки. [Login](../lib/features/auth/presentation/login_screen.dart) | Countdown AuthRetryNotice, недоступная кнопка и guard IME-submit; onExpired включает действие без ухода с экрана и без auto-retry. Countdown работает также в profileSyncFailed. Тесты обоих состояний RU/KK/EN. |
| D04 | P1. Завершение upload/delete фото после invalidation/log out обращалось к ref/state старой операции. [Controller](../lib/features/student/profile/application/profile_photo_controller.dart) | epoch и mounted guards после await/в catch. Тесты позднего upload и delete не допускают refreshCurrentUser или порчи нового состояния. |
| D05 | P2. minSdk=24, а device-info использовал PackageInfo.longVersionCode (API28) без guard. [MainActivity](../android/app/src/main/kotlin/com/example/flutter_application_1/MainActivity.kt) | SDK branch и versionCode.toLong для API24–27. Нативная часть компилируется в debug APK; реальное API24 устройство не запускалось. |
| D06 | P2. Неиспользуемый open_filex добавлял READ_MEDIA_* и READ_EXTERNAL_STORAGE в merged manifest. [Зависимости](../pubspec.yaml) | Удалён, встроенный office_viewer и share_plus сохранены. После остановки pub get на Windows symlink support через IDE убрана устаревшая запись только из игнорируемого Android GeneratedPluginRegistrant.java. Этот производный файл не коммитится; успешный pub get в исправном окружении генерирует его сам. Повторная debug-сборка успешна; в её merged manifest и merger report больше нет READ_MEDIA_* / READ_EXTERNAL_STORAGE. |
| D07 | P2. Шаблон загружался без ограничения объёма в память. [Repository](../lib/features/admissions/documents/data/public_documents_repository.dart) | NetworkLimits.templateMaxBytes=25 MiB, отмена при превышении Content-Length/progress и проверка bytes после ответа. Общий budget публичных операций 30 s. |
| D08 | P2. DocumentsScreen после первого Retry-After сохранял периодический таймер до dispose; FutureProvider мог повторять отказ автоматически. [Экран](../lib/features/admissions/documents/presentation/documents_screen.dart) | Однократный wake-up timer и retry:null, повторные нажатия при активной операции заблокированы. |
| D09 | P2. Активный ContactsScreen имел русские подписи при KK/EN. [Контакты](../lib/features/admissions/contacts/presentation/contacts_screen.dart) | Существующие заголовок/retry и пять новых ARB keys, генерация всех языков; серверные адреса/телефоны не переводятся. |
| D10 | P2. Последние кнопки mobile sessions и toolbar документа могли закрываться постоянным dock. [Сессии](../lib/features/student/profile/presentation/mobile_sessions_screen.dart), [viewer](../lib/features/admissions/documents/presentation/document_viewer_screen.dart) | Добавлен запас через FloatingGlassDock.clearance внутри контента/панели. |
| D11 | P2. Короткое содержимое glass card делало пустое состояние уже секции. [Shared card](../lib/shared/widgets/student_glass_card.dart) | Сохранено исправление ширины всего общего компонента; responsive_surfaces_test проверяет равенство ширин и dock при крупном тексте. |

Сохранены согласованные ранее изменения: Главная/Учёба/Профиль, раскрытые личные
данные, logout в настройках, шестерня только login, компактные документы/программы,
FAQ API, постоянно доступный док абитуриента и студента.
Приложение не заменено mock-данными ради тестов; mock используется только
явными overrides тестовой обвязки.

## Разбор исходных 23 падений

Исходный запуск: 638 passed, 23 failed, 4 skipped.

| Группа | Количество | Причина и изменение тестов |
|---|---:|---|
| Applicant signup | 1 | Отключённый controller не делает POST, UI использует согласованную общую серверную ошибку. Проверка текста берётся из локализации; registerCalls=0 и сохранность формы остались. |
| Admissions calendar | 3 | Тесты рассчитывали на default mock и текущее время. Добавлены явные overrides активных public providers, сохранены переключение месяца/инклюзивный период/пустой день. |
| Application preview | 3 | Тестовый MaterialApp не имел ProviderScope для UniversalAppBar. Добавлены scope/localization, A4 ratio/zoom/continuation assertions остались. |
| Dashboard shortcuts | 1 | Тест пытался повторно добавить уже размещённый модуль. Теперь проверяет его отсутствие и выбирает единственный удалённый модуль, затем проверяет persistence/open action. |
| Profile/session cancel paths | 11 | Раздел безопасности/настроек расположен ниже раскрытой личной секции. Helper прокручивает к нужной секции и раскрывает её; отмена кнопкой/Back/barrier/disposal, отсутствие logout и неизменность сессии сохраняются. |
| Profile settings/language/logout | 3 | Старая позиция кнопок и свернутость секций. Обновлены действия открытия/прокрутки; проверки locale, logout/cache reset и navigation сохранены. |
| Applicant outer navigation | 1 | Pop ближайшего Navigator ошибочно обращался к первому внутреннему маршруту. Тест нажимает реальный внешний Back; отдельно добавлена регрессия системного Back. |

Проверки не удалялись/не помечались skip для получения зелёного результата.
Новые тесты добавлены в login_retry_notice_test, document_template_store_test,
widget_test, profile_photo_test и public_documents_test (отмена слишком большого
ответа до сохранения). Существующие LIVE skip сохранены.

## Остаточные риски и технический долг

| Приоритет / тип | Конкретный сценарий и код | Почему не изменено |
|---|---|---|
| P1, блокер объединения | 15 конфликтов всей текущей версии с origin/main, см. раздел ниже | Разрешение конфликтов/само слияние сейчас не разрешено. Нужно проверить уже объединённое дерево, включая dirty/new files. |
| P1, блокер публикации (не обычного merge) | Release использует debug signing и applicationId com.example.flutter_application_1: [build.gradle.kts](../android/app/build.gradle.kts) | Нужны утверждённый applicationId и ключи/процесс выпуска, их нельзя придумывать. |
| P2, риск окружения | Windows flutter pub get --offline возвращает 1 из-за symlink support после успешного удаления open_filex из resolved dependencies | Настройки Developer Mode/безопасности не изменялись. Android --no-pub build проверяется отдельно. |
| P2, долг платформы | [Gradle](../android/gradle/wrapper/gradle-wrapper.properties), AGP/Kotlin и plugins package_info_plus/share_plus: предупреждения текущего Flutter | Текущая debug сборка проходит; массовая миграция SDK/плагинов выходит за рамки исправлений, может менять native contracts. |
| P2, UX ограничения | [Legacy signup](../lib/features/admissions/account/presentation/applicant_signup_screen.dart), [preview](../lib/features/admissions/application/presentation/application_preview_screen.dart) и demo-application screens содержат RU literals | Эти маршруты не являются активной серверной подачей заявок. Нужна отдельная локализация/продуктовая реализация перед включением. |
| P2, риск платформенного I/O | [TokenStore](../lib/core/network/token_store.dart) и [SessionCoordinator](../lib/core/network/session_coordinator.dart): secure-storage queue не имеет общего deadline | Небезопасно обрывать запись rotating refresh/PIN: может нарушить журнал/атомарность. Сетевые budgets не доказывают ограничение времени системного I/O. |
| P2, ограничение устройства | [AppLockGate](../lib/features/app_lock/presentation/app_lock_gate.dart), permissions, DOC/DOCX rendering/export | Нужна ручная проверка реальных Android/iOS, TalkBack, foldable, разрешений и внешнего Share target; unit-тест не заменяет её. |
| P3, долг данных | [Dashboard shortcuts](../lib/features/student/home/presentation/editable_dashboard_services.dart) хранят индексы и общую раскладку устройства | Это текущее согласованное локальное поведение; изменение модели требует миграции и решения о per-account/sync. |
| P3, долг ресурсов | [DocumentTemplateStore](../lib/features/admissions/documents/data/document_template_store.dart): нет глобальной квоты/TTL временных файлов | Есть лимит одного шаблона и удаление кеша ОС. Для управляемого offline-хранилища нужна отдельная политика. |
| P3, локализация/границы | Несколько admissions UI используют RU/KK/EN switch, DTO providers частично находятся рядом с presentation | Не мешает текущей локализации; без массового косметического рефакторинга. |
| P3, диагностика | Material deprecated import и несколько style lints в текущем SDK | Не скрывались suppressions; массовая material_ui migration не выполнялась. |

При поиске логов в lib не найдены выводы password/JWT/PIN/геокоординат/анкеты.
Существующая диагностика пишет counts, runtimeType, HTTP status и requestId;
это наблюдение по исходникам, не гарантия отсутствия данных в системных
или сторонних plugin/backend logs. Syllabus URL проходят safeWebUri,
QR проверяет trusted origin и expected session; контакты используют фиксированные
tel/https схемы с query encoding. Отдельный runtime security audit не выполнялся.

## Конфликты и рекомендуемые решения

Проверен fetch origin/main: d805b0c (update ui/ux design academic calendar).
Локальный main: 2eb66f0. HEAD feature/umkd: 8efefdf.
Проверка git merge-tree создаёт только временные объекты; рабочие ветки/индекс
не сливаются. HEAD против origin/main: 14 конфликтов. Вся dirty/new версия
проверена через отдельный GIT_INDEX_FILE в игнорируемой резервной папке:
финальный review tree 1e73088ac2da946b7776c2f949901d87ca0cc876, unreferenced object
db93bed46f5537511a1978c07a0d7815ea640a0a (не коммит в истории ветки).
merge-tree exit=1, 15 конфликтов: добавился docs/architecture.md.
Повторная проверка после финальных правок исходников: shell-66, тот же список.
После снимка обновлены только эти метаданные отчёта.
Реальный staged diff пуст; HEAD остался 8efefdf; отслеживаемых backup-файлов — 0.

1. lib/app/app_navigator_observer.dart — объединить route tracking, не возвращать
   глобальную шестерню/скрытие дока. Настройки принадлежат LoginScreen.
2. lib/features/student/academic_calendar/presentation/academic_calendar_screen.dart —
   сохранить новый календарь main и family/state/error-поведение feature, убрать
   scroll callbacks, которые прячут dock; сохранить clearance.
3. lib/features/student/academic_calendar/presentation/widgets/calendar_period_list.dart —
   объединить новый компактный UI и полные данные/доступность/локализацию.
4. lib/features/student/academic_calendar/presentation/widgets/current_period_card.dart —
   сохранить новый визуал main и реальные периоды, не подменять неизвестное нулём.
5. lib/features/student/shell/presentation/student_shell.dart — сохранить
   Главная/Учёба/Профиль, lazy IndexedStack, вложенный Back и постоянный overlay dock;
   не принимать main-логику скрытия дока в календаре.
6. lib/l10n/app_en.arb
7. lib/l10n/app_kk.arb
8. lib/l10n/app_ru.arb — объединять ключи/placeholder metadata обоих деревьев,
   включая новые contacts keys, без дублирования ключей.
9. lib/l10n/app_localizations.dart
10. lib/l10n/app_localizations_en.dart
11. lib/l10n/app_localizations_kk.dart
12. lib/l10n/app_localizations_ru.dart — не разрешать строки вручную;
    регенерировать из объединённых ARB.
13. test/academic_calendar/academic_calendar_screen_test.dart — сохранить проверки
    нового UI и постоянной доступности дока, narrow/large text.
14. test/student_shell_test.dart — объединить новые календарные assertions с
    актуальными раскрытием личной секции, logout в настройках и semantics вкладок.

15. docs/architecture.md — сохранить актуальные контракты, кеши, загрузку файлов,
    ограничения и постоянный dock; добавить из main фактическое устройство нового
    календаря после разрешения его исходников, не возвращать описание скрытого дока.

После объединения обязательно: gen-l10n, форматирование, analyze, targeted tests,
полный test, debug APK и diff --check. Зелёный feature-suite не является проверкой
ещё не существующего объединённого дерева.

## Результаты проверок

| Проверка | Точный результат |
|---|---|
| flutter test --no-pub (исходный baseline) | 638 passed, 23 failed, 4 skipped |
| Целевые тесты исходных падений после обновления | 42 passed, 0 failed |
| Регрессии Back/store/login/photo/documents | 37 passed, 1 skipped (до добавления финальных случаев) |
| Финальные login Retry-After / documents / FAQ | 16 passed, 0 failed, 2 skipped; exit=0 |
| Финальный flutter test --no-pub | **672 passed, 0 failed, 4 skipped**, 54 s; exit=0 |
| Финальный flutter analyze --no-pub | **120 info, 0 warning, 0 error**, exit=1 |
| flutter build apk --debug --no-pub | **exit=0**, build/app/outputs/flutter-apk/app-debug.apk |
| git diff --check | exit=0 |
| flutter pub get --offline | exit=1: Windows symlink support; resolved dependencies обновлены, см. ограничение окружения выше |
| git fetch origin main | exit=0; origin/main d805b0c |
| merge-tree HEAD / вся рабочая версия | exit=1 (ожидаемые конфликты): 14 / 15 файлов |

Analyze не зелёный: 117 info относятся к deprecated Material import/localization
API текущего SDK. Остальные три: use_null_aware_elements в programs_screen:129,
curly_braces в editable_dashboard_services:76 и avoid_print в тестовом
LIVE gateway_contract_test:111. Новые multiline-if замечания после форматирования
исправлены; warnings/errors отсутствуют. Исходное число 119 не используется
как текущий результат: оно получено предыдущим запуском/состоянием дерева.

Финальный последовательный запуск записан IDE в shell-65.log; предыдущий
shell-63 содержал промежуточную ошибку stale generated plugin registration,
устранённую до успешной итоговой сборки. Не скрыты предупреждения Flutter о
Gradle/AGP/Kotlin и KGP в package_info_plus/share_plus. Merged debug manifest
проверен после завершения сборки: лишние READ_MEDIA_* и READ_EXTERNAL_STORAGE
удалены вместе с open_filex; разрешения camera/location/biometry остались.

Проверенные сценарии: вложенный/внешний и системный Back; сохранность дока;
одинаковые имена разных шаблонов, безопасные пути, PDF/DOC/DOCX и JSON отказ;
отмена слишком большого файла; countdown обоих auth состояний на RU/KK/EN,
IME блокировка и отсутствие auto-retry; завершение фото после invalidation;
logout/cancel/cache reset; календарь с инклюзивным периодом и сменой месяца;
FAQ с длинным ответом/переносами, пустотой, ошибкой, refresh, поздними ответами
и повторным открытием. Responsive fixtures: 320×640, 390×844, 844×390,
768×1024, 1440×900, text scale до 2.0, плюс shell resizing tests.
Это не подтверждает адаптацию всех экранов на всех устройствах.

Форматирование: dart format --output=show, затем сохранение результата через
IDE tools, без shell-записи исходников. Обработаны 33 изменённых/новых Dart-файла,
исключая generated l10n; после завершающих правок шесть файлов проверены повторно.
Генерация переводов: flutter gen-l10n, exit=0.
Артефакты build и .local-backups в коммит не включаются.

## Изменённые и новые файлы всей рабочей версии

Список включает сохранённые пользовательские изменения, а не только новые
исправления этого ревью. Generated registrants macOS/Windows могут отличаться
только окончаниями строк; они не перезаписывались вручную.

- [.gitignore](../.gitignore)
- [android/app/src/main/kotlin/com/example/flutter_application_1/MainActivity.kt](../android/app/src/main/kotlin/com/example/flutter_application_1/MainActivity.kt)
- [docs/architecture.md](../docs/architecture.md)
- [lib/features/admissions/calendar/data/api_admission_calendar_repository.dart](../lib/features/admissions/calendar/data/api_admission_calendar_repository.dart)
- [lib/features/admissions/contacts/presentation/contacts_screen.dart](../lib/features/admissions/contacts/presentation/contacts_screen.dart)
- [lib/features/admissions/documents/data/public_documents_repository.dart](../lib/features/admissions/documents/data/public_documents_repository.dart)
- [lib/features/admissions/documents/presentation/document_viewer_screen.dart](../lib/features/admissions/documents/presentation/document_viewer_screen.dart)
- [lib/features/admissions/documents/presentation/documents_screen.dart](../lib/features/admissions/documents/presentation/documents_screen.dart)
- [lib/features/admissions/faq/application/faq_providers.dart](../lib/features/admissions/faq/application/faq_providers.dart)
- [lib/features/admissions/faq/presentation/faq_screen.dart](../lib/features/admissions/faq/presentation/faq_screen.dart)
- [lib/features/admissions/presentation/admissions_home_screen.dart](../lib/features/admissions/presentation/admissions_home_screen.dart)
- [lib/features/admissions/programs/presentation/programs_screen.dart](../lib/features/admissions/programs/presentation/programs_screen.dart)
- [lib/features/auth/presentation/auth_error_localization.dart](../lib/features/auth/presentation/auth_error_localization.dart)
- [lib/features/auth/presentation/login_screen.dart](../lib/features/auth/presentation/login_screen.dart)
- [lib/features/student/profile/application/profile_photo_controller.dart](../lib/features/student/profile/application/profile_photo_controller.dart)
- [lib/features/student/profile/presentation/mobile_sessions_screen.dart](../lib/features/student/profile/presentation/mobile_sessions_screen.dart)
- [lib/l10n/app_en.arb](../lib/l10n/app_en.arb)
- [lib/l10n/app_kk.arb](../lib/l10n/app_kk.arb)
- [lib/l10n/app_localizations.dart](../lib/l10n/app_localizations.dart)
- [lib/l10n/app_localizations_en.dart](../lib/l10n/app_localizations_en.dart)
- [lib/l10n/app_localizations_kk.dart](../lib/l10n/app_localizations_kk.dart)
- [lib/l10n/app_localizations_ru.dart](../lib/l10n/app_localizations_ru.dart)
- [lib/l10n/app_ru.arb](../lib/l10n/app_ru.arb)
- [lib/shared/widgets/floating_glass_dock.dart](../lib/shared/widgets/floating_glass_dock.dart)
- [lib/shared/widgets/student_glass_card.dart](../lib/shared/widgets/student_glass_card.dart)
- [lib/shared/widgets/universal_app_bar.dart](../lib/shared/widgets/universal_app_bar.dart)
- [macos/Flutter/GeneratedPluginRegistrant.swift](../macos/Flutter/GeneratedPluginRegistrant.swift)
- [pubspec.lock](../pubspec.lock)
- [pubspec.yaml](../pubspec.yaml)
- [test/admission_calendar_test.dart](../test/admission_calendar_test.dart)
- [test/admissions/applicant_account_test.dart](../test/admissions/applicant_account_test.dart)
- [test/admissions/public_documents_test.dart](../test/admissions/public_documents_test.dart)
- [test/application_preview_test.dart](../test/application_preview_test.dart)
- [test/dashboard_shortcuts_test.dart](../test/dashboard_shortcuts_test.dart)
- [test/profile_photo_test.dart](../test/profile_photo_test.dart)
- [test/program_catalog_test.dart](../test/program_catalog_test.dart)
- [test/student_shell_test.dart](../test/student_shell_test.dart)
- [test/widget_test.dart](../test/widget_test.dart)
- [windows/flutter/generated_plugin_registrant.cc](../windows/flutter/generated_plugin_registrant.cc)
- [windows/flutter/generated_plugins.cmake](../windows/flutter/generated_plugins.cmake)
- [docs/frontend-review-20261207.md](../docs/frontend-review-20261207.md)
- [lib/core/network/network_limits.dart](../lib/core/network/network_limits.dart)
- [lib/features/admissions/documents/data/document_template_store.dart](../lib/features/admissions/documents/data/document_template_store.dart)
- [lib/features/admissions/faq/data/api_faq_repository.dart](../lib/features/admissions/faq/data/api_faq_repository.dart)
- [test/admissions/document_template_store_test.dart](../test/admissions/document_template_store_test.dart)
- [test/admissions/faq_screen_test.dart](../test/admissions/faq_screen_test.dart)
- [test/admissions/public_faq_test.dart](../test/admissions/public_faq_test.dart)
- [test/login_retry_notice_test.dart](../test/login_retry_notice_test.dart)
- [test/responsive_surfaces_test.dart](../test/responsive_surfaces_test.dart)
