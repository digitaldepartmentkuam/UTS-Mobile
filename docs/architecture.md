# Архитектура UTS Mobile

Актуализация: 2026-12-07. Документ описывает текущую реализацию из feature/umkd,
сохранённую в prepare/main-current-20261207. Результат ревью и ограничения проверок:
[frontend-review-20261207.md](frontend-review-20261207.md).
Актуальный статус подготовки main и выбранное разрешение конфликтов:
[main-merge-preparation-20261207.md](main-merge-preparation-20261207.md).

## Структура и границы

```text
lib/
  main.dart                     ProviderScope, запуск UtsApp
  app/                          MaterialApp, тема, root Navigator и observer
  core/config/                  API_BASE_URL, QR_ORIGIN, legacy DATA_SOURCE
  core/constants/               цвета, ресурсы, ключи хранилищ
  core/network/                 ApiClient, ApiHandler, session coordinator, token store, limits
  core/providers/               wiring одного сетевого клиента и локали
  core/security/                device key, метаданные платформы
  shared/widgets/               app bar, glass card, dock, настройки языка
  features/auth/                серверная сессия, профиль аккаунта, mobile sessions
  features/app_lock/            локальный PIN, биометрия, gate защищённого дерева
  features/student/
    home/                       dashboard, локальные ярлыки
    shell/                      постоянная навигация студента
    schedule/                   расписание, недели, справочники
    attendance/                 QR/PIN, итог посещаемости, foreground-геолокация
    profile/                    анкета, фото, личные данные и безопасность
    syllabus/                   силлабус и учебный план
    academic_calendar/          студенческий академический календарь
    shared/                     форматирование академических значений
  features/admissions/
    presentation/               shell абитуриента и legacy carousel/detail widgets
    programs/                   публичный каталог и детали программ
    contacts/                   контакты приёмной комиссии
    documents/                  требования, шаблоны, локальный просмотр и экспорт
    calendar/                   публичный календарь поступления
    faq/                        опубликованные вопросы и ответы
    content/                    публичные информационные материалы
    account/, application/      отложенная регистрация, demo-сценарии заявок
    tuition/                    legacy mock-экран стоимости
  l10n/                         ARB, генерируемые классы, форматирование
```

Используется feature-first разделение. Domain содержит значения, интерфейсы и
typed failures; data — HTTP/платформенные реализации и DTO; application —
Riverpod providers/controllers и координацию; presentation — widgets и навигацию.
Это направление развития, а не утверждение о полной чистоте всех границ:
часть admissions DTO и интерфейсов ещё находится в data/domain со смешанным
parsing, а публичные providers документов пока объявлены рядом с экраном.
Статический student_architecture_test проверяет только явно установленные
границы студенческих модулей.

## Запуск, маршруты и Back

UtsApp задаёт RU/KK/EN, общую тему и appNavigatorKey. Home показывает LoginScreen
либо StudentHomeScreen по подтверждённому состоянию AuthController. Именованные
маршруты: /student-login; /student и /admissions также используются как имена
MaterialPageRoute для наблюдения. Observer не является источником авторизации.

AppLockGate стоит над корневым деревом навигации. Пока локальная защита закрыта,
защищённый Navigator удалён из дерева, вместо него существует отдельный Navigator
для PIN/биометрии и подтверждений. При открытии gate маршруты создаются заново.
Это не обещание восстановления backstack после уничтожения процесса.
Шестерня настроек встроена только в app bar LoginScreen. Legacy
GlobalSettingsOverlay и его observer оставлены для совместимости, но UtsApp их
не монтирует.

### Студент

StudentShell содержит вложенный Navigator и IndexedStack. Dashboard монтируется
сразу; расписание, профиль, силлабус и учебный план — после первого посещения.
Док поверх Navigator: Главная → Учёба → Профиль. Внутренние индексы модулей
не совпадают с порядком трёх кнопок. Учёба открывает список модулей; календарь,
детали профиля и другие дочерние страницы используют вложенный Navigator.
Переключение дока возвращает Navigator на первый маршрут. Системный Back сначала
закрывает дочерний экран, затем режим посещаемости/текущую вкладку до главной.

