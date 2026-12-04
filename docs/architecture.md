# Архитектура UTS Mobile

## Общая структура

Приложение построено по feature-first принципу. Код конкретной возможности
находится в `lib/features/<feature>`, а общая инфраструктура — в `lib/core`.

Внутри feature применяются следующие слои:

- `domain` — модели, интерфейсы репозиториев и typed failures;
- `data` — API- и mock-реализации репозиториев;
- `application` — Riverpod controllers/providers и состояние сценариев;
- `presentation` — Flutter widgets без прямого управления токенами или Dio.

Не каждый небольшой feature обязан содержать все четыре каталога. Граница
важнее формального количества файлов: UI не должен интерпретировать сырой HTTP,
а network layer не должен выполнять навигацию или бизнес-расчёты.

## Riverpod и жизненный цикл

`sessionCoordinatorProvider` владеет одним `SessionCoordinator`.
`apiClientProvider` создаёт `ApiClient`, привязанный к текущему coordinator, и
закрывает Dio при dispose. `dioProvider` и `apiHandlerProvider` являются двумя
представлениями одного и того же клиента, а не отдельными HTTP-клиентами.

Feature controllers читают интерфейсы репозиториев через providers. При
завершении сессии `invalidateUserSessionCache` централизованно сбрасывает
пользовательские Riverpod-кеши. Новый user-scoped provider необходимо добавить
в эту функцию, если его данные нельзя переносить между пользователями.

## ApiClient

`ApiClient` создаёт единственный Dio текущего поколения и Bearer-interceptor.
Его interceptor:

1. добавляет номер поколения в `RequestOptions.extra`;
2. отклоняет запрос или ответ устаревшего поколения;
3. координирует single-flight refresh и однократный retry;
4. сообщает protected HTTP 401 в `SessionCoordinator`.

Репозитории не должны создавать собственные Dio, token store или
SessionCoordinator. Все HTTP-вызовы выполняются через `ApiHandler`, включая
endpoint-specific raw контракты:

```dart
final response = await handler.request<Map<String, dynamic>>(
  '/api/attendance/mySummary',
  method: 'GET',
  queryParameters: {'termIdEnc': termIdEnc},
  options: protectedSessionOptions,
);
```

## ApiHandler

`ApiHandler` — небольшой инфраструктурный слой поверх существующего Dio. Он:

- выполняет GET/POST/PATCH/DELETE без автоматического retry;
- передаёт `queryParameters`, `FormData`, `Options` и `CancelToken`;
- позволяет получать raw/binary response без JSON envelope;
- проверяет стандартный envelope (`success`, `status`, `data`);
- отличает `success: false` от transport failure;
- классифицирует timeout, connection, TLS, cancellation и malformed response;
- сохраняет HTTP status, серверное сообщение и исходный `DioException`.

Handler не решает, что означает 401, не управляет сессией и не создаёт
feature-specific failures. Отменённый generation fencing запрос возвращается
как `ApiTransportFailureKind.cancelled` и не превращается в пустой результат.
Для HTTP failure он сохраняет `responseData`, чтобы репозиторий мог разобрать
validation details, attendance code, AI verdict и другие контрактные поля.

Стандартный envelope используется, например, каталогом программ:

```dart
final envelope = await handler.getData<List<EducationProgram>>(
  '/api/admissions/programs',
  decode: (data) {
    if (data is! List) throw const FormatException('Expected list');
    return data
        .map((item) => EducationProgram.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList(growable: false);
  },
);
```

Auth, расписание/QR/PIN, посещаемость и фотографии используют raw-режим
Handler. Их разные правила 401, typed failures, verdict и binary/multipart
гарантии остаются внутри соответствующих репозиториев.

Multipart upload передаёт существующие timeout и session policy:

```dart
await handler.request<Map<String, dynamic>>(
  '/api/profile/photo',
  method: 'POST',
  data: FormData.fromMap({'file': multipartFile}),
  options: Options(
    sendTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
    extra: const {
      sessionPolicyExtraKey: SessionRequestPolicy.protected,
    },
  ),
);
```

Binary response не проходит через envelope parser:

```dart
final response = await handler.request<List<int>>(
  path,
  method: 'GET',
  options: Options(
    responseType: ResponseType.bytes,
    extra: const {
      sessionPolicyExtraKey: SessionRequestPolicy.protected,
    },
  ),
);
```

## Envelope и ошибки

HTTP 2xx сам по себе не подтверждает успешную бизнес-операцию. Для endpoint с
UTS envelope обязательно проверяется `success`. `success: false` создаёт
`ApiEnvelopeException` с `status`, `message`, `errors` и `requestId`.

`data: null` разрешается только явным `allowNullData: true`. HTTP 204 также
обрабатывается только таким вызовом. Binary endpoint использует `request<T>` и
`ResponseType.bytes`, не envelope parser.

`ApiTransportException` не является универсальной domain-ошибкой. Репозиторий
должен преобразовать её с учётом endpoint. Например, login 401 — неверные
учётные данные, protected 401 — окончание сессии, logout 401 — допустимое
завершение локального logout.

## Реальные HTTP endpoints

