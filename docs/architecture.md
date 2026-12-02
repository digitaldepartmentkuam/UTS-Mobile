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

`AuthController.checkSession()` читает Refresh Token, выполняет mobile refresh и подтверждает
пользователя через `GET /api/auth/me`.

Вход выполняется последовательно:

1. `POST /api/auth/mobile/login`;
2. проверка предварительной роли `STUDENT`;
3. `GET /api/auth/me`;
4. проверка поколения и роли полного профиля;
5. публикация `AuthState.authenticated`.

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

`ScheduleRepository` объединяет загрузку student profile, terms, timetable,
справочников и attendance actions. `ScheduleController` управляет неделей и
локальными фильтрами. `AttendanceActionController` сериализует QR/PIN check-in.

QR payload сначала локально проверяется `AttendanceQrPayload`; повторная
отправка ограничивается `QrSubmissionGate`. Check-in является изменяющей
операцией и не получает автоматический retry.

Сводка посещаемости отделена в `AttendanceSummaryRepository`. Ответ обязан
соответствовать запрошенному `termIdEnc`; повреждённый ответ не превращается в
пустую статистику.

## Профиль и фотографии

Изменение текстовых данных выполняется через `AuthRepository.updateProfile`,
после чего профиль повторно подтверждается `/api/auth/me`. Если PATCH сохранён,
но GET временно недоступен, UI может повторить только синхронизацию.

`ProfilePhotoRepository` сохраняет отдельные правила binary download,
multipart upload, модерации и удаления. Upload не повторяется автоматически.
После мутации `ProfilePhotoController` синхронизирует `AuthUser`, чтобы dashboard
и profile screen наблюдали один источник данных.

## Локализация

Исходные строки находятся в `lib/l10n/app_ru.arb`, `app_kk.arb` и
`app_en.arb`. Новые пользовательские сообщения добавляются во все три файла.
`app_localizations*.dart` генерируются Flutter gen-l10n; ARB остаются источником
истины.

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