Док всегда виден и доступен при прокрутке, включая академический календарь.
Скрытие по ScrollNotification запрещено AGENTS.md. Нижний запас задаётся внутри
контента, ориентир — FloatingGlassDock.clearance(context), без непрозрачного
основания под доком. Состояние вкладок сохраняется в живом shell; настройки вида
расписания отдельно хранятся локально.

### Абитуриент

LoginScreen → ApplicantEntry → AdmissionsHomeScreen. Вход не требует регистрации.
AdmissionsHomeScreen владеет вложенным Navigator и стеком Главная/Заявки; док
расположен поверх вложенных маршрутов. Programs, Documents, Calendar, Contacts,
FAQ и локальный просмотр документа открываются внутри этого Navigator.
NavigatorPopHandler направляет системный Back в дочерние маршруты. Back в заголовке
главной страницы использует внешний контекст State и возвращает к LoginScreen;
вложенная главная не должна пытаться pop собственного первого маршрута.

Вкладка Заявки показывает состояние разработки; общежитие — сообщение о разработке.
Signup, application form/preview/details и mock repositories остаются в дереве
исходников для demo/тестов, но не означают работающую серверную очередь заявок.
ApplicantAccountController.register намеренно не вызывает POST.
Legacy WelcomeScreen не является стартовым экраном UtsApp.

## Общие компоненты и адаптация

AppColors: background #F4F2ED, text #111111, primary #0F52BA.
StudentGlassCard: белая полупрозрачная поверхность, blur 14, тонкая белая граница,
радиус 22 и мягкая тень. Карточка занимает доступную ширину секции; её родитель
должен задавать ограниченную ширину. Blur вынесен в sibling от Material-контента
из-за поведения Impeller при route fade.

UniversalAppBar: единый фон/градиент, Back и уведомления студента; обычный заголовок
ограничен одной строкой, специализированные экраны могут задавать собственные
Text.maxLines и высоту. Header actions имеют touch target 48.
FloatingGlassDock: общий glass dock с клавиатурной активацией и semantics;
подписи ограничивают увеличение до 1.3 внутри фиксированного навигационного элемента,
полное имя остаётся в semantics. Основной текст экранов не ограничивается глобально.

FAQ, программы и многие детали ограничивают ширину контента; narrow/landscape,
tablet/desktop и крупный текст проверяются widget-тестами. Фильтры программ
раскладываются вертикально при недостатке места/крупном тексте.
Карточки документов имеют минимальную, а не жёсткую высоту.
Из этого не следует поддержка Wear OS, TV, Auto, XR, web или полная проверка
реальных foldable/iOS-устройств. dart:io и плагины ограничивают web-сборку.

## Сеть, контракт и ошибки

Feature использует apiHandlerProvider поверх apiClientProvider. Новый Dio внутри
feature не создаётся. AppConfig.apiBaseUrl берётся из --dart-define=API_BASE_URL,
по умолчанию https://uts.kuam.kz. Все API-пути относительны к gateway.
Локально: Windows http://127.0.0.1:5000, Android emulator http://10.0.2.2:5000.
Для физического устройства нужен достижимый адрес компьютера/проброс порта.
`QR_ORIGIN` задаёт доверенный источник QR и по умолчанию наследует
`API_BASE_URL`. App Links и Universal Links ограничены `/checkin` и разрешены,
когда обе настройки указывают на один из двух HTTPS-origin. Production использует
`https://uts.kuam.kz`, staging использует `https://staging-mobile.uts.kuam.kz`.
ОС может передать ссылку любого из этих доменов, а Dart принимает только
origin выбранного окружения. Встроенный сканер использует `QR_ORIGIN`.