| Модуль | Метод и endpoint | Режим Handler | Policy |
|---|---|---|---|
| Programs | `GET /api/admissions/programs` | envelope | public |
| Documents | `GET <official PDF URL>` | raw bytes | public |
| Auth | `POST /api/auth/mobile/login` | raw JSON | login |
| Auth | `GET /api/auth/me` | raw JSON | protected |
| Auth | `PATCH /api/auth/profile` | raw JSON | protected |
| Auth | `POST /api/auth/mobile/logout` | raw/no body | logout |
| Schedule | `GET /api/student/me` | raw JSON | protected |
| Schedule | `GET /api/timetable/terms/all` | raw JSON | protected |
| Schedule | `GET /api/timetable/grid/byGroup` | raw JSON/query | protected |
| Attendance | `GET /api/attendance/myStatus` | raw JSON/query | protected |
| Attendance | `POST /api/attendance/checkin/pin` | raw JSON | protected |
| Attendance | `POST /api/attendance/checkin` | raw JSON | protected |
| Attendance | `POST /api/attendance/checkin/location` | raw JSON | protected |
| Attendance | `GET /api/attendance/mySummary` | raw JSON/query | protected |
| References | `GET /api/subject/all` | raw JSON/query | protected |
| References | `GET /api/room/all` | raw JSON | protected |
| References | `GET /api/studentgroups/curatorCandidates` | raw JSON | protected |
| References | `GET /api/student/groups` | raw JSON | protected |
| Photo | `GET /api/profile/photo/{fileName}` | raw bytes | protected |
| Photo | `POST /api/profile/photo` | raw multipart, 60 s | protected |
| Photo | `DELETE /api/profile/photo` | raw/no body | protected |
| Photo | `GET /api/profile/photo/state` | raw JSON | protected |

`public` в таблице означает отсутствие protected/login/logout policy; Handler
всё равно использует общий Dio и его interceptor chain.

## Авторизация и восстановление сессии

`AuthController.checkSession()` делегирует восстановление в
`AuthRepository.restoreSession()`. Реализация использует
`ApiClient.restoreAccessToken()`, затем подтверждает пользователя через
`GET /api/auth/me`. Controller проверяет актуальность операции и роль полного
профиля; при необходимости завершает неподдерживаемую сессию.

При входе controller начинает новое поколение сессии, а
`ApiAuthRepository.login()` отправляет mobile login с метаданными устройства,
принимает токены и выполняет единственный последующий GET `/api/auth/me`.
Предварительная роль из login не публикуется как подтверждённая авторизация.
Временный отказ GET после успешного login передаётся как
`AuthLoginProfileSyncFailure`; повтор синхронизации не повторяет login.

Timeout, HTTP 429/5xx или потеря сети при refresh не удаляют Refresh Token.
Состояние `profileSyncFailed` предлагает повторить только GET `/api/auth/me` или
безопасно отменить вход. Полный профиль из `/me` является источником username,
ФИО, фотографии, телефона и permissions.

## SessionCoordinator и HTTP 401

Поколение сессии — монотонный номер. Очистка токенов увеличивает его, а каждый
`ApiClient` фиксирует поколение при создании. Поэтому поздний HTTP 200
пользователя A не обновит состояние пользователя B, а поздний 401 A не завершит
сессию B.

`SessionRequestPolicy` задаётся через `Options.extra`:

- `public` — публичный endpoint;
- `login` — 401 обрабатывается как отказ входа;
- `protected` — 401 публикует `SessionExpiredEvent`;
- `logout` — 401 допускает локальное завершение logout.

Нельзя вручную отправлять protected-запрос без `protectedSessionOptions`.

## Расписание и посещаемость

`ScheduleRepository` отвечает за student profile, terms и timetable.
`ScheduleReferenceRepository` — за независимые справочники.
`AttendanceCheckinRepository` — за статус и QR/PIN check-in. Один
`ApiScheduleRepository` реализует эти контракты и `AttendanceLocationRepository`; provider wiring в
`schedule_repository_providers.dart` создаёт один адаптер общего ApiHandler.
Отдельные HTTP-клиенты не создаются.

`ScheduleController` управляет неделей/семестром и сохраняет fencing ответов
по request ID. Ошибка смены недели — `ScheduleFailure`, её локализация принадлежит
Schedule Presentation. `AttendanceActionController` находится в Attendance
Application и сериализует отправки по занятию. Статус и результат сбрасываются
централизованной очисткой сессии. Там же сбрасывается `currentScheduleProvider`:
снимок главной не переносится в следующую сессию. DTO расписания и посещаемости
находятся в соответствующих Data-каталогах.

QR payload сначала локально проверяется `AttendanceQrPayload`; повторная
отправка ограничивается `QrSubmissionGate`. Check-in является изменяющей
операцией и не получает автоматический retry.

QR/PIN передают `deviceID` из существующего `SecureDeviceIdentityService` через
`deviceIdentityProvider`. Это прежний 43-символьный deviceKey; ключ хранения и
его lifecycle не менялись, очистка пользовательских кешей не меняет устройство.
При ошибке чтения ключа отметка без deviceID не отправляется. `X-UTS-Client`
строится из `MobileDeviceInfoService` (платформа в нижнем регистре/фактическая
версия приложения), без вручную заданной версии. Все POST используют JSON и
существующие ApiHandler/protectedSessionOptions, без отдельного HTTP-клиента.
QR передаёт `sessionID_Enc` и `token`, PIN — `sessionID_Enc` и строковый `code`,
включая ведущие нули. Локальный AppLock PIN с посещаемостью не связан.

Формат PIN посещаемости задан `attendancePinLength` и `isValidAttendancePin`
в существующем Attendance Domain. Presentation, Application и граница API
используют одно правило: ровно четыре ASCII-цифры, включая ведущие нули.
Некорректный формат не отправляется серверу; правильный по формату, но неверный
код проверяется и ограничивается сервером, без локального счётчика попыток.
`AttendanceFailureCode` даёт типизированное представление details.code,
сохраняя исходный serverCode и прежний fallback неизвестных/отсутствующих кодов.
`AttendanceCheckinStatus` (0/1/2/3) намеренно отделён от `AttendanceRecordStatus`
истории (1/2/3/4): их числовые протоколы различаются. DTO использует типизированные
значения для проверки, публичный результат сохраняет прежние поля API.

Успех проверяется по `success:true` и валидному `data`: `status` только 0/2,
verdict present/late/already/already-teacher/corrected, nullable previousStatus
только null/1/3 и обязательный boolean askLocation. Внешний API status=200 не
является статусом посещаемости. Повреждённый результат не публикуется как успех.
Ошибки распознаются по `details.code`, включая shared_phone/stale/locked и
maintenance/not_for_app; английский message не используется для решений или UI.
opensAt/closesAt проверяются как календарное yyyy-MM-dd HH:mm и отображаются как
время кампуса без конвертации часового пояса; minutes/left показываются через
ARB. Неизвестный код даёт общую локализованную ошибку, пустые 401/503 — typed
HTTP failure. Feature сам не вызывает refresh/logout для not_for_app; общая
серверная авторизация не менялась. Ограничение попыток PIN остаётся серверным.

После принятой отметки action-state сразу хранит результат. Обновление статуса
и сводки независимо: его ошибка не отменяет отметку и не задерживает QR из-за
GPS. Только при askLocation=true Presentation объясняет назначение разрешения
через RU/KK/EN диалог и вызывает `sendRequestedLocation`. Для QR это происходит
после закрытия сканера; успех также остаётся виден на карточке занятия. Отказ от
передачи/разрешения отправляет denied; GPS без доступной позиции — unavailable,
таймаут — timeout, неподдерживаемая платформа — unsupported. Только ok содержит
lat/lng/accuracyM. Ложные координаты не формируются. Location endpoint разбирает
`saved/reason`, включая no_checkin/already, отдельно от check-in result.

`DeviceAttendanceLocationService` получает один fix через geolocator (20 секунд
после ответа на запрос разрешения),
затем отменяет stream. Android foreground service не настраивается, iOS
allowBackgroundLocationUpdates=false. Уход в hidden/paused/detached, смена
поколения серверной сессии и dispose action-контроллера отменяют сбор. Открытый
системный диалог разрешения ОС нельзя закрыть через geolocator; поздний ответ не
запустит GPS после отмены. Application проверяет generation/epoch/foreground
после каждого await и хранит запрос только в пределах 10 минут после успеха.
Location отправляется не более одного раза для занятия в текущем lifecycle;
ошибка передачи не вызывает повторный check-in и не отменяет успех. Состояние
запроса location сбрасывается в существующем invalidateUserSessionCache; сама
авторизация и ApiClient/TokenStore/SessionCoordinator не изменялись.
Координаты не сохраняются в хранилище или логах, история перемещений не ведётся.

Ответ `requestPermission` может прийти до lifecycle `resumed`. Поэтому временный
`inactive` не завершает получение как unavailable: сервис ждёт resumed перед
стартом GPS и выдачей статуса отказа. Переход в hidden/paused/detached, cancel
при logout/смене поколения/dispose и таймаут прерывают также это ожидание; позднее
разрешение не запускает GPS заново. Время выбора в системном диалоге не расходует
20-секундный бюджет получения позиции. Проверка состояния сервисов и разрешений
тоже ограничена таймаутом. Используется `getPositionStream` с отменой после одного
fix, а не неотменяемый Future `getCurrentPosition`; фонового получения нет.
Регрессия воспроизводит permission-result в inactive → resumed и проверяет
реальную цепочку check-in → GPS → POST location с тем же sessionID_Enc, status=ok,
lat/lng/accuracyM и обработкой saved/reason. Временная диагностика геолокации
удалена; payload, координаты, идентификаторы и токены не выводятся в логи.
Проверки исправления permission/lifecycle: `flutter analyze` без замечаний,
полный `flutter test` — 601 passed (596 исходных + 5 регрессий). Тест гонки
permission-result до resumed падал до исправления и проходит после него.

Платформы: добавлены только Android COARSE/FINE_LOCATION и iOS
NSLocationWhenInUseUsageDescription с EN/RU/KK переводами. Background permission,
UIBackgroundModes/location и Always permission не добавлены. Проект iOS
использует SPM; при будущей сборке/разрешении пакетов окружение
`BYPASS_PERMISSION_LOCATION_ALWAYS=1` исключает необязательный Always-код
geolocator_apple из бинарника. Нативная сборка в этой задаче не выполняется.
Регрессии проверяют wire JSON/заголовки, все verdict и machine codes,
сохранность deviceID, отказ/timeout/отмену GPS, отсутствие дублей, logout и RU/KK/EN.
На устройствах остаётся проверить камеру, системные разрешения (включая отказ
навсегда и приблизительную позицию), реальный GPS, переход в фон и logout во
время системного диалога, а также интеграцию с UTS.MS-Timetable/Gateway.

Проверки актуализации QR/PIN: полный `flutter test` — 596 passed
(532 исходных + 64 новых); после финальной сверки отдельно повторены wire-contract
тесты с действительно пустыми HTTP 401/503. `flutter gen-l10n` и `flutter analyze`
проходят. Нативные сборки и проверка реального GPS/сервера здесь не выполнялись.

Сводка посещаемости отделена в `AttendanceSummaryRepository`. Ответ обязан
соответствовать запрошенному `termIdEnc`; повреждённый ответ не превращается в
пустую статистику.

## Профиль и фотографии

Изменение логина и телефона аккаунта выполняется через `AuthRepository.updateProfile`,
после чего профиль повторно подтверждается `/api/auth/me`. Если PATCH сохранён,
но GET временно недоступен, UI может повторить только синхронизацию.