ApiClient задаёт connect/send/receive timeout по 15 s, привязывает запросы к
поколению SessionCoordinator и отклоняет поздние результаты старого поколения.
Bearer и refresh применяются только к protected/logout policy; public/login
не наследуют такую семантику. Protected 401 может выполнить single-flight refresh
и один повтор, 403 not_for_app не запускает refresh и не завершает сессию.
Refresh использует отдельный Dio того же baseUrl, журнал неопределённой ротации,
версию token record, fencing и ограничение сетевого budget.
I/O secure storage не имеет общего времени завершения; это остаётся платформенным
риском, а не гарантией, что все сценарии приложения всегда закончатся за 15 s.

ApiHandler передаёт queryParameters, CancelToken, FormData, bytes; сам не делает
retry. getData проверяет ApiResponse; request<T> возвращает raw response.
success:false и повреждённые данные не должны превращаться в пустой список.
ApiTransportException сохраняет HTTP status/body, ApiEnvelopeException — отказ
в envelope. Typed feature failures отвечают за пользовательскую семантику.
Для бинарного endpoint JSON ошибки декодируются из bytes.

NetworkLimits задаёт общий budget публичного FAQ/календаря/документов 30 s и лимит
шаблона 25 MiB. FAQ/календарь/документы отключают автоматический retry Riverpod;
повтор запускается действием пользователя. Retry-After хранится как deadline;
таймер UI только обновляет доступность действия и не отправляет запрос.
Другие legacy endpoints пока используют таймауты Dio и свои политики ошибок.

### Активные API