Анкета, документы, контакты, общежитие, заметки и раскрытие закрытых полей
используют `PersonCardRepository`. Контракт и typed failures принадлежат Domain.
`PersonCardController` передаёт `CardUpdate<T>`: снимок секции и изменения
с ключами `CardField`. Полный JSON заменяемой сервером секции, даты, flags очистки
и контактные лица сериализуются только в `person_card_dto.dart`. Application
сохраняет текущий телефон аккаунта, передаваемый UI как входное значение,
координирует изменения места прибытия и контактных лиц. Локализованные сообщения
остаются в Presentation.

`ProfileImagePicker` и `ProfileImageSource` — независимый контракт выбора файла.
`DeviceProfileImagePicker` в Data инкапсулирует image_picker и прежние параметры
размера/качества. ProfilePhotoController не импортирует plugin.

`ProfilePhotoRepository` сохраняет отдельные правила binary download,
multipart upload, модерации и удаления. Upload не повторяется автоматически.
После мутации `ProfilePhotoController` синхронизирует `AuthUser`, чтобы dashboard
и profile screen наблюдали один источник данных.

## Силлабусы, Home и общие компоненты

`syllabus_models.dart` содержит независимые модели и правила выбора вариантов,
`syllabus_enrollment_view.dart` — фильтрацию по типу зачисления.
`syllabus_dto.dart` и `syllabus_json.dart` в Data разбирают ответы сервера.
Форматирование и подписи языков находятся в Syllabus Presentation.
Providers сохраняют прежние ключи кеша, отсутствие автоматического retry и
централизованную очистку при завершении сессии.

`upcomingSessions(sessions, now)` в Home Application выбирает прежние три ещё
не завершившихся занятия без изменения входного списка. UI передаёт время.
Home использует снимок текущей недели независимо от просмотра недель расписания.

Большие Profile, Schedule, Attendance и Syllabus экраны разделены на части
библиотек: screens, dialogs и группы widgets. Dart `part` сохраняет приватные
формы и компоненты внутри библиотеки и прежние публичные маршруты.
Эти части не являются отдельными слоями и не импортируют Data.

Глобальные настройки остаются в `lib/shared/widgets`; академические подписи
студента — в `features/student/shared`. `StudentGlassCard` намеренно остаётся
по согласованному пути `lib/shared/widgets/student_glass_card.dart`.
Существующие варианты стеклянных секций с другими параметрами сохранены,
чтобы не менять дизайн. FloatingGlassDock и его поведение не изменялись.

## Локальная защита приложения

`features/app_lock` — отдельный feature: Domain содержит независимые настройки,
контракты хранилища/биометрии и результаты проверки; Data — secure storage и
адаптер `local_auth`; Application — Riverpod-контроллер, wiring и привязку к
серверной сессии; Presentation — корневой gate, создание/ввод PIN и секцию
безопасности профиля. Нет глобального singleton, отдельного HTTP-клиента или
второй системы серверной авторизации. ApiClient, ApiHandler, TokenStore и
SessionCoordinator не менялись.

При запуске контейнера `appLockStartupProvider` один раз проверяет наличие
включённой защиты. Если её нет, сохраняется Welcome. Если она есть, запускается
существующий `AuthController.checkSession()`: refresh и `/auth/me` должны
подтвердить серверную сессию. Затем `bindSession` читает сохранённую локальную
привязку из той же secure-записи. При новом подтверждённом входе паролем создаётся
случайная 256-битная привязка `local-session:...`, без переноса PIN прежней сессии.
При восстановлении и refresh привязка, PIN и ограничения сохраняются без записи.
Это локальный идентификатор lifecycle серверной сессии, не серверный account ID.
Смена аккаунта требует нового входа; logout/revocation/смена пароля очищают
привязку существующим lifecycle. Редактируемый username не используется.

`studentID_Enc` больше не запрашивается для защиты: постоянство шифротекста между
запросами не гарантируется контрактом клиента. Прежнее сравнение Enc с полем
`account` при несовпадении возвращало пустые настройки и открывало gate, хотя
verifier оставался в secure storage. Теперь несовпадение явной привязки — ошибка,
а не «PIN отключён». Старые v1 записи при подтверждённом восстановлении серверной
сессии сохраняют прежнее поле `account` как непрозрачную локальную привязку, без
сопоставления с новым Enc и без перезаписи PIN. Стабильный серверный subject в
текущем AuthUser отсутствует; спекулятивный разбор JWT не добавляется.
При ошибке чтения gate остаётся закрытым с Retry/logout;
если защита уже обнаружена, последующее отсутствие записи/настроек также
считается ошибкой, а не разрешением создать пустую запись.
ни PIN, ни биометрия не восстанавливают отозванную сессию и не дают автономного
offline-входа. Поведение временных ошибок refresh остаётся прежним: локальная
защита не удаляет серверные токены из-за отсутствия интернета.

`AppLockGate` находится над корневым Navigator и глобальными overlays. Пока
идут проверки, настройка или разблокировка, защищённый Navigator отсутствует в
дереве, включая вложенные маршруты, семантику и док. Диалоги блокировки живут в
отдельном Navigator. Back/deep links не могут открыть закрытое дерево; после
успеха оно создаётся с StudentHomeScreen. Разблокировка хранится только в
контейнере процесса: rebuild, смена locale и pause/resume её не сбрасывают.
Автоматический биометрический запрос выполняется один раз за локальную
блокировку; после отмены остаётся ручная кнопка и резервный PIN.

После успешного входа паролем (включая отложенную синхронизацию `/me`)
предлагается добровольное создание четырёхзначного PIN с подтверждением.
Пропуск сохраняется в secure storage, поэтому обычные запуски не повторяют
предложение. После создания доступна добровольная системная биометрия; без PIN
она недоступна. Изменение и отключение PIN требуют текущего PIN, а разрешение
на изменение однократное и отзывается при закрытии экрана. Замена/отключение PIN
отключает биометрию. Её повторное включение требует системной проверки.