| Возможность | Gateway API |
|---|---|
| Mobile auth | /api/auth/mobile/login, refresh, logout; /api/auth/me, profile, mobile sessions |
| Анкета | /api/auth/card и его contacts/personal/document/dormitory/notes/reveal/lists |
| Фото | /api/profile/photo, /state, /{fileName} |
| Расписание | /api/student/me, /api/timetable/terms/all, /api/timetable/grid/byGroup и server student-week |
| Посещаемость | /api/attendance/myStatus, checkin, checkin/pin, checkin/location, mySummary |
| Силлабус | /api/syllabus/*, включая учебный план |
| Академический календарь | /api/academicyear/all; /api/timetable/academic-calendar/* |
| Программы | /api/admissions/public/catalog, /catalog/get |
| Контакты/контент | /api/admissions/public/contacts, /content |
| Документы | /api/admissions/public/documents; /documents/template?idEnc=... |
| Календарь поступления | /api/admissions/public/calendar[?academicYearIdEnc=...] |
| FAQ | /api/admissions/public/faq |

Каталог programs сейчас всегда использует API. DATA_SOURCE и mock-репозитории
ещё существуют для старых сценариев/тестов; переключатель не управляет активным
programRepositoryProvider. Активный календарь поступления не имеет Mock/API toggle.

## Сессия, локальное хранение и гонки

TokenStore хранит versioned token record в FlutterSecureStorage; миграция legacy,
logout tombstone и process barrier не позволяют воскресить очищенный refresh.
Android ESP и iOS first_unlock_this_device — текущие параметры.
AuthController проверяет роль полного профиля; вход сотрудников не является
поддерживаемым мобильным кабинетом. Startup/login/profile operations имеют
generation/revision guards. Login показывает локализованный countdown retryAt,
блокирует кнопку/IME-submit до deadline и снова разрешает вход без перехода.

invalidateUserSessionCache централизованно сбрасывает расписание и справочники,
посещаемость/геолокацию, фото, анкету, силлабус/план, mobile sessions и академический
календарь. AppLockController не уничтожается этим сбросом: иначе потеряется
обязательная очистка PIN. Новые user-scoped providers добавляются в этот список.
Фото дополнительно проверяет epoch после await; завершение старой мутации не
обновляет профиль нового пользователя.

FAQ autoDispose отменяет запрос при уходе/refresh и читает новые данные при
повторном открытии. Календарь/документы имеют раздельные family-cache по выбору:
ответ предыдущего уровня/года не заменяет текущий. Справочник годов поступления
необязателен, запрашивается с public policy; 401 не запускает logout/refresh loop.
Отсутствующий год в пустом ответе календаря не угадывается.
Смена месяца/дня и поиск FAQ не делают новых сетевых запросов.

Ярлыки dashboard сохраняются в SharedPreferences под dashboard-service-slots-v1:
пять индексов модулей, -1 означает пустое место. Записи сериализованы.
Это локальная общая настройка устройства, не серверная и не раздельная по аккаунтам.
Привязка к индексам требует миграции при перестановке массива модулей.

## Документы: загрузка, просмотр и экспорт

Список требований получает educationLevel=bachelor/master/doctoral. Порядок
сохраняется, пустой список корректен. Серверные названия не переводятся.
Шаблон запрашивается с Dio queryParameters и ResponseType.bytes; принимаются
PDF/DOC/DOCX. Имя извлекается из Content-Disposition (filename* предпочтительнее),
запасное — templateFileName, расширение соответствует MIME.
Разделители пути и управляющие символы удаляются/отклоняются.

DocumentTemplateStore сохраняет файл в
temp/admission-templates/<sha256(opaque-document-id)>/<display-name.ext>.
ID не используется как путь; одинаковые имена разных документов не пересекаются.
Кеш экрана связывает document.id с полным путём, проверяет существование файла.
Временные файлы могут удаляться ОС; сохранение не равно постоянному Downloads.
Отдельной квоты всего кеша/TTL пока нет.

DocumentViewerScreen использует office_viewer для локального PDF/DOC/DOCX,
масштабирования, перехода страниц и поиска. Контроллеры освобождаются.
Экспорт через SharePlus передаёт локальный файл платформе; секретные bearer URL
не публикуются. Панель просмотра учитывает постоянный dock.
Нативные плагины требуют пересборки, hot reload не устанавливает их.
Сложное Word-оформление может отличаться; редактирование документов не реализовано.
Legacy OfficialPdfScreen остаётся в коде, основной DocumentsScreen его не использует.

## Локализация

Источники — lib/l10n/app_ru.arb, app_kk.arb, app_en.arb и l10n.yaml.
Команда flutter gen-l10n генерирует app_localizations*.dart; вручную их не правят.
Часть admissions UI ещё использует локальные switch RU/KK/EN; перенос в ARB —
технический долг. Legacy формы регистрации/заявки и preview имеют русские строки.
Серверные вопросы, ответы, названия событий и документов выводятся как пришли.
Контакты используют ARB; телефоны/адреса не переводятся клиентом.

## Проверки и ограничения

SDK: D:\\flutter. Основные команды из корня:
```text
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
git diff --check
```

Изменённые Dart-файлы форматируются с сохранением через IDE.
Тесты находятся в test/: auth/refresh, app_lock, schedule/attendance/profile,
syllabus, academic_calendar, admissions, architecture/localization guards.
Новые regression suites: login_retry_notice_test, document_template_store_test,
FAQ/network tests и widget_test для внешнего/вложенного Back.
LIVE_* тесты требуют отдельного включения и локального backend; в полном
обычном прогоне они пропущены намеренно.

Android: MainActivity — FlutterFragmentActivity. Она принимает запуск из launcher
и App Links посещаемости. Runtime camera и foreground coarse/fine location,
без background location. Cleartext разрешён только debug manifest. Плагины
добавляют providers и permissions в merged manifest; их проверяют после build.
Device-info versionCode имеет ветку для API <28.
Android Application ID и iOS Bundle Identifier — `kz.kuam.uts.mobile`.
Android release пока использует debug-подпись. Для выпуска нужны утверждённая
подпись Android и профиль подписи iOS. [Размещение файлов ассоциации](attendance-app-links.md).

PIN/биометрия — локальная защита, не дополнительный серверный фактор и не защита
от root/подмены кода. Физические permissions, биометрия, просмотр/экспорт Office
и смена размеров foldable требуют отдельной ручной проверки.
Production-доступность новых admissions endpoints и миграции backend не
подтверждается unit/widget-тестами. Слияние с origin/main выполняется отдельно
после разрешения конфликтов; требуется сохранить новый календарь и постоянно
доступный dock, объединять переводы в ARB и регенерировать Dart.