Хранилище — отдельная версия JSON `uts.app_lock.v1` в существующем
flutter_secure_storage, не TokenStore и не SharedPreferences. Оно содержит
локальную привязку сессии в поле `account`, факт обработки предложения, случайную соль 32 байта из
`Random.secure`, verifier PBKDF2-HMAC-SHA256 (600 000 итераций, 256 бит),
настройку биометрии, счётчик и UTC deadline. Используется реализация пакета
`cryptography`, без собственной криптографии; сравнение — constant-time helper
того же пакета. Формат и параметры проверяются строго. На iOS запись привязана
к устройству (`first_unlock_this_device`). PIN существует только в памяти
ввода/derivation, не попадает в routes, semantics, preferences, токены или логи.
Временные байты verifier копируются до уничтожения ключа и очищаются после
сравнения; Dart строки нельзя гарантированно затереть, поэтому гарантии
безопасного стирания PIN из памяти не заявляются.

Android AppLock использует `encryptedSharedPreferences: true` и
`resetOnError: false`, как существующие TokenStore/DeviceIdentity. Имя хранилища,
префикс и ключ `uts.app_lock.v1` сохранены. В flutter_secure_storage 9.2.4 первое
чтение ESP переносит legacy-записи в зашифрованное хранилище. Смешение режимов
давало воспроизводимый сбой: startup читал PIN через legacy backend, restore
серверной сессии переносил его через ESP, затем bindSession читал старый backend
и получал null. Теперь миграция выполняется плагином до startup-проверки, а
последующие операции используют тот же ESP backend. JSON v1 с прежним Enc и с
локальной привязкой имеют одну схему и не требуют удаления/пересоздания verifier.
Отсутствующие обязательные поля (включая явно nullable salt/hash/deadline)
считаются повреждением записи. Частичный verifier не восстанавливается догадками:
gate остаётся закрытым, доступен существующий подтверждаемый выход и повторный
серверный вход. Автоматического reset/удаления при ошибке нет.
Debug-диагностика AppLock пишет только фиксированную фазу и runtimeType ошибки,
без message/details, содержимого записи, PIN, токенов и идентификаторов; в release
выключена. Нативный Keystore и реальный перенос на устройстве требуют ручной
проверки: unit-тест воспроизводит модель миграции установленного плагина.

Попытка сохраняется **до** derivation. Каждые пять ошибок дают ожидание
30, 60, 120, 240, 480, затем не более 900 секунд. Счётчик и deadline переживают
перезапуск, успех PIN/биометрии сбрасывает их. Прерванная проверка расходует
попытку; ошибки чтения/записи никогда не дают доступа. Операции Data стоят в
одной очереди, контроллер не допускает параллельных проверок. Ошибочные попытки
не удаляют пользовательские данные. Биометрия может разблокировать приложение
во время локального ожидания только после успешной системной проверки.

`AuthController` вызывает `endSession()` в существующем пути logout/revocation/
смены пароля. Сразу увеличивается локальный epoch и закрывается gate, поздние
результаты проверок отбрасываются. Удаление secure record выполняется после
ожидающих записей, включая создание привязки до attach(); при ошибке оно остаётся
обязательным к повтору. Очистка
пользовательских кешей по-прежнему централизована в `invalidateUserSessionCache`.
Контроллер локальной защиты намеренно не инвалидируется вместе с кешами: иначе
можно потерять незавершённую очистку. При смене аккаунта старый verifier не
используется. «Забыли PIN?» сначала подтверждает завершение сессии, затем
вызывает существующий logout и открывает login. Новый PIN доступен после новой
серверной авторизации, без сохранения доступа к прежнему защищённому дереву.

`local_auth` 3.0.2 используется только на Android/iOS с `biometricOnly: true` и
`persistAcrossBackgrounding: false`. PIN устройства не становится резервным PIN
приложения. Отмена, отсутствие оборудования/enrollment, временный/постоянный
lockout и платформенные ошибки имеют локализованный PIN fallback. Android:
USE_BIOMETRIC, FlutterFragmentActivity и AppCompat themes; существующий
`uts.mobile/device_info` MethodChannel сохранён. iOS: NSFaceIDUsageDescription
и зарегистрированные в Xcode InfoPlist.strings EN/RU/KK. macOS/Windows registrants
обновляются pub get автоматически, но биометрия на этих платформах выключена.

Ограничения: четыре цифры имеют всего 10 000 вариантов. Соль и дорогой KDF
замедляют перебор, но не заменяют защищённость Keychain/Keystore. Root/jailbreak,
чтение памяти, подмена кода, восстановление старого secure record, удаление
данных приложения или изменение часов на скомпрометированном устройстве могут
обойти локальные ограничения. Это защита интерфейса на обычном устройстве,
не шифрование серверных данных PIN-кодом и не дополнительный серверный фактор.
Биометрия доверяет всем зарегистрированным в системе биометрическим данным.
Snapshot/app-switcher privacy и блокировка при resume в этот сценарий не входят.

На физических Android/iOS нужно проверить системные диалоги Face ID/Touch ID/
отпечатка, отсутствие оборудования и enrollment, cancel/lockout/API errors,
отсутствие device-passcode fallback, холодный запуск/kill во время проверки,
secure storage после перезагрузки, смену аккаунта, logout/revocation/смену пароля,
доступность и увеличенный текст на телефоне/планшете. На Windows нет проверки
нативных iOS сборки/подписей; APK/AAB/IPA в этой задаче не создаются.

Проверки реализации: `flutter gen-l10n`, `flutter analyze` и полный
`flutter test` — 532 passed (528 существующих + 4 проверки миграции). Тесты покрывают
реальное secure-record/PBKDF2 хранение и throttling, контроллер и гонки,
local_auth adapter, root navigation gate, logout/revocation/password change,
добровольную настройку, подтверждение PIN и адаптивный RU/KK/EN UI.

## Локализация

Исходные строки находятся в `lib/l10n/app_ru.arb`, `app_kk.arb` и
`app_en.arb`. Новые пользовательские сообщения добавляются во все три файла.
`app_localizations*.dart` генерируются Flutter gen-l10n; ARB остаются источником
истины.

В студенческих экранах используется context.l10n; повторные обращения кешируются
локально. Подписи LessonType используют существующий enum, подписи языка
силлабуса разделяются учебным планом и деталями. Ошибки локализуются внутри
соответствующего feature. Мобильные сессии, пароль и другие сценарии Auth
исключены из этого рефакторинга.

## Добавление API-репозитория

1. Определите domain interface, модели и typed failures.
2. Уточните фактический контракт endpoint: envelope, nullable data, binary или
   no-body response.
3. Выберите envelope-метод `ApiHandler` либо его raw `request<T>` для
   специальной семантики. Прямой `dioProvider` в feature-коде не используется.
4. Передайте корректный `SessionRequestPolicy` через `Options`.
5. Преобразуйте infrastructure failure в feature-specific failure. Не теряйте
   HTTP status и не заменяйте ошибку пустым списком.
6. Не добавляйте retry для POST/PATCH/DELETE без отдельного доказательства
   идемпотентности.
7. Добавьте тесты контракта, malformed response, ожидаемых HTTP status и stale
   generation, если endpoint связан с сессией.
8. Если данные user-scoped, добавьте provider в централизованную очистку кешей.

В логах и тестовых fixtures запрещены реальные JWT, cookie, пароли, PIN,
QR-token и персональные данные.

## Автоматический контроль студенческих границ

`flutter test test/student_architecture_test.dart` проверяет Domain, Data,
Presentation и разрешённые точки provider wiring, отсутствие JSON-конвертации
в Domain/Presentation и циклов import/export внутри студенческих модулей.
Проверяются относительные и package URI. Guard имеет отрицательные тесты.
Это статическая проверка исходников без сторонних зависимостей, не полный
анализатор Dart. Новые правила не распространяются на Auth или Admissions.
Связи с Auth за пределами student-графа не объявляются проверенными на отсутствие
циклов: существующая очистка кешей и синхронизация фото сохранены.

Дополнительные регрессионные проверки:
`person_card_controller_test.dart` — координация анкеты и состояние при отказе;
`upcoming_sessions_test.dart` — время, сортировка, лимит и неизменность входа.
Существующие тесты перенесены на DTO/контракты без удаления сценариев и assertions.

## Результат рефакторинга 2026-12-02

Аудит A01–A14 отсутствует. Статус каждого из A01, A02, A03, A04, A05, A06, A07,
A08, A09, A10, A11, A12, A13, A14: не сопоставлен; исправление конкретного замечания
не заявляется. Основание работ — эта документация, задание и зависимости кода.

Единственное изменение кода вне student и тестов —
`lib/features/auth/application/user_session_cache.dart`: импорт перемещённого
AttendanceActionController и сброс currentScheduleProvider. Оно необходимо для
provider wiring и изоляции студенческого кеша; алгоритмы AuthController,
репозитории Auth, TokenStore, ApiClient, ApiHandler и SessionCoordinator не менялись.
Admissions, backend, зависимости, API-пути/методы/payload и политики запросов
не изменялись. Новый retry изменяющих операций не добавлялся.
Проверки не заменяют ручную проверку на реальном устройстве и staging API.

### Итоговое дерево и перечень файлов

M — изменён, A — добавлен, R — перенесён; без отметки — существующий неизменённый файл.
Дерево одновременно служит полным перечнем изменений внутри student.

```text
lib/features/student/
├── attendance/
│   ├── application/
│   │   ├── attendance_action_controller.dart [A]
│   │   └── attendance_summary_provider.dart
│   ├── data/
│   │   ├── api_attendance_summary_repository.dart [M]
│   │   └── attendance_dto.dart [A]
│   ├── domain/
│   │   ├── attendance_checkin_repository.dart [A]
│   │   ├── attendance_models.dart [R]
│   │   ├── attendance_summary_repository.dart
│   │   └── attendance_summary.dart [M]
│   └── presentation/
│       ├── widgets/
│       │   ├── attendance_score_card.dart [A]
│       │   ├── attendance_summary_content.dart [A]
│       │   └── attendance_summary_sections.dart [A]
│       ├── attendance_panel.dart [R]
│       ├── attendance_qr_scanner.dart [R]
│       └── attendance_summary_screen.dart [M]
├── home/
│   ├── application/
│   │   └── upcoming_sessions.dart [A]
│   └── presentation/
│       └── student_dashboard_screen.dart [M]
├── profile/
│   ├── application/
│   │   ├── person_card_controller.dart [M]
│   │   └── profile_photo_controller.dart [M]
│   ├── data/
│   │   ├── api_person_card_repository.dart [M]
│   │   ├── api_profile_photo_repository.dart [M]
│   │   ├── device_profile_image_picker.dart [A]
│   │   └── person_card_dto.dart [A]
│   ├── domain/
│   │   ├── person_card_failure.dart [A]
│   │   ├── person_card_repository.dart [A]
│   │   ├── person_card.dart [M]
│   │   ├── profile_image_picker.dart [A]
│   │   ├── profile_photo_repository.dart
│   │   └── profile_photo.dart [M]
│   └── presentation/
│       ├── dialogs/
│       │   ├── profile_account_dialogs.dart [A]
│       │   └── profile_field_dialogs.dart [A]
│       ├── screens/
│       │   ├── profile_contacts_screen.dart [A]
│       │   ├── profile_document_screen.dart [A]
│       │   ├── profile_personal_screen.dart [A]
│       │   └── profile_study_screen.dart [A]
│       ├── widgets/
│       │   ├── profile_contact_fields.dart [A]
│       │   ├── profile_detail_rows.dart [A]
│       │   ├── profile_detail_sections.dart [A]
│       │   ├── profile_identity_fields.dart [A]
│       │   └── profile_identity_notice.dart [A]
│       ├── mobile_sessions_screen.dart
│       ├── profile_card_forms.dart [M]
│       ├── profile_detail_screens.dart [M]
│       ├── profile_edit_forms.dart [M]
│       ├── profile_labels.dart [M]
│       └── student_profile_screen.dart [M]
├── schedule/
│   ├── application/
│   │   ├── schedule_controller.dart [M]
│   │   ├── schedule_references_controller.dart [M]
│   │   └── schedule_repository_providers.dart [A]
│   ├── data/
│   │   ├── api_schedule_repository.dart [M]
│   │   └── schedule_dto.dart [A]
│   ├── domain/
│   │   ├── schedule_models.dart [M]
│   │   ├── schedule_reference_repository.dart [A]
│   │   ├── schedule_references.dart
│   │   └── schedule_repository.dart [M]
│   └── presentation/
│       ├── widgets/
│       │   ├── lesson_card.dart [M]
│       │   ├── lesson_details_sheet.dart [M]
│       │   ├── schedule_day_strip.dart
│       │   ├── schedule_header.dart
│       │   ├── schedule_states.dart [A]
│       │   └── schedule_week_list.dart
│       ├── schedule_error_localization.dart [A]
│       ├── schedule_screen.dart [M]
│       └── schedule_view_mode.dart
├── shared/
│   └── academic_localizations.dart [M]
├── shell/
│   └── presentation/
│       ├── floating_glass_dock.dart
│       ├── student_shell_navigation.dart
│       └── student_shell.dart
└── syllabus/
    ├── application/
    │   └── syllabus_providers.dart
    ├── data/
    │   ├── api_syllabus_repository.dart [M]
    │   ├── syllabus_dto.dart [A]
    │   └── syllabus_json.dart [A]
    ├── domain/
    │   ├── syllabus_enrollment_view.dart
    │   ├── syllabus_failure.dart
    │   ├── syllabus_models.dart [M]
    │   └── syllabus_repository.dart
    └── presentation/
        ├── widgets/
        │   ├── curriculum_discipline.dart [A]
        │   ├── curriculum_plan.dart [A]
        │   ├── syllabus_content.dart [A]
        │   ├── syllabus_detail_elements.dart [A]
        │   ├── syllabus_document_header.dart [A]
        │   ├── syllabus_information.dart [A]
        │   ├── syllabus_section_layout.dart [A]
        │   └── syllabus_topics.dart [A]
        ├── curriculum_screen.dart [M]
        ├── syllabus_details_screen.dart [M]
        ├── syllabus_formatters.dart [A]
        ├── syllabus_labels.dart [A]
        ├── syllabus_material_screen.dart [M]
        └── syllabus_screen.dart
```

Перемещения:

- `lib/features/student/schedule/domain/attendance_models.dart` → `lib/features/student/attendance/domain/attendance_models.dart`.
- `lib/features/student/schedule/presentation/attendance_panel.dart` → `lib/features/student/attendance/presentation/attendance_panel.dart`.
- `lib/features/student/schedule/presentation/attendance_qr_scanner.dart` → `lib/features/student/attendance/presentation/attendance_qr_scanner.dart`.

Удалённые исходные файлы после разделения ответственности:

- `lib/features/student/syllabus/domain/syllabus_json.dart` — преобразования распределены между Data, Presentation и чистой проверкой ссылок в Domain.

Изменения вне дерева student:

```text
M docs/architecture.md
M lib/features/auth/application/user_session_cache.dart
M test/attendance_summary_test.dart
M test/attendance_test.dart
M test/person_card_test.dart
M test/profile_contacts_screen_test.dart
M test/profile_personal_screen_test.dart
M test/profile_photo_test.dart
M test/schedule_test.dart
M test/student_localization_test.dart
M test/student_shell_test.dart
M test/syllabus/syllabus_enrollment_view_test.dart
M test/syllabus/syllabus_fixture.dart
M test/syllabus/syllabus_models_test.dart
A test/person_card_controller_test.dart
A test/student_architecture_test.dart
A test/upcoming_sessions_test.dart
```

### Итоговые проверки

- `flutter gen-l10n` — успешно; изменений ARB/сгенерированных Dart нет.
- `flutter analyze` — No issues found.
- `flutter test` — 368 passed: 358 исходных + 10 новых; сценарии не удалены.
- `git diff --check` — без ошибок.
- `git status` — только перечисленные изменения; commit/push/merge не выполнялись.

Ограничения: A01–A14 недоступны для сопоставления; статический guard проверяет
student-граф, а не исключённые модули и все возможности синтаксиса Dart.
Визуальная регрессия на физических телефонах/планшетах и интеграция с реальным
сервером не запускались; сохранность UI/API подтверждается переносом без смены
контрактов и существующими widget/repository/QR/session тестами.

## Академический календарь студента

`lib/features/student/academic_calendar` — отдельный read-only feature. Вход —
стеклянная карточка на главной; экран открывается во вложенном Navigator Shell.
Три вкладки дока сохранены. Пока открыт календарь (включая его диалоги),
FloatingGlassDock и глобальная кнопка настроек скрыты через существующий observer.
Back сначала закрывает диалог, затем возвращает на главную с восстановлением
элементов Shell. Нижний safe inset задан внутри прокручиваемого содержимого.

Endpoints, все GET через существующий ApiHandler с protectedSessionOptions:

- `/api/academicyear/all` — годы, без параметров;
- `/api/timetable/academic-calendar/period-types/options` — весь справочник;
- `/api/timetable/academic-calendar/me/full?academicYearIdEnc=...` — явно
  выбранный год; ID студента и группы не передаются.

Domain содержит независимые модели, включительные диапазоны календарных дат,
правила выбора года/активных и ближайших периодов, контракт репозитория и typed
failures. Data проверяет envelope success/status, структуру и типы обязательных
полей, nullable-поля, даты и соответствие ответа запрошенному году; повреждённый
ответ не превращается в пустой календарь. Application содержит wiring и Riverpod
providers. Отдельный autoDispose family-экземпляр на каждый year ID не позволяет
запоздалому ответу заменить другой год. Presentation владеет фильтрами,
раскрытием секций, HEX → Color и локализованным форматированием.

Основное и единственное представление — хронологический список. Сверху остаются
компактный выбор учебного года и информационный диалог с названием, описанием,
версией, датой публикации и предупреждениями. Месячная сетка, мини-календари года,
переключатель режимов, выбранная дата и действие «Сегодня» удалены вместе с
соответствующими UI-компонентами, локализациями и тестами.

Все текущие периоды показаны один раз в верхней секции: название из справочника,
диапазон, продолжительность, семестр, прогресс, оставшиеся дни и серверная учебная
неделя при её наличии. При отсутствии текущих периодов секция не создаётся.
Предстоящие периоды отсортированы по началу и сгруппированы по месяцу начала;
завершённые свёрнуты по умолчанию. Карточки содержат единый диапазон дат и
небольшой индикатор серверного цвета рядом с полным названием. Вся информация
доступна непосредственно в карточке: модального окна периода и переходов нет.
Локализованный диапазон дат использует названия месяцев без отдельного повтора
начальной даты. Текущие периоды выделены фоном и типографикой, прогресс скруглён;
завершённые используют менее акцентный текст. Метаданные компактно переносятся
по ширине. Фильтры оформлены мягкой заливкой без дополнительных рамок.
Фильтры типа и семестра (включая отсутствие семестра) применяются ко всем секциям,
имеют сброс и пустое состояние без дополнительных запросов. На планшете карточки
располагаются в две колонки, при увеличенном тексте возвращаются к одной.
RU/KK/EN, поворот экрана и масштаб 200% покрыты widget-тестами.

Отдельная сворачиваемая секция «Учебные недели и исключения» сохраняет доступ ко
всем terms, их диапазонам, weeks и exceptions независимо от фильтров, наличия
периодов и сегодняшней даты. Номера недель не вычисляются клиентом.

`dateStart`, `dateEnd`, exception.date разбираются строго как yyyy-MM-dd и
хранятся в UTC midnight **только как представление компонентов DateOnly для
арифметики**; timezone-конвертация не выполняется. Сегодня строится из локальных
компонентов даты. Продолжительность включает обе границы; оставшиеся дни —
разница с датой окончания (в последний день 0). Прогресс включает сегодняшний
день. `publishedAt` отдельно проверяется как UTC timestamp. Недели берутся
исключительно из terms.weeks; exceptions не меняют их номера и не считаются
автоматически государственными праздниками или выходными.

periodType — int, сопоставление с option.value, включая 10+ и isActive:false.
Названия выбираются для RU/KK/EN с fallback RU → EN → KK → code, обновляются при
смене языка без запросов. Цвета — только API, некорректный HEX и неизвестный тип
используют нейтральный токен темы; неизвестный ID и неактивность явно подписаны.
Справочник хранится в сессии, не загружается при фильтрации и раскрытии секций. Ошибка
справочника имеет Retry без вымышленных типов. Из warnings показываются только
локализованные StudyTermMismatch, InvalidTerm, WeeksDoNotCoverTerm; неизвестные
коды не ломают экран, административные сообщения не выводятся.

HTTP 400/401/403/404/409/429/5xx и timeout/offline/malformed имеют отдельные
состояния. 404 только для me/full означает отсутствие назначения. 403, включая
not_for_app, не вызывает feature refresh/logout: сетевой и auth-код не менялись.
Первичная загрузка, обновление жестом, пустые годы/опубликованный календарь и
повторная попытка поддержаны. При смене года прежний календарь удаляется из UI
до результата нового запроса, включая ошибку.

В invalidateUserSessionCache зарегистрированы calendarYearsProvider,
calendarTypesProvider, calendarSelectionProvider, academicCalendarProvider
(все family-ключи) и academicCalendarRepositoryProvider. Постоянного хранилища
нет. Результаты после dispose отбрасываются Riverpod; существующий ApiClient
дополнительно обеспечивает fencing поколения сессии.

### Ограничения подтверждённого API-контракта

Контракт ACADEMIC_CALENDAR_MOBILE_API.md подтверждает для `/academicyear/all`
массив data и academicYearID_Enc, но не задаёт поля отображаемого названия или
числового начала года. В проекте нет repository/fixture самого этого endpoint;
поле academicYear встречается в EducationProgram и syllabus DTO/test. Поэтому
academicYear поддержано как необязательная строка без спекулятивных aliases.
При отсутствии названия показана локализованная пометка и позиция в ответе,
выбран первый год; начало года не выдумывается. Для гарантированного
автоматического выбора года требуется подтвердить label/start-year поля endpoint.

Production Gateway не проверялся этой задачей. Утверждение приложенного
контракта об обязательном отказе не считается подтверждённым: пользователь
сообщил об HTTP 200 в Postman. Возможный отказ корректно обрабатывается без
изменения Gateway. Fixtures тестов содержат обезличенные примеры из контракта;
mock/demo данные в production не добавлены.
