# API-контракт дистанционных курсов T.D36 для UTS Mobile

**Версия документа** 1.0 · **ветка** `master` · **исследованный commit** `4669640840ba5e921e24674355b97eec92f01d59`

Студент получает свои дистанционные курсы и расписание работ, открывает доступную работу, изучает материалы, отправляет ответ, читает историю проверки и принимает зачтённую работу. Один активный курс может содержать несколько работ одной недели. Ниже описан контракт по исходникам. Адрес Gateway берётся из конфигурации Flutter, а `gateway.example`, токены и ID в примерах синтетические.

[Маршруты](#1-маршруты-через-gateway) · [Состояния](#3-жизненный-цикл-сроки-и-прогресс) · [Сверка submit](#5-неопределённый-результат-submit) · [Файлы](#6-файлы-и-транспортные-лимиты) · [Авторизация](#8-авторизация-allowlist-и-общие-отказы) · [Модели](#9-сериализация-и-модели) · [Fixtures](#10-синтетические-fixtures-для-flutter) · [Уведомления](#11-уведомления-дистанционных-курсов)

## 1. Маршруты через Gateway

| Метод и путь | Query / тело | Успех | Доступ в сервисе |
|---|---|---|---|
| GET `/api/tasks/remote/my` | — | `ApiResponse<List<MyRemoteCourseDTO>>` | Авторизованный студент, собственные активные зачисления |
| GET `/api/tasks/my/detail` | `assignmentIdEnc` | `ApiResponse<MakeupWorkDTO>` | Авторизованный студент, собственная открытая работа |
| GET `/api/subject/all` | `pageNumber`, `pageSize`, `searchTerm`, `sortBy`, `isDescending`, `ids` | `ApiResponse<PaginatedResponse<SubjectListItemDTO>>` | Любая авторизованная учётная запись с числовым `user_id` |
| GET `/api/tasks/settings/upload-rules` | — | `ApiResponse<UploadRulesDTO>` | Любая авторизованная учётная запись |
| GET `/api/tasks/bank/files/download` | `fileIdEnc` из `taskFiles[].fileID_Enc` | Файл, 200/206 | Проверка доступа к материалу |
| GET `/api/tasks/submissions/download` | `fileIdEnc` из `submissions[].files[].fileID_Enc` | Файл, 200/206 | Проверка доступа к попытке |
| POST `/api/tasks/submissions/submit` | Multipart, без query | `ApiResponse<SubmissionDTO>` | Студент-владелец, открытая работа в допустимом статусе |
| POST `/api/tasks/my/accept` | `CloseAssignmentRequest`, без query | `ApiResponse<bool>` | Студент-владелец, работа ожидает принятия |

Gateway направляет `/api/tasks/{**catch-all}` в Tasks и `/api/subject/{**catch-all}` в Admin с тем же путём. Для всех восьми методов требуется `Authorization: Bearer <mobile-access-token>`. У GET тела и request `Content-Type` нет. Для JSON рекомендуемый `Accept: application/json`, для файлов `Accept: */*`. Заголовки CSRF, версии приложения и идентификатора идемпотентности эти методы не требуют. В HTTP-примерах `Host` условный. Cookie не нужен. Условия Gateway и коды, общие для всех восьми методов, приведены в §8. Полные тела успешных ответов и выбранных ошибок приведены в §10, на них ссылается каждый маршрут.

Источники: `UTS.Gateway/appsettings.json:181–191,366–376` (YARP), `UTS.Gateway/Program.cs:160–172,229` (pipeline), атрибуты методов в §2.

## 2. Контракты методов

### GET /api/tasks/remote/my

Запрос без параметров и DTO. Возвращает весь список, включая пустой `[]`, без пагинации. Сообщение 200 — `The courses loaded.`. 400 — `Student profile required.` для service principal либо `Your student profile could not be resolved.` при невозможности разрешить профиль. 500 — `An error occurred in the distance courses.`. Общий helper умеет возвращать 404 для ошибки с окончанием `not found.`, но `MyAsync` такой ошибки не выдаёт. У контроллера нет машинных кодов для этих отказов. Ответы **F01–F04**, ошибки **E01/E04**.

```http
GET /api/tasks/remote/my HTTP/1.1
Host: gateway.example
Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN
Accept: application/json
```

Источники: `UTS.MS-Tasks/Controllers/RemoteController.cs:169–177,201–211,224–255` (`MyAsync`, `Run`, `Error`, `CurrentUserId`), `UTS.MS-Tasks/Services/RemoteCourseService.cs:673–729` (`MyAsync`).

### GET /api/tasks/my/detail

Обязательный по смыслу query `assignmentIdEnc`, один URL-кодированный зашифрованный ID, без значения по умолчанию. Сигнатура принимает nullable string, проверяет вручную. Тела нет. 200 — `Task retrieved.` с содержимым, материалами и историей. 400 — `Student profile required.` при отсутствии допустимого claim в контроллере или `A valid assignmentIdEnc is required.` при пустом/нерасшифровываемом ID. 404 — `Task not found.` при отсутствующей или чужой работе, неразрешённом профиле, будущем открытии, `Cancelled` или `Superseded` (для T.D36). 500 — `An error occurred while loading the task.`. Отдельных машинных кодов нет. Ответы **F05–F13**, ошибка **E05**.

```http
GET /api/tasks/my/detail?assignmentIdEnc=enc-assignment-1 HTTP/1.1
Host: gateway.example
Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN
Accept: application/json
```

Источники: `UTS.MS-Tasks/Controllers/MyTasksController.cs:50–71,122–147` (`DetailAsync`, `CurrentUserId`, `TryDecryptIdAsync`), `UTS.MS-Tasks/Services/ISubmissionService.cs:105–114,159–233,294–436` (`StudentIdAsync`, `GetForStudentAsync`, `MapRemoteAsync`, `MapAsync`).

### GET /api/subject/all

Запрос без тела. Все параметры опциональны. Имена ниже совпадают с параметрами контроллера.

| Query | Тип | По умолчанию | Правило |
|---|---|---|---|
| `pageNumber` | int32 | 1 | Нумерация с 1, передавать положительное |
| `pageSize` | int32 | 50 | Положительное. В этом action/service верхний предел и clamp отсутствуют. Практичный размер для пачки ID — 100 |
| `searchTerm` | string? | null | Поиск подстроки по имени или коду; регистр/сравнение зависят от collation БД |
| `sortBy` | string | `SubjectName` | Имя EF-свойства с точным регистром, см. ниже |
| `isDescending` | bool | false | `true` или `false` |
| `ids` | string? | null | Одна строка с ID через запятую, не повторяемый query и не JSON-массив |

Соберите параметр `ids` через URL encoder с percent-encoding как минимум для символов Base64 `+`, `/`, `=`. Запятая может быть закодирована как `%2C`. Admin удаляет пустые сегменты, обрезает пробелы, убирает дубли и берёт первые 100 различных токенов **до** декодирования ID. Невалидные токены пропускаются. Если строка дошла в binder как `null` (включая стандартную нормализацию пустой/пробельной строки), фильтр отсутствует. Непустая строка без валидных ID даёт пустую выборку. Несуществующий расшифрованный ID отсутствует в `items`, отдельной ошибки нет. Поиск и пагинация применяются также при `ids`. При отсутствии необходимых ID вообще не вызывайте справочник. Результат сопоставляется по `subjectID_Enc`, не по порядку.

В `sortBy` передаётся `EF.Property<object>`. Стабильные поля справочника — `SubjectName`, `SubjectID`, `SubjectCode`. В модели есть и mapped audit-поля `DateCreated`, `DateUpdated`, `UpdatedBy`. Закрытого списка в action нет. Сортировку по навигации `Curriculum` не используйте. При пустом значении, дошедшем до сервиса, применяется `SubjectID` ASC. Ошибки EF, включая неверное имя свойства, сервис превращает в пустую страницу при 200; это не доказательство отсутствия данных. В запросе пагинация не валидируется атрибутами `PaginatedResponse`; нулевой размер может сломать вычисление `totalPages` при сериализации. Для некорректного типа параметра возможен автоматический 400. Название одно, `name`, независимо от локали; поле `code` nullable. Привязки к профилю, зачислению или роли студента нет.

`remote/my` и Admin шифруют одно и то же числовое значение из справочника через общий детерминированный SecurityManager. В одной согласованной конфигурации шифротексты совпадают. Между окружениями с различной конфигурацией эта сопоставимость не гарантируется. Используйте выданные ID как непрозрачные строки.

200 — `Subjects retrieved successfully.`; 401 из action — `Current user not found.`, `details.code=signin`; 500 из catch action — `An error occurred while retrieving subjects.` (большая часть ошибок выборки поглощается внутри сервиса). Ответ **F18**, ошибки **E01/E06**.

```http
GET /api/subject/all?ids=enc-subject-11%2Cenc-subject-12&pageNumber=1&pageSize=100&sortBy=SubjectName&isDescending=false HTTP/1.1
Host: gateway.example
Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN
Accept: application/json
```

Источники: `UTS.MS-Admin/Controllers/SubjectController.cs:18–25,233–290` (`GetAllSubjectsAsync`), `UTS.MS-Admin/Controllers/MainController.cs:41–103` (`GetCurrentUserId`, `TryDecryptIdListAsync`, `CurrUserNotFound`), `UTS.MS-Admin/Services/ISubjectService.cs:200–254,351–362` (`GetAllAsync`, `MapToListItemDTO`), `UTS.MS-Admin/API/Data/Entities/Subject.cs:11–28`, `UTS.MS-Admin/API/Data/Entities/AuditableEntity.cs:9–19`, `UTS.MS-Tasks/Services/RemoteCourseService.cs:136–143,698–700` (`Enc`, `MyAsync`), `UTS.MS-Admin/Services/Security/ISecurityClient.cs:6–13`, `UTS.SecurityManager/Controllers/SecurityController.cs:12`.

### GET /api/tasks/settings/upload-rules

Запрос без параметров и DTO. `200 Upload rules.`, поля и единицы в §6, полный ответ **F14**. `500 An error occurred while loading the upload rules.` с `data:null`; пример **E07**. Профиль студента не запрашивается, `tasks.decide` относится к административным операциям настроек.

```http
GET /api/tasks/settings/upload-rules HTTP/1.1
Host: gateway.example
Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN
Accept: application/json
```

Источник: `UTS.MS-Tasks/Controllers/SettingsController.cs:11–13,25–51,112–113` (`UploadRulesAsync`, `Fail`).

### GET /api/tasks/bank/files/download

Query `fileIdEnc` обязателен по смыслу, nullable string в сигнатуре, без default. Передаётся ID материала. Без тела. 200/206 — бинарное содержимое. 400 — `A valid fileIdEnc is required.`; 403 — `You do not have access to this file.`; 404 — `File not found.` или `The stored file is missing.`; 416 — диапазон за границами; 500 — `An error occurred while downloading.`. Формат ошибок контроллера `ApiResponse<bool>`, `data:false`, без собственного машинного кода. Запрос и полный HTTP-ответ с заголовками в §6, JSON-ошибки **E08/E09**. Материал доступен студенту, если у него есть хотя бы одно назначение этого задания с уже наступившим открытием. Для staged-файла проверяется загрузивший аккаунт; для staff — `tasks.read`; service principal обходит эти проверки.

Источники: `UTS.MS-Tasks/Controllers/TaskBankController.cs:234–264` (`DownloadFileAsync`), `UTS.MS-Tasks/Services/TaskBankService.Files.cs:182–201` (`GetFileForDownloadAsync`).

### GET /api/tasks/submissions/download

Query `fileIdEnc` обязателен по смыслу, nullable string в сигнатуре, без default. Передаётся ID файла попытки. Без тела. 200/206, 400/403/404/416/500 и сообщения совпадают с материалами (§6, **E08/E09**). Сервер проверяет владельца попытки, а для дистанционной работы — связь попытки с элементом курса; также доступ имеют преподаватель курса в разрешённом scope, unscoped correction tier (`tasks.delete`) и service principal. Студенту `tasks.delete` не нужен. Запрос и полный HTTP-ответ в §6.

Источники: `UTS.MS-Tasks/Controllers/SubmissionController.cs:67–95,215–240` (`DownloadAsync`, `TryDecryptIdAsync`), `UTS.MS-Tasks/Services/ISubmissionService.cs:553–581` (`GetFileForDownloadAsync`).

### POST /api/tasks/submissions/submit

`Content-Type: multipart/form-data; boundary=...`; библиотека формирует boundary. Тип запроса — параметры action `[FromForm]`, отдельного класса request DTO нет. Поля и полные запросы в §4. 200 — `Attempt N submitted.`, полный ответ **F15**. 400 — проверка binder, ID/профиля, владельца, открытия, статуса, вида ответа, формата, числа попыток или файлов; список сообщений в §4. 413 возможен до обработки при лимите размера, 500 — `An error occurred while submitting.`, а общий 503 описан в §8. Отдельных машинных кодов бизнес-ошибок нет. Примеры **E10/E11**.

Источники: `UTS.MS-Tasks/Controllers/SubmissionController.cs:15–20,36–64` (`SubmitAsync`), `UTS.MS-Tasks/Services/ISubmissionService.cs:446–549` (`SubmitAsync`).

### POST /api/tasks/my/accept

`Content-Type: application/json`, тело `CloseAssignmentRequest`. Требуется `assignmentID_Enc`. `note` можно опустить, принять как null или передать, action его не использует. 200 — `data:true` и буквальное сообщение `Task accepted — the absence is marked as made up.` даже для курса. 400 — отсутствующий профиль/ID, чужое или неизвестное назначение, неверный статус или повтор; 500 — `An error occurred while closing the task.`. Дополнительно возможны стандартные ошибки binding (400 для malformed JSON, 415 для неподдерживаемого тела). Ответ **F16**, ошибка **E12**. Условия и чтение после мутации в §4.

```bash
curl -i 'https://gateway.example/api/tasks/my/accept' \
  -H 'Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN' \
  -H 'Accept: application/json' -H 'Content-Type: application/json' \
  --data '{"assignmentID_Enc":"enc-assignment-1"}'
```

Источники: `UTS.MS-Tasks/Controllers/MyTasksController.cs:74–95` (`AcceptAsync`), `UTS.MS-Tasks/Services/ISubmissionService.cs:734–775,811–821` (`AcceptAsync`, `LoadForStudentAsync`).

## 3. Жизненный цикл, сроки и прогресс

```mermaid
stateDiagram-v2
    [*] --> Assigned
    Assigned --> Submitted: submit при opened и доступной попытке
    ReturnedForRevision --> Submitted: повторный submit
    Submitted --> ReturnedForRevision: возврат или балл ниже минимума
    Submitted --> PassedAwaitingStudent: балл не ниже минимума
    PassedAwaitingStudent --> Accepted: accept
    Assigned --> Cancelled: снятие с курса
    Submitted --> Cancelled: снятие с курса
    ReturnedForRevision --> Cancelled: снятие с курса
    PassedAwaitingStudent --> Cancelled: снятие с курса
```

| Состояние | Detail / история | Материалы | Текст / файлы | Повтор | Принять | В прогрессе активного курса |
|---|---|---|---|---|---|---|
| 0 `Assigned`, до открытия | 404, список показывает строку с null ID | 403 для этого назначения, если нет иной открытой выдачи того же материала | — | — | — | В `total` |
| 0 `Assigned`, открыто | Да / может быть пусто | Да | По виду ответа | Обычно первая попытка | — | В `total` |
| 1 `Submitted`, на проверке | Да / да | Да | — | — | — | В `total` |
| 2 `ReturnedForRevision` | Да / да | Да | По виду ответа | Да, пока лимит не исчерпан | — | В `total` |
| 3 `PassedAwaitingStudent` | Да / да | Да | — | — | Да | Только в `total` |
| 4 `Accepted` | Да / да | Да | — | — | — | В `accepted` и `total` |
| 5 `Superseded` | 404 | По отдельной файловой проверке | — | — | — | Исключено |
| 6 `Cancelled` | 404 | По отдельной файловой проверке | — | — | — | Исключено |

Таблица предполагает `opened=true` для читаемых строк. Если расписание перенесло открытие в будущее, сервер detail/submit снова применяет проверку даты. `accept` проверяет статус и владельца без сравнения дат. Снятие с курса скрывает карточку, отменяет четыре незакрытых состояния и сохраняет `Accepted`; такая принятая работа доступна по ранее известному ID. При повторном зачислении принятые работы сохраняются, для остальных элементов без живой работы создаются новые назначения с новыми ID. Для курса сценарий «другое задание» отключён. `Superseded` предусмотрен общим модулем отработок и отфильтрован для T.D36.

| Поле | Серверная семантика |
|---|---|
| `semesterNo` | Номер семестра из записи учебного периода Timetable. Это метаданные курса |
| `weekNo` | Номер недели учебного периода, начиная с 1; учитель может разместить несколько работ |
| `mode` | `0 Weekly`: от понедельника недели № 1 (понедельник недели, содержащей дату старта периода) прибавить `7 × (weekNo − 1)` дней. Открытие в понедельник в 00:00, дедлайн в воскресенье включительно. `1 Window`: открытие/дедлайн всех работ по включительным границам курса; при неполном окне код `Bounds` применяет Weekly |
| `opensAt`, `opened` | В списке `yyyy-MM-dd`, в `detail.remote.opensAt` — `yyyy-MM-dd HH:mm`. Пустое открытие или `OpensAt <= DateTime.Now` даёт true. До открытия `assignmentID_Enc:null` |
| `due`, `deadlineDate` | Последний своевременный календарный день в `yyyy-MM-dd`. `windowStart`, `windowEnd` и `detail.date` — тоже календарные строки. `detail.date` — дата открытия или назначения |
| `overdue` | Дедлайн раньше текущего дня и статус Assigned/ReturnedForRevision. Применяйте полученный bool |
| `isLate` | Снимок при сдаче, `now.Date > deadline.Date`; сдача после срока разрешена при выполнении прочих условий |
| `assignedAt`, `submittedAt`, `reviewedAt` | Строки `yyyy-MM-dd HH:mm` местного времени Tasks, с точностью до минут, без offset |
| `accepted`, `total` | Сервер считает `Accepted` и все живые работы, включая будущие. Веб показывает `round(100 × accepted / total)`, при `total=0` показывает 0% и пустой список |
| `points`, `finalPoints` | В списке — балл последней **оценённой** попытки по `attemptNo` (может сохраняться после попытки без балла). В detail `finalPoints` ставится при Accepted, а конкретная оценка — `submissions[].review.points`. `null` означает отсутствие балла; 0 — выставленная оценка |

В домене Tasks сроки/времена — `DateTime`/nullable `DateTime`, DTO заранее форматирует их в строки. Строки дат не являются сериализованными `DateOnly` либо `DateTimeOffset`. Сравнения используют локальные `DateTime.Now`/`Today` процесса. Базовый compose задаёт Tasks `TZ=Asia/Almaty`; версия `docker-compose.prod.yml:140–145` для Tasks не переопределяет `TZ`. `responseTime` конвертируется отдельно в UTC ISO 8601 с `Z`. Используйте `opened`, `overdue`, `isLate` от сервера, а строки дат отображайте как календарные даты/время кампуса. Сортировка курсов — `TermStart` DESC, затем ID ASC. Работы — `WeekNo`, затем `SortOrder` по возрастанию, дополнительный tie-break в `MyAsync` отсутствует. История — `attemptNo` DESC; порядок файлов задания — ID ASC.

Источники: `UTS.MS-Tasks/Services/RemoteCourseService.cs:51–60,95–123,153–181,328–344,360–385,413–418,575–729` (`Bounds`, `LatestPointsAsync`, `EnrollAsync`, `UnenrollAsync`, `MyAsync`), `UTS.MS-Tasks/Services/ISubmissionService.cs:62–63,159–233,294–436,494–504,586–663,734–787`, `docker-compose.yml:295–306`, `UTS.Frontend/src/pages/Tasks/Remote/MyRemoteCourses.jsx:34–100` (`MyRemoteCourses`).

## 4. Отправка и принятие работы

### Multipart submit

| Имя части | Тип | Обязательность / default |
|---|---|---|
| `assignmentID_Enc` | строка | Обязателен непустой и расшифровываемый ID. В body передаётся исходное значение без URL-кодирования |
| `answerText` | строка | Опционально по форме, обязательно для Text; отсутствующее/пустое/whitespace превращается в null. Сохранённый текст обрезан с краёв. В сервисе нет отдельного ограничения длины текста; действуют лимиты формы/БД |
| `answerFormat` | строковое представление целого числа | Опционально, при отсутствии null. Допустимы 0–4 из `TextFormat`. Сервер проверяет enum даже без текста, а `expectedTextFormat` из задания служит подсказкой и не сравнивается с отправленным значением |
| `files` | файл с `filename` и своей MIME-меткой | Используйте несколько частей с одинаковым именем `files`, без суффикса `[]`. Нулевые файлы игнорируются. В исходных данных параметры nullable, при отсутствии список пуст |

Сервер для `File=0` требует хотя бы один непустой файл, для `Text=1` — непустой после trim текст, для `TextOrFile=2` — хотя бы один из двух. Текст и файлы вместе разрешены; `TextOrFile` показывает оба элемента ввода в вебе, а сервер также не запрещает дополнительный вид ответа для File/Text. Отдельного enum «обязательны оба» нет. Лимит `MaxAttempts` читается из настроек (fallback 0, unlimited; диапазон настройки 0–20). В студенческих DTO и upload-rules это значение отсутствует. Просрочка и лимит управляются сервером. Допустимы только `Assigned` и `ReturnedForRevision`, после открытия и при принадлежности студенту.

| HTTP 400 | Точное сообщение или шаблон |
|---|---|
| Нет числового user_id в action / service principal | `Only a signed-in student can submit.` |
| Плохой assignment | `A valid assignmentID_Enc is required.` |
| Профиль / работа / владелец | `Your student profile could not be resolved.` / `Assignment not found.` / `This task is not assigned to you.` |
| Открытие / статус | `This task opens on dd.MM.yyyy.` / `This task is not open for submission.` |
| Вид ответа | `This task requires a file.` / `This task requires a written answer.` / `Attach a file or write an answer.` |
| Формат | `Invalid answer format.` для числового значения вне enum. Для нецелого значения возможен automatic ValidationProblemDetails с объектом `errors` |
| Попытки | `You have used all N attempt(s).` |
| Файлы | `Too many files in one submission (max 20).` / `File type '.ext' is not allowed. Allowed: CSV.` / `'name' exceeds the N MB limit.` / `Failed to store the uploaded file(s).` |

Следующие команды иллюстративные.

```bash
# 1. Только текст
curl -i 'https://gateway.example/api/tasks/submissions/submit' \
  -H 'Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN' -H 'Accept: application/json' \
  -F 'assignmentID_Enc=enc-assignment-1' --form-string 'answerText=Ответ' -F 'answerFormat=0'

# 2. Один файл
curl -i 'https://gateway.example/api/tasks/submissions/submit' \
  -H 'Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN' -H 'Accept: application/json' \
  -F 'assignmentID_Enc=enc-assignment-file' -F 'files=@answer.pdf;type=application/pdf'

# 3. Несколько файлов
curl -i 'https://gateway.example/api/tasks/submissions/submit' \
  -H 'Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN' -H 'Accept: application/json' \
  -F 'assignmentID_Enc=enc-assignment-file' \
  -F 'files=@answer.pdf;type=application/pdf' -F 'files=@figure.png;type=image/png'

# 4. Текст и файл
curl -i 'https://gateway.example/api/tasks/submissions/submit' \
  -H 'Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN' -H 'Accept: application/json' \
  -F 'assignmentID_Enc=enc-assignment-mixed' \
  --form-string 'answerText=Подробности в приложении.' -F 'answerFormat=0' \
  -F 'files=@answer.pdf;type=application/pdf'

# 5. Повторная попытка для того же назначения после возврата
curl -i 'https://gateway.example/api/tasks/submissions/submit' \
  -H 'Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN' -H 'Accept: application/json' \
  -F 'assignmentID_Enc=enc-assignment-1' --form-string 'answerText=Исправленный ответ' -F 'answerFormat=0'
```

Источники: `UTS.MS-Tasks/Controllers/SubmissionController.cs:36–64` (`SubmitAsync`), `UTS.MS-Tasks/Services/ISubmissionService.cs:62–63,446–549` (`SubmitAsync`), `UTS.MS-Tasks/Services/ISettingsService.cs:79–87` (`UpdateAsync`), `UTS.MS-Tasks/Services/IFileStorageService.cs:52–116` (`SaveAsync`), `UTS.Frontend/src/services/tasksService.js:501–524` (`submissionService.submit`), `UTS.Frontend/src/pages/Tasks/MyMakeupDetail.jsx:84–109,253–322`.

### Accept и обновление экранов

После разрешения профиля и проверки владельца `AcceptAsync` допускает ровно `PassedAwaitingStudent`. Повтор после сохранения даёт 400 `This task is not awaiting your decision.`. Остальные 400 — `Student profile required.`, `A valid assignmentID_Enc is required.`, `Your student profile could not be resolved.`, `Assignment not found.`, `This task is not assigned to you.`. Метод сохраняет статус `Accepted` и `StudentClosedAt`. Для T.D36 у записи нет требования об отработке, поэтому синхронизация отметки в Timetable пропускается. Повторное чтение `my/detail` показывает `assignmentStatus:4` и `finalPoints`, а `remote/my` увеличивает `accepted` на единицу при неизменном `total` у активного курса, если параллельно ничего не менялось. После 200 вызовите оба GET, detail для экрана и remote/my для списка. После неопределённого результата сначала проверьте те же GET. Веб после accept загружает detail и отображает отдельное сообщение для дистанционной работы.

Источники: `UTS.MS-Tasks/Controllers/MyTasksController.cs:74–95`, `UTS.MS-Tasks/Services/ISubmissionService.cs:191–195,734–775,811–821`, `UTS.MS-Tasks/Services/RemoteCourseService.cs:673–729`, `UTS.Frontend/src/pages/Tasks/MyMakeupDetail.jsx:116–124`.

## 5. Неопределённый результат submit

1. Tasks проверяет профиль, владельца, открытие, статус, ответ, enum и попытки. Считает существующие строки, выставляет `AttemptNo=Count+1`, записывает попытку отдельным `SaveChangesAsync` для получения ID.
2. По этому ID валидирует файлы и пишет их на том. При штатном отказе storage сервис удаляет ранее созданную попытку через отдельный `SaveChangesAsync`. Ошибка при сохранении файлов чистит уже учтённые файлы best effort, частично записанный текущий файл может остаться. Создание каталога выполняется вне catch записи файлов.
3. Следующий `SaveChangesAsync` сохраняет метаданные файлов и обновляет статус на Submitted. Затем идут очередь AI, уведомление и шифрование ID для ответа. Исключение или потеря ответа после записи может скрыть успешную сдачу. Общая транзакция на все шаги и idempotency key отсутствуют. При чтении между шагами возможна попытка без метаданных файлов при старом статусе. Сервер не передаёт клиентский cancellation token в операции записи этого action.
4. История читает таблицы напрямую с `AsNoTracking`, без кеша попыток. Новая строка может читаться сразу после первого commit, полные метаданные и Submitted — после второго. Гарантированная задержка не задана. Из-за отдельных чтений параллельный GET может смешать снимки. Последняя попытка — наибольший `attemptNo`, а не наибольшая строка даты.
5. При параллельных запросах с одинаковым `Count+1` уникальный индекс `(AssignmentID, AttemptNo)` допускает одну такую вставку; ошибка второй может прийти как 500. Это не сериализует всю операцию. Запрос, увидевший новую строку и ещё старый статус, может получить следующий номер и тоже записаться при наличии попыток. Последовательный повтор после перехода в Submitted обычно даёт 400 по статусу. Повтор после нового возврата может создать новую попытку. Гонка отмены, повторной сдачи и проверки также не даёт согласованного снимка между запросами.

До первой вставки гарантированно отказывают серверные проверки профиля/ID, владельца, открытия, статуса, вида ответа, enum и лимита попыток для **данного** запроса. Известный автоматический 400 binder, достоверный 401 от auth gate, `not_for_app` и `maintenance` также опережают действие. Файловый 400 приходит после вставки и штатного удаления, может быть виден промежуточный результат. Прерывание, общий 500 или 5xx прокси не доказывают отсутствие записи. Даже при 413 учитывайте слой ответа: явный отказ в разборе body опережает действие, произвольную ошибку соединения не трактуйте как этот отказ.

| Событие | Действие Flutter |
|---|---|
| Перед submit | Сохранить черновик и текущие `submissionID_Enc`/`attemptNo`, локальное время запроса, нормализованный текст/формат и список имён/размеров. Блокировать повторное нажатие до результата/сверки |
| Тайм-аут, обрыв, отмена, неясный 5xx | Оставить черновик, пометить результат неопределённым. После восстановления вызвать `my/detail`, при промежуточном или старом снимке повторить GET с ограниченной задержкой |
| 401 | Обновить сессию штатным способом и сначала читать `my/detail` от той же учётной записи. Подтверждённый auth-отказ относится только к этому HTTP-запросу; предыдущие отправки могли сохраниться |
| 503 `maintenance` | Уважать `Retry-After`, если есть, и после восстановления начать с GET. 503 с пустым телом может означать недоступную проверку сессии. При неизвестном происхождении 503 сохранять неопределённость |
| Есть новая попытка | Сравнить номер/ID с исходным снимком, текст, формат, время и метаданные файлов. При полностью видимом результате показать актуальную историю. Строка без ожидаемых файлов или противоречивый статус требуют повторного GET |
| Нет новой попытки | После нескольких чтений, при допустимом статусе, показать сохранённый черновик и предложить явную ручную отправку. Отсутствие записи на момент чтения не исключает поздний commit |
| 404 при сверке | Обновить `remote/my`, проверить доступность работы и сохранить черновик до разрешения ситуации |

По одному GET нельзя однозначно доказать, что новая попытка принадлежит конкретному запросу. В DTO нет client submission ID, server request ID обычно null, timestamp округлён до минуты, содержимое и метаданные могут совпасть у разных устройств, а сохранённый SHA-256 файлов не возвращается. Ответ 200 с конкретным `submissionID_Enc` подтверждает попытку, возвращённую данным запросом.

Источники: `UTS.MS-Tasks/Services/ISubmissionService.cs:159–195,294–319,402–437,446–548` (`GetForStudentAsync`, `MapAsync`, `SubmitAsync`), `UTS.MS-Tasks/API/Data/TasksDbContext.cs:195`, `UTS.MS-Tasks/uts-tasks.sql:325`, `UTS.MS-Tasks/Services/IFileStorageService.cs:52–116,232–245` (`SaveAsync`, `TryDelete`), `UTS.MS-Tasks/Controllers/SubmissionController.cs:42–64,236–240`.

## 6. Файлы и транспортные лимиты

`allowedTypes` по умолчанию `["docx","pdf","xlsx","png","jpg","jpeg","mp4"]`. `maxFileSizeMB=500` по умолчанию; фактический множитель 1024². `maxFilesPerSubmission=20`, `maxTaskFilesPerUpload=10`, `maxFilesPerTask=10`. Два последних относятся к преподавателю. `AllowedFileTypes` и `MaxFileSizeMB` читаются из `service_setting` Tasks, с fallback и 30-секундным кешем; размер можно настроить до 2000, но это не увеличивает транспортные caps. Сервер проверяет расширение (нижний регистр, без точки) и размер каждого непустого файла, используя длину `IFormFile`. GET нормализует ведущую точку и дубли в списке; валидатор загрузки делит исходный CSV и убирает регистр/пробелы, но не ведущую точку у элемента самой настройки. MIME ответа сохраняется из части файла, с fallback `application/octet-stream`; содержимое по MIME в этом коде не проверяется. SHA-256 используется при хранении, наружу не выдаётся.

| Слой | Ограничение по исходникам |
|---|---|
| Nginx (обе конфигурации) | `client_max_body_size 2200m` (MiB); специальные locations для submit/download группы, потоковая передача запроса и `proxy_read_timeout`/`proxy_send_timeout` 1800 s |
| Gateway Kestrel | 550 MiB = 576716800 B на префиксах `/api/tasks/submissions` и `/api/tasks/bank/files`; обычный cap Kestrel снаружи этих префиксов |
| Tasks Kestrel + action | 550 MiB весь запрос, включая delimiters и прочие поля; multipart section cap тот же. Стандартный разбор формы также имеет собственные ограничения |
| Хранилище Tasks | Лимит каждого файла и количества после разбора multipart. 20 × 500 MiB в одном запросе не вместятся. Поля для aggregate cap в DTO нет |

Источники: `UTS.MS-Tasks/Controllers/SettingsController.cs:25–50` (`UploadRulesAsync`), `UTS.MS-Tasks/Services/ISettingsService.cs:23–95`, `UTS.MS-Tasks/Services/IFileStorageService.cs:33–115`, `UTS.MS-Tasks/Services/TaskBankService.Files.cs:18`, `UTS.MS-Tasks/Controllers/SubmissionController.cs:20,36–44`, `UTS.MS-Tasks/Program.cs:20`, `UTS.Gateway/Program.cs:174–189`, `deploy/nginx/uts.conf:69,130–156`, `deploy/nginx/uts-realip.conf:101,162–188`.

### Оба скачивания

Оба возвращают `FileStreamResult` с `enableRangeProcessing:true`. На уровне Tasks нет редиректа. `Content-Type` — сохранённый MIME, `Content-Disposition: attachment` с исходным именем (`filename` и `filename*` формирует ASP.NET Core), `Accept-Ranges: bytes`, `Content-Length` — размер всего файла при 200 либо выбранного диапазона при 206. Для 206 `Content-Range: bytes start-end/total`, конец включителен. Для корректно оформленного, но невыполнимого диапазона — 416, `Content-Range: bytes */total`, длина 0. Многодиапазонные и синтаксически неверные запросы могут быть проигнорированы с полным 200. Контроллеры не задают ETag или Last-Modified. Проверенных сервером валидаторов для `If-Range` нет.

Для возобновления передавайте `Range: bytes=<длина локальной части>-`, проверяйте начало и общий размер в 206 и только затем дописывайте. При 200 замените локальную часть. При 416 сопоставьте размер, проверьте локальную часть или начните заново. При неизвестной неизменности файла проверка размера не заменяет валидатор. Разбирайте статус прежде MIME. Только 200/206 с ожидаемым файловым ответом направляйте в файл; на HTTP-ошибке используйте Content-Type для выбора JSON/ProblemDetails или обработки пустого/не-JSON ответа. Сам файл может иметь MIME `application/json`, поэтому признак по MIME один недостаточен.

После снятия с курса `remote/my` перестаёт давать курс, но обе файловые проверки **не проверяют активность зачисления**. Для материала достаточно любого открытого назначения, даже Cancelled. Для файла попытки — принадлежность попытки и наличие связанной записи. Кешированный ID ещё может работать. При отсутствии файла на диске `ResolvePath` возвращает null и сервер отвечает 404. Прерывание после начала потока клиент видит как неполное скачивание.

```http
GET /api/tasks/bank/files/download?fileIdEnc=enc-material-1 HTTP/1.1
Host: gateway.example
Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN
Accept: */*

HTTP/1.1 200 OK
Content-Type: application/pdf
Content-Disposition: attachment; filename=worksheet.pdf; filename*=UTF-8''worksheet.pdf
Content-Length: 4096
Accept-Ranges: bytes

[4096 байт PDF]
```

```http
GET /api/tasks/submissions/download?fileIdEnc=enc-answer-file-1 HTTP/1.1
Host: gateway.example
Authorization: Bearer EXAMPLE_MOBILE_ACCESS_TOKEN
Accept: */*
Range: bytes=1024-

HTTP/1.1 206 Partial Content
Content-Type: application/pdf
Content-Disposition: attachment; filename=answer.pdf; filename*=UTF-8''answer.pdf
Content-Length: 3072
Accept-Ranges: bytes
Content-Range: bytes 1024-4095/4096

[3072 байта PDF]
```

Для того же файла при `Range: bytes=4096-` применимые заголовки следующие.

```http
HTTP/1.1 416 Range Not Satisfiable
Content-Type: application/pdf
Content-Disposition: attachment; filename=answer.pdf; filename*=UTF-8''answer.pdf
Accept-Ranges: bytes
Content-Range: bytes */4096
Content-Length: 0
```

Источники: `UTS.MS-Tasks/Controllers/TaskBankController.cs:234–264` (`DownloadFileAsync`), `UTS.MS-Tasks/Controllers/SubmissionController.cs:67–95` (`DownloadAsync`), `UTS.MS-Tasks/Services/IFileStorageService.cs:119–129,208` (`Resolve`), `UTS.MS-Tasks/Services/TaskBankService.Files.cs:182–201`, `UTS.MS-Tasks/Services/ISubmissionService.cs:553–581`, [ASP.NET Core 8 FileResultHelper](https://github.com/dotnet/aspnetcore/blob/v8.0.11/src/Shared/ResultsHelpers/FileResultHelper.cs#L83-L175).

## 7. Формат учебного контента

`taskBody` и `answerText` хранят сырой текст с отдельными тегами `taskBodyFormat` и `answerFormat`. `taskTitle` и описание используются как обычные строки. Веб применяет React `TaskContent` к телу и предпросмотру вводимого ответа. Зависимости браузера — React, Ant Design и лениво загружаемые KaTeX, его CSS/шрифты и ESM `katex/contrib/mhchem`.

| Wire | Хранение и вывод | Пример сырого текста |
|---|---|---|
| 0 `Plain` | Literal text, `white-space: pre-wrap`; переводы строк сохраняются | `Прочитайте условие.` + newline + `Ответьте на вопрос.` |
| 1 `Math` | LaTeX через KaTeX | `\frac{1}{2} + \sqrt{x}` |
| 2 `Chemistry` | LaTeX и химическая нотация mhchem | `\ce{2H2 + O2 -> 2H2O}` |
| 3 `Physics` | Тот же KaTeX и LaTeX для символов и единиц | `F = ma,\quad [F]=\mathrm{N}` |
| 4 `Code` | Literal `<pre><code>`, моноширинный, горизонтальный скролл и сохранение отступов/переносов | `for (var i = 0; i < 3; i++) { print(i); }` |

Для 1–3 строка без delimiters интерпретируется целиком как display formula. В смешанном тексте `$…$` — inline без переноса строки внутри, `$$…$$` — display (может быть многострочным), между ними текст экранируется как text node, каждый LF выводится как перенос. Например два ряда с литеральным LF и одиночным обратным слэшем в содержимом.

```text
Ускорение: $a = \frac{\Delta v}{\Delta t}$.
Тогда $$F = ma.$$
```

При сериализации JSON обратная косая черта экранируется как `\\`, перевод строки как `\n`. KaTeX использует `trust:false`, `strict:false`, `throwOnError:false`; некорректная формула отображается красным. HTML/Markdown и подсветка синтаксиса в этом компоненте не реализованы. Неизвестный формат попадает в Plain; пустой текст отображается как тире. Рендерер не утверждает поддержку всех пакетов TeX и отдельных движков физики/кода.

Источники: `UTS.Frontend/src/components/tasks/TaskContent.jsx:8–150` (`loadKatex`, `segment`, `TaskContent`), `UTS.Frontend/src/pages/Tasks/MyMakeupDetail.jsx:207,263–286`, `UTS.MS-Tasks/Services/ISubmissionService.cs:349–355,494–504`, `UTS.MS-Tasks/API/Data/Entities/TaskEnums.cs:79–86`.

## 8. Авторизация, Allowlist и общие отказы

Gateway и сервисы валидируют issuer, audience, срок и подпись JWT, clock skew 0. Для мобильного пользовательского токена Gateway проверяет единственные `client_type=mobile`, `sid` (или mapped ClaimTypes.Sid) с GUID формата D и `user_id` с положительным int, без `type` service. Проверка сессии — активная mobile session для соответствующего auth ID в Admin, возможен кратковременный кеш Gateway. Все восемь actions помечены `OpenToSignedIn`. Студенческие операции сопоставляют auth ID с StudentID сервером и проверяют владельца, `tasks.*` студенту не требуется. Для деталей профиля Tasks применяет свой кеш результата, для списка курсов вызывает Admin-сопоставление. `settings/upload-rules` и справочник не требуют зачисления. Staff/service варианты файлов см. §2.

| Требуемая запись exact-only | В исходном seed |
|---|---|
| `/api/tasks/remote/my$` | Отсутствует |
| `/api/tasks/my/detail$` | Отсутствует |
| `/api/subject/all$` | Отсутствует |
| `/api/tasks/settings/upload-rules$` | Покрыт строкой `/api/tasks/settings/upload-rules` с `ExactOnly=0` |
| `/api/tasks/bank/files/download$` | Отсутствует |
| `/api/tasks/submissions/download$` | Отсутствует |
| `/api/tasks/submissions/submit$` | Отсутствует |
| `/api/tasks/my/accept$` | Отсутствует |

Суффикс `$` обозначает exact-only в списке, в URL не передаётся. Проверка по пути, без метода и query, регистронезависимая. Core пути `/api/auth/mobile` и `/api/app`. Остальные идут из enabled rows Admin DB, Gateway читает snapshot (default 30 s), а до первой загрузки в памяти только Core. Исходный seed отражает только поставляемые записи. Staging/production allowlist не проверялась.

| HTTP | Тело, заголовки и трактовка |
|---|---|
| 400 | Ошибки action — `ApiResponse<T>`. Автоматический MVC 400 может быть `application/problem+json`, с `type,title,status,errors` (словарь) и обычно `traceId`. Message может быть локализован runtime |
| 401 | Gateway при некорректной комбинации claims выставляет 401 с пустым телом, без собственного `WWW-Authenticate`. Для отсутствующего/невалидного/просроченного JWT и отозванной сессии защищённое действие обычно получает Bearer challenge с пустым телом, `WWW-Authenticate: Bearer` (возможны параметры ошибки). Отдельный Admin 401 для отсутствующего `user_id` имеет JSON и `details.code=signin`. Пустой HTTP-пример **F19**, JSON **E01** |
| 403 | Файловый отказ имеет `ApiResponse<bool>`; код `not_for_app` от Gateway — `application/json; charset=utf-8` с `errors:["not_for_app"]` и `details.code`, поля `requestId` и `responseTime` отсутствуют (**F17**) |
| 404 | Контроллеры detail/download возвращают JSON конверт; для отсутствующего маршрута общего конверта не гарантируется. 404 detail до открытия — также способ скрыть ресурс |
| 413 | Возможен от Nginx (обычно HTML) или Kestrel при превышении request body (стандартный транспортный ответ, общий JSON не гарантирован); ошибка разбора multipart также может выглядеть как 400. `Retry-After` для 413 код не устанавливает |
| 503 `maintenance` | Gateway выдаёт JSON со структурой **F20**, `endsAt` — UTC ISO с секундами или null. При заданном конце `Retry-After` — целое число секунд, минимум 1. Исключение обслуживания для service/MainAdmin не относится к обычному студенту |
| 503 от проверки сессии | Пустое тело, без `Retry-After` (**F21**). Allowlist проверяется раньше сессии, maintenance позже. 5xx внешнего прокси могут иметь иной формат |
| 500 | Catch контроллеров возвращает `ApiResponse<T>` с `errors:[exception.Message]`; логику клиента на тексте исключения строить не следует |

Источники: `UTS.Gateway/Program.cs:63–88,160–172`, `UTS.Gateway/Middleware/MobileSessionValidationMiddleware.cs:38–141` (`InvokeAsync`), `UTS.Gateway/Middleware/MobileClientPaths.cs:44–89,121–155,159–222` (`Allows`, `RefuseAsync`, `MobileClientPathsRefresher`), `UTS.Gateway/Middleware/MaintenanceGate.cs:70–152`, `UTS.MS-Admin/Services/IMobileAccessService.cs:186–196` (`ForGatewayAsync`), `UTS.MS-Admin/uts-admin.sql:1845–1878`, `docs/db/mobile-api-paths-2026-12-03/02-uts-admin-mobile-api-seed.sql:5–38`, `UTS.MS-Tasks/Program.cs:114–151`, `UTS.MS-Admin/Program.cs:140–179`, `UTS.MS-Tasks/Services/External/AdminClient.cs:64`, `UTS.MS-Tasks/Services/ISubmissionService.cs:105–114`.

## 9. Сериализация и модели

Tasks и Admin используют ASP.NET Core MVC с System.Text.Json web defaults. `AddJsonOptions` добавляет лишь `UtcDateTimeJsonConverter`; camelCase сохраняет внутренние заглавные буквы и подчёркивание: `CourseID_Enc → courseID_Enc`, `AssignmentID_Enc → assignmentID_Enc`, `MaxFileSizeMB → maxFileSizeMB`. `subjectID_Enc`, `submissionID_Enc`, `fileID_Enc` передаются точно так же. В query используются собственные `assignmentIdEnc`, `fileIdEnc`. Enums передаются числом, часть полей DTO уже объявлена как int. `responseTime` — ISO 8601 UTC с Z, длина дробной части переменная. `DateTime` с Local переводится в UTC, Unspecified маркируется как UTC. Доменные форматированные строки проходят как есть. `T?` на открытом generic `ApiResponse<T>`: в неуспехе reference payload получает null, `T=bool` даёт false. В штатных конвертах Tasks/Admin null-поля сериализуются, единственное исключение здесь — `details` из-за `JsonIgnore(WhenWritingNull)`. У вручную писанных Gateway-конвертов поля отличаются.

В таблицах **да** в колонке «В JSON» означает, что штатный response serializer пишет поле даже при null. Для request указана обязательность самого поля. Nullable относится к wire-типу, а `?` в C# указан независимо. При чтении принимайте неизвестные поля и nullable значения. По умолчанию C# строки без инициализатора, которые объявлены nullable, равны null; коллекции из этих DTO инициализированы пустым списком; int/long = 0, bool = false. Строка `string.Empty` указана в определениях.

Источники: `UTS.MS-Tasks/Program.cs:34–37`, `UTS.MS-Admin/Program.cs:31–34`, `UTS.Common/Json/UtcDateTimeJsonConverter.cs:31–44`, `UTS.Common/Contracts/ApiResponse.cs:6–20`, `UTS.MS-Tasks/API/Data/Entities/TaskEnums.cs:3–4`.


### `MyRemoteCourseDTO`

Источник: `UTS.MS-Tasks/API/DTOs/RemoteDTOs.cs:170–183` (`MyRemoteCourseDTO`).

```csharp
public class MyRemoteCourseDTO
{
    public string? CourseID_Enc { get; set; }
    public string? SubjectID_Enc { get; set; }
    public string? StaffID_Enc { get; set; }
    public string TeacherName { get; set; } = string.Empty;
    public int SemesterNo { get; set; }
    public int Mode { get; set; }
    public string? WindowStart { get; set; }
    public string? WindowEnd { get; set; }
    public int Accepted { get; set; }
    public int Total { get; set; }
    public List<MyRemoteWorkDTO> Works { get; set; } = new();
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `courseID_Enc` | string | да | да | ID дистанционного курса | `"enc-course-1"` |
| `subjectID_Enc` | string | да | да | ID дисциплины для пакетного справочника | `"enc-subject-11"` |
| `staffID_Enc` | string | да | да | ID преподавателя курса | `"enc-staff-1"` |
| `teacherName` | string | нет | да | Отображаемое имя преподавателя, пустое при недоступном разрешении имени | `"Преподаватель A"` |
| `semesterNo` | number (integer) | нет | да | Номер семестра из учебного периода | `1` |
| `mode` | number (integer) | нет | да | RemoteMode (Weekly/Window) | `0` |
| `windowStart` | string | да | да | Начало окна, календарная дата | `"2026-12-07"` |
| `windowEnd` | string | да | да | Дедлайн окна, календарная дата | `"2026-12-13"` |
| `accepted` | number (integer) | нет | да | Числитель прогресса | `1` |
| `total` | number (integer) | нет | да | Знаменатель прогресса | `3` |
| `works` | array (MyRemoteWorkDTO) | нет | да | Список живых работ курса | `[]` |

### `MyRemoteWorkDTO`

Источник: `UTS.MS-Tasks/API/DTOs/RemoteDTOs.cs:185–196` (`MyRemoteWorkDTO`).

```csharp
public class MyRemoteWorkDTO
{
    public string? AssignmentID_Enc { get; set; }
    public int WeekNo { get; set; }
    public string TaskTitle { get; set; } = string.Empty;
    public int Status { get; set; }                        // AssignmentStatus
    public string? OpensAt { get; set; }
    public bool Opened { get; set; }
    public string? Due { get; set; }
    public bool Overdue { get; set; }
    public int? Points { get; set; }                       // the latest mark
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `assignmentID_Enc` | string | да | да | Непрозрачный ID назначения, null в списке до открытия | `"enc-assignment-1"` |
| `weekNo` | number (integer) | нет | да | Номер учебной недели | `4` |
| `taskTitle` | string | нет | да | Краткое название работы | `"Упражнение A"` |
| `status` | number (integer) | нет | да | AssignmentStatus | `0` |
| `opensAt` | string | да | да | Открытие, дата в списке / дата и минуты в RemoteWorkInfo | `"2026-12-07"` |
| `opened` | boolean | нет | да | Сервер разрешает открытие по времени | `true` |
| `due` | string | да | да | Последний своевременный день | `"2026-12-13"` |
| `overdue` | boolean | нет | да | Срок вышел для статуса, допускающего submit | `false` |
| `points` | number (integer) | да | да | Балл последней оценённой попытки | `0` |

### `MakeupWorkDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:389–437` (`MakeupWorkDTO`).

```csharp
public class MakeupWorkDTO
{
    public string? RequirementID_Enc { get; set; }
    public string? AssignmentID_Enc { get; set; }
    public string? StudentID_Enc { get; set; }
    // The student's own group — lets the reviewer UI resolve names by ROSTER (bounded)
    // instead of pulling the whole ~6k-student directory.
    public string? GroupID_Enc { get; set; }
    public string? SubjectID_Enc { get; set; }
    public int ActivityType { get; set; }
    public string Date { get; set; } = string.Empty;       // the missed class
    public int WeekNo { get; set; }
    public string? TopicTitle { get; set; }
    public int RequirementStatus { get; set; }
    public string? RequirementDeadline { get; set; }

    public string? TaskID_Enc { get; set; }
    public string TaskTitle { get; set; } = string.Empty;
    public string? TaskDescription { get; set; }
    public string TaskBody { get; set; } = string.Empty;
    public int TaskBodyFormat { get; set; }
    public int ExpectedAnswerKind { get; set; }
    public int? ExpectedTextFormat { get; set; }
    public List<TaskFileDTO> TaskFiles { get; set; } = new();   // T.D30 — the teacher's files to the task

    public int AssignmentStatus { get; set; }
    public string? DeadlineDate { get; set; }
    public bool Overdue { get; set; }
    public string AssignedAt { get; set; } = string.Empty;
    // Who handed the task out — the student's "ask this person about it" contact
    // (an authdetails id, resolved to a name client-side like every other person here).
    public string? AssignedByID_Enc { get; set; }
    // The same person as a STAFF id (2026-10-20) — the staff list the pages name people from carries staff
    // ids only, and an account id read as a staff id names someone else. Student surfaces only; null when the
    // account has no staff record.
    public string? AssignedByStaffID_Enc { get; set; }
    public int? FinalPoints { get; set; }                  // set once accepted
    public int MinPassingPoints { get; set; }              // so the UI can explain the verdict
    public bool AiGradingEnabled { get; set; }             // T.D29 — staff surfaces: AI checking is switched on
    public List<FollowupDTO> Followups { get; set; } = new();   // T.D31 — staff surfaces: reminders and due-date moves, newest first
    public string? BoundDeadline { get; set; }             // T.D31 — staff surfaces: RegDept's limit for the due date (bundle's earliest)
    public List<SubmissionDTO> Submissions { get; set; } = new();   // newest first
    // T.D24: one task given for several absences together — every absence it covers (this row's own
    // included), by date. Empty for a task of one absence.
    public List<CoveredAbsenceDTO> Covers { get; set; } = new();
    // T.D36 — set on a distance course's work (no absence behind it: RequirementID_Enc is null, Date is the day it
    // opens, WeekNo the course's week); null on a make-up.
    public RemoteWorkInfoDTO? Remote { get; set; }
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `requirementID_Enc` | string | да | да | ID требования отработки, у T.D36 null | `null` |
| `assignmentID_Enc` | string | да | да | Непрозрачный ID назначения, null в списке до открытия | `"enc-assignment-1"` |
| `studentID_Enc` | string | да | да | ID студента | `"enc-student-1"` |
| `groupID_Enc` | string | да | да | ID группы, у T.D36 null | `null` |
| `subjectID_Enc` | string | да | да | ID дисциплины для пакетного справочника | `"enc-subject-11"` |
| `activityType` | number (integer) | нет | да | ActivityType, у T.D36 всегда 0 (заполнитель) | `0` |
| `date` | string | нет | да | Календарная дата, у T.D36 дата открытия либо назначения | `"2026-12-07"` |
| `weekNo` | number (integer) | нет | да | Номер учебной недели | `4` |
| `topicTitle` | string | да | да | Тема отработки, у T.D36 null | `null` |
| `requirementStatus` | number (integer) | нет | да | У T.D36 synthetic Assigned=1/Completed=2 | `1` |
| `requirementDeadline` | string | да | да | Срок требования, у T.D36 null | `null` |
| `taskID_Enc` | string | да | да | ID шаблона задания из банка | `"enc-task-1"` |
| `taskTitle` | string | нет | да | Краткое название работы | `"Упражнение A"` |
| `taskDescription` | string | да | да | Опциональное описание | `"Описание"` |
| `taskBody` | string | нет | да | Текст задания | `"Прочитайте условие"` |
| `taskBodyFormat` | number (integer) | нет | да | TextFormat тела | `0` |
| `expectedAnswerKind` | number (integer) | нет | да | AnswerKind | `1` |
| `expectedTextFormat` | number (integer) | да | да | Подсказка TextFormat, nullable | `null` |
| `taskFiles` | array (TaskFileDTO) | нет | да | Материалы задания | `[]` |
| `assignmentStatus` | number (integer) | нет | да | AssignmentStatus | `0` |
| `deadlineDate` | string | да | да | Дедлайн назначения | `"2026-12-13"` |
| `overdue` | boolean | нет | да | Срок вышел для статуса, допускающего submit | `false` |
| `assignedAt` | string | нет | да | Дата и минуты назначения, локальная строка | `"2026-12-07 10:11"` |
| `assignedByID_Enc` | string | да | да | ID аккаунта назначившего | `"enc-auth-1"` |
| `assignedByStaffID_Enc` | string | да | да | ID сотрудника назначившего, если разрешён | `"enc-staff-1"` |
| `finalPoints` | number (integer) | да | да | Итоговый балл Accepted | `82` |
| `minPassingPoints` | number (integer) | нет | да | Текущий минимум для зачёта, fallback 50 | `50` |
| `aiGradingEnabled` | boolean | нет | да | Признак staff; у студента false | `false` |
| `followups` | array (FollowupDTO) | нет | да | События напоминания/переноса, у студента [] | `[]` |
| `boundDeadline` | string | да | да | Ограничение отработки, у T.D36 null | `null` |
| `submissions` | array (SubmissionDTO) | нет | да | История попыток, новые первыми | `[]` |
| `covers` | array (CoveredAbsenceDTO) | нет | да | Объединённые пропуски, у T.D36 [] | `[]` |
| `remote` | object | да | да | Метаданные курса; всегда объект в успешном T.D36, null у отработки | `{"courseID_Enc":"enc-course-1","weekNo":4,"mode":0,"opensAt":"2026-12-07 00:00","opened":true,"teacherStaffID_Enc":"enc-staff-1"}` |

### `RemoteWorkInfoDTO`

Источник: `UTS.MS-Tasks/API/DTOs/RemoteDTOs.cs:7–15` (`RemoteWorkInfoDTO`).

```csharp
public class RemoteWorkInfoDTO
{
    public string? CourseID_Enc { get; set; }
    public int WeekNo { get; set; }
    public int Mode { get; set; }                          // 0 Weekly | 1 Window
    public string? OpensAt { get; set; }
    public bool Opened { get; set; }
    public string? TeacherStaffID_Enc { get; set; }        // the course's teacher (marks the work)
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `courseID_Enc` | string | да | да | ID дистанционного курса | `"enc-course-1"` |
| `weekNo` | number (integer) | нет | да | Номер учебной недели | `4` |
| `mode` | number (integer) | нет | да | RemoteMode (Weekly/Window) | `0` |
| `opensAt` | string | да | да | Время открытия с точностью до минут | `"2026-12-07 00:00"` |
| `opened` | boolean | нет | да | Сервер разрешает открытие по времени | `true` |
| `teacherStaffID_Enc` | string | да | да | ID преподавателя курса, проверяющего работу | `"enc-staff-1"` |

### `TaskFileDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:265–271` (`TaskFileDTO`).

```csharp
public class TaskFileDTO
{
    public string? FileID_Enc { get; set; }
    public string OriginalName { get; set; } = string.Empty;
    public string MimeType { get; set; } = string.Empty;
    public long SizeBytes { get; set; }
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `fileID_Enc` | string | да | да | ID материала для bank/files/download | `"enc-material-1"` |
| `originalName` | string | нет | да | Имя с расширением | `"worksheet.pdf"` |
| `mimeType` | string | нет | да | Сохранённый MIME | `"application/pdf"` |
| `sizeBytes` | number (integer) | нет | да | Размер файла в байтах, int64 | `4096` |

### `SubmissionDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:342–353` (`SubmissionDTO`).

```csharp
public class SubmissionDTO
{
    public string? SubmissionID_Enc { get; set; }
    public int AttemptNo { get; set; }
    public string SubmittedAt { get; set; } = string.Empty;
    public string? AnswerText { get; set; }
    public int? AnswerFormat { get; set; }
    public bool IsLate { get; set; }
    public List<SubmissionFileDTO> Files { get; set; } = new();
    public ReviewDTO? Review { get; set; }
    public SubmissionAiDTO? Ai { get; set; }               // T.D29 — staff surfaces only
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `submissionID_Enc` | string | да | да | ID попытки | `"enc-submission-1"` |
| `attemptNo` | number (integer) | нет | да | Номер попытки, начиная с 1 | `1` |
| `submittedAt` | string | нет | да | Дата и минуты сдачи, локальная строка | `"2026-12-12 14:30"` |
| `answerText` | string | да | да | Текст ответа с trim либо null | `"Ответ"` |
| `answerFormat` | number (integer) | да | да | TextFormat либо null | `0` |
| `isLate` | boolean | нет | да | Была поздней в момент записи | `false` |
| `files` | array (SubmissionFileDTO) | нет | да | Файлы этой попытки | `[]` |
| `review` | object | да | да | Проверка этой попытки, до проверки null | `null` |
| `ai` | object | да | да | Объект AI для staff, у студента null | `null` |

### `SubmissionFileDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:334–340` (`SubmissionFileDTO`).

```csharp
public class SubmissionFileDTO
{
    public string? FileID_Enc { get; set; }
    public string OriginalName { get; set; } = string.Empty;
    public string MimeType { get; set; } = string.Empty;
    public long SizeBytes { get; set; }
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `fileID_Enc` | string | да | да | ID файла ответа для submissions/download | `"enc-answer-file-1"` |
| `originalName` | string | нет | да | Имя с расширением | `"worksheet.pdf"` |
| `mimeType` | string | нет | да | Сохранённый MIME | `"application/pdf"` |
| `sizeBytes` | number (integer) | нет | да | Размер файла в байтах, int64 | `4096` |

### `ReviewDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:372–385` (`ReviewDTO`).

```csharp
public class ReviewDTO
{
    public string? ReviewID_Enc { get; set; }
    public string? ReviewerStaffID_Enc { get; set; }
    public string ReviewedAt { get; set; } = string.Empty;
    public int Decision { get; set; }                      // ReviewDecision int
    public int? Points { get; set; }                       // the final mark
    public string? Comment { get; set; }
    // T.D29, staff surfaces only: the AI's suggestion when the teacher decided, the teacher's own mark, and
    // whether they took the AI's.
    public int? AiPoints { get; set; }
    public int? TeacherPoints { get; set; }
    public bool AiAccepted { get; set; }
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `reviewID_Enc` | string | да | да | ID проверки | `"enc-review-1"` |
| `reviewerStaffID_Enc` | string | да | да | ID сотрудника-проверяющего | `"enc-staff-1"` |
| `reviewedAt` | string | нет | да | Локальная дата и минуты проверки | `"2026-12-12 15:31"` |
| `decision` | number (integer) | нет | да | ReviewDecision | `0` |
| `points` | number (integer) | да | да | Итоговый балл решения или null при возврате без оценки | `0` |
| `comment` | string | да | да | Комментарий проверки либо пояснение AI | `"Уточните решение"` |
| `aiPoints` | number (integer) | да | да | Балл AI, студенту null | `null` |
| `teacherPoints` | number (integer) | да | да | Рабочая оценка staff, студенту null | `null` |
| `aiAccepted` | boolean | нет | да | Студенту всегда false | `false` |

### `SubmissionAiDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:356–365` (`SubmissionAiDTO`).

```csharp
public class SubmissionAiDTO
{
    public int Status { get; set; }                        // AiCheckStatus: 0 Pending, 1 Done, 2 Failed, 3 Skipped
    public int? Points { get; set; }                       // Done
    public string? Comment { get; set; }                   // Done: the summary and the reasons, one per line
    public string? Error { get; set; }                     // Failed / Skipped: why
    public bool Retrying { get; set; }                     // Pending after a failed try
    public string? CheckedAt { get; set; }
    public string? Model { get; set; }
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `status` | number (integer) | нет | да | AiCheckStatus, выдаётся staff | `1` |
| `points` | number (integer) | да | да | Предложение AI, если вычислено | `80` |
| `comment` | string | да | да | Комментарий проверки либо пояснение AI | `"Уточните решение"` |
| `error` | string | да | да | Причина сбоя AI | `null` |
| `retrying` | boolean | нет | да | AI ожидает повтор фоновой работы | `false` |
| `checkedAt` | string | да | да | Дата/минуты завершения AI-проверки | `"2026-12-12 14:31"` |
| `model` | string | да | да | Имя модели AI | `"synthetic-model"` |

### `FollowupDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:495–501` (`FollowupDTO`).

```csharp
public class FollowupDTO
{
    public int Kind { get; set; }                          // FollowupKind: 0 reminded, 1 extended
    public string At { get; set; } = string.Empty;
    public string? OldDeadline { get; set; }
    public string? NewDeadline { get; set; }
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `kind` | number (integer) | нет | да | FollowupKind | `0` |
| `at` | string | нет | да | Время события, локальная строка | `"2026-12-12 12:00"` |
| `oldDeadline` | string | да | да | Прежний срок | `"2026-12-12"` |
| `newDeadline` | string | да | да | Новый срок | `"2026-12-13"` |

### `CoveredAbsenceDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:439–447` (`CoveredAbsenceDTO`).

```csharp
public class CoveredAbsenceDTO
{
    public string? RequirementID_Enc { get; set; }
    public string? AssignmentID_Enc { get; set; }
    public string Date { get; set; } = string.Empty;       // the missed class
    public int WeekNo { get; set; }
    public int ActivityType { get; set; }
    public string? TopicTitle { get; set; }
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `requirementID_Enc` | string | да | да | ID покрываемого требования отработки | `"enc-requirement-1"` |
| `assignmentID_Enc` | string | да | да | Непрозрачный ID назначения, null в списке до открытия | `"enc-assignment-1"` |
| `date` | string | нет | да | Календарная дата пропуска | `"2026-12-07"` |
| `weekNo` | number (integer) | нет | да | Номер учебной недели | `4` |
| `activityType` | number (integer) | нет | да | ActivityType пропущенного занятия | `1` |
| `topicTitle` | string | да | да | Тема пропущенного занятия | `"Введение"` |

### `UploadRulesDTO`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:846–853` (`UploadRulesDTO`).

```csharp
public class UploadRulesDTO
{
    public List<string> AllowedTypes { get; set; } = new();     // extensions, lower case, no dot
    public int MaxFileSizeMB { get; set; }                       // per file
    public int MaxFilesPerSubmission { get; set; }               // a student's hand-in
    public int MaxTaskFilesPerUpload { get; set; }               // a teacher's pick on a task
    public int MaxFilesPerTask { get; set; }                     // files a task may hold
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `allowedTypes` | array (string) | нет | да | Разрешённые расширения без точки | `["pdf","png"]` |
| `maxFileSizeMB` | number (integer) | нет | да | Настраиваемый максимум файла в MiB | `500` |
| `maxFilesPerSubmission` | number (integer) | нет | да | Предел количества файлов попытки | `20` |
| `maxTaskFilesPerUpload` | number (integer) | нет | да | Предел преподавателя за одну загрузку | `10` |
| `maxFilesPerTask` | number (integer) | нет | да | Предел материалов на задание | `10` |

### `SubjectListItemDTO`

Источник: `UTS.MS-Admin/API/DTOs/SubjectDTO.cs:14–20` (`SubjectListItemDTO`).

```csharp
public class SubjectListItemDTO
{
    public int SubjectID { get; set; }
    public string? SubjectID_Enc { get; set; } = null;
    public string? Name { get; set; } = null;
    public string? Code { get; set; } = null;
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `subjectID` | number (integer) | нет | да | Числовой ID строки справочника | `11` |
| `subjectID_Enc` | string | да | да | ID дисциплины для пакетного справочника | `"enc-subject-11"` |
| `name` | string | да | да | Единственное отображаемое имя | `"Математика"` |
| `code` | string | да | да | Код дисциплины | `null` |

### `CloseAssignmentRequest`

Источник: `UTS.MS-Tasks/API/DTOs/TasksDTOs.cs:686–690` (`CloseAssignmentRequest`).

```csharp
public class CloseAssignmentRequest
{
    public string? AssignmentID_Enc { get; set; }
    public string? Note { get; set; }                      // optional, on request-new
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `assignmentID_Enc` | string | да | да для accept | ID назначения, подлежит дешифровке | `"enc-assignment-1"` |
| `note` | string | да | нет | Поле для request-new. Accept его игнорирует | `null` |

### `ApiResponse<T>`

Источник: `UTS.Common/Contracts/ApiResponse.cs:6–21` (`ApiResponse<T>`).

```csharp
public class ApiResponse<T>
{
    public bool Success { get; set; }
    public ResponseStatus Status { get; set; } = ResponseStatus.Success;
    public string Message { get; set; } = string.Empty;
    public T? Data { get; set; }
    public IReadOnlyList<string>? Errors { get; set; }
    // Optional machine-readable companion to Errors (e.g. timetable conflicts as codes + ids, so
    // the UI can phrase them in the user's language). Omitted from JSON when null.
    [System.Text.Json.Serialization.JsonIgnore(Condition = System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull)]
    public object? Details { get; set; }

    // Correlation id only — mirrors Request.RequestId for tracing across services.
    public string? RequestId { get; set; }
    public DateTime ResponseTime { get; set; } = DateTime.UtcNow;
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `success` | boolean | нет | да | Признак успешности action | `true` |
| `status` | number (integer) | нет | да | ResponseStatus, числовой код | `200` |
| `message` | string | нет | да | Отображаемый текст результата | `"Task retrieved."` |
| `data` | зависит от T | зависит от T | да | Полезная нагрузка; форма зависит от T | `true` |
| `errors` | array (string) | да | да | Список строк ошибки или null | `null` |
| `details` | object | да | при наличии | Опциональные машинные метаданные | `{"code":"signin"}` |
| `requestId` | string | да | да | Корреляция; в успешном списке Admin заполняется | `"118f9df85f684b20981f000000000001"` |
| `responseTime` | string | нет | да | UTC timestamp ответа | `"2026-12-13T09:00:00Z"` |

### `PaginatedResponse<T>`

Источник: `UTS.Common/Contracts/PaginatedResponse.cs:6–20` (`PaginatedResponse<T>`).

```csharp
public class PaginatedResponse<T>
{
    public List<T> Items { get; set; } = new();
    public int TotalCount { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Page number must be greater than 0")]
    public int PageNumber { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Page size must be greater than 0")]
    public int PageSize { get; set; }

    public int TotalPages => (int)Math.Ceiling(TotalCount / (double)PageSize);
    public bool HasPreviousPage => PageNumber > 1;
    public bool HasNextPage => PageNumber < TotalPages;
}
```

| JSON | Тип JSON | Nullable | В JSON | Назначение | Пример |
|---|---|---|---|---|---|
| `items` | array (T) | нет | да | Элементы страницы | `[]` |
| `totalCount` | number (integer) | нет | да | Количество строк после фильтрации | `2` |
| `pageNumber` | number (integer) | нет | да | Текущая страница | `1` |
| `pageSize` | number (integer) | нет | да | Запрошенный размер страницы | `100` |
| `totalPages` | number (integer) | нет | да | Округлённое вверх totalCount / pageSize | `1` |
| `hasPreviousPage` | boolean | нет | да | pageNumber > 1 | `false` |
| `hasNextPage` | boolean | нет | да | pageNumber < totalPages | `false` |



### Enum и wire-значения

Во всех строках wire — JSON number. Для multipart `answerFormat` это десятичная строка в отдельной части. API-запрос студента не принимает статус или решение как команду. Действия определяются серверным состоянием и правилами §3–4. Значения для staff или заполнители можно декодировать и показывать как метаданные, не активируя студенческие команды.

| C# | Число | JSON | Семантика | Действие студента |
|---|---:|---:|---|---|
| AssignmentStatus.Assigned | 0 | 0 | Назначено | После открытия чтение и submit |
| AssignmentStatus.Submitted | 1 | 1 | Ожидает проверки | Чтение истории |
| AssignmentStatus.ReturnedForRevision | 2 | 2 | Вернули на доработку, включая непроходной балл | Чтение и submit при доступных попытках |
| AssignmentStatus.PassedAwaitingStudent | 3 | 3 | Проходной балл, ожидает решения | Чтение и accept |
| AssignmentStatus.Accepted | 4 | 4 | Принято студентом | Чтение, финальный балл |
| AssignmentStatus.Superseded | 5 | 5 | Замещено другим назначением в общем модуле | Для T.D36 скрыто |
| AssignmentStatus.Cancelled | 6 | 6 | Отменено | Для T.D36 скрыто |
| ReviewDecision.Graded | 0 | 0 | Выставлен балл 0–100, включая непроходной | Следовать статусу назначения |
| ReviewDecision.ReturnedForRevision | 1 | 1 | Явный возврат без балла | Следовать статусу назначения |
| AnswerKind.File | 0 | 0 | Нужен минимум один файл | Поле файлов |
| AnswerKind.Text | 1 | 1 | Нужен текст | Поле текста |
| AnswerKind.TextOrFile | 2 | 2 | Нужен хотя бы один вид, оба допустимы | Текст и файлы |
| TextFormat.Plain | 0 | 0 | Обычный текст | Отобразить или выбрать для текста |
| TextFormat.Math | 1 | 1 | Математический LaTeX | Отобразить или выбрать для текста |
| TextFormat.Chemistry | 2 | 2 | LaTeX с mhchem | Отобразить или выбрать для текста |
| TextFormat.Physics | 3 | 3 | Физический LaTeX | Отобразить или выбрать для текста |
| TextFormat.Code | 4 | 4 | Код как буквальный текст | Отобразить или выбрать для текста |
| RemoteMode.Weekly | 0 | 0 | По неделям | Группировка и чтение |
| RemoteMode.Window | 1 | 1 | Общее окно | Показ окна и чтение |
| ActivityType.Lecture | 0 | 0 | Лекция; для курса заполнитель | — |
| ActivityType.Practice | 1 | 1 | Практика общего DTO | — |
| ActivityType.Lab | 2 | 2 | Лабораторная общего DTO | — |
| ActivityType.SROP | 3 | 3 | СРОП общего DTO | — |
| RequirementStatus.Required | 0 | 0 | Требуется отработка | — |
| RequirementStatus.Assigned | 1 | 1 | Назначено; заполнитель T.D36 до Accepted | — |
| RequirementStatus.Completed | 2 | 2 | Закрыто; заполнитель T.D36 после Accepted | — |
| RequirementStatus.Waived | 3 | 3 | Отработка снята | — |
| AiCheckStatus.Pending | 0 | 0 | AI-проверка в очереди | Только staff |
| AiCheckStatus.Done | 1 | 1 | AI-предложение рассчитано | Только staff |
| AiCheckStatus.Failed | 2 | 2 | AI-проверка завершилась ошибкой | Только staff |
| AiCheckStatus.Skipped | 3 | 3 | AI-проверка пропущена | Только staff |
| FollowupKind.Reminded | 0 | 0 | Отправлено напоминание | Только staff |
| FollowupKind.Extended | 1 | 1 | Перенесён срок | Только staff |
| ResponseStatus.Success | 200 | 200 | Успешный конверт | Читать payload |
| ResponseStatus.BadRequest | 400 | 400 | Запрос/действие отклонены | Показ ошибки или исправление |
| ResponseStatus.Unauthorized | 401 | 401 | Авторизация требуется | Восстановить вход и сверить GET |
| ResponseStatus.Forbidden | 403 | 403 | Нет доступа | Показать отказ по его типу |
| ResponseStatus.NotFound | 404 | 404 | Ресурс отсутствует/скрыт | Обновить список/детали |
| ResponseStatus.Conflict | 409 | 409 | Конфликт в общем контракте | В этих actions явно не формируется |
| ResponseStatus.InvalidInput | 422 | 422 | Ошибка входных данных в общем контракте | В этих actions явно не формируется |
| ResponseStatus.TooManyRequests | 429 | 429 | Лимит частоты в общем контракте | В этих actions явно не формируется |
| ResponseStatus.InternalServerError | 500 | 500 | Внутренняя ошибка | Сверить результат мутации |
| ResponseStatus.ServiceUnavailable | 503 | 503 | Временно недоступно | Учитывать Retry-After и сверять GET |

Отдельного `SubmissionStatus` нет. Попытку характеризуют наличие `review`, её `decision`, `points`, `isLate` и статус **назначения**. Старые попытки могут быть проверены, пока последняя ожидает проверки. Настроенный порог влияет на переход в PassedAwaitingStudent при проверке и не вычисляется на клиенте для активации кнопки. `RemoteEnrollmentStatus` — внутренний enum (`Active=0`, `Removed=1`), в student DTO отсутствует и фильтрует выдачу. `TaskOrigin` и `MakeupTaskStatus` относятся к банку, в этих DTO не передаются.

Источники: `UTS.MS-Tasks/API/Data/Entities/TaskEnums.cs:10–48,69–94,121–128,143–147`, `UTS.MS-Tasks/API/Data/Entities/RemoteCourse.cs:12–22`, `UTS.Common/Contracts/ApiResponse.cs:23–38`, `UTS.MS-Tasks/API/Data/Entities/TaskSubmission.cs:10–40`, `UTS.MS-Tasks/Services/ISubmissionService.cs:291–327,422–435,586–663`.



## 10. Синтетические fixtures для Flutter

Каждый JSON-блок ниже — полное синтетическое тело одного ответа, пригодное для отдельного unit-теста. Значения `enc-…` условные и для живого API невалидны. F19 и F21 проверяют пустое HTTP-тело. F08 — самостоятельный снимок после дедлайна, остальные fixtures не обязаны описывать одну историю. Для двух бинарных успешных ответов используйте HTTP-примеры §6.

### F01 · Пустой список курсов

`GET /api/tasks/remote/my` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "The courses loaded.",
  "data": [],
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F02 · Курс без заданий

`GET /api/tasks/remote/my` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "The courses loaded.",
  "data": [
    {
      "courseID_Enc": "enc-course-1",
      "subjectID_Enc": "enc-subject-11",
      "staffID_Enc": "enc-staff-1",
      "teacherName": "Преподаватель A",
      "semesterNo": 1,
      "mode": 0,
      "windowStart": null,
      "windowEnd": null,
      "accepted": 0,
      "total": 0,
      "works": []
    }
  ],
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F03 · Два курса и несколько работ в одной неделе

`GET /api/tasks/remote/my` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "The courses loaded.",
  "data": [
    {
      "courseID_Enc": "enc-course-1",
      "subjectID_Enc": "enc-subject-11",
      "staffID_Enc": "enc-staff-1",
      "teacherName": "Преподаватель A",
      "semesterNo": 1,
      "mode": 0,
      "windowStart": null,
      "windowEnd": null,
      "accepted": 1,
      "total": 2,
      "works": [
        {
          "assignmentID_Enc": "enc-assignment-1",
          "weekNo": 4,
          "taskTitle": "Упражнение A",
          "status": 0,
          "opensAt": "2026-12-07",
          "opened": true,
          "due": "2026-12-13",
          "overdue": false,
          "points": null
        },
        {
          "assignmentID_Enc": "enc-assignment-2",
          "weekNo": 4,
          "taskTitle": "Упражнение B",
          "status": 4,
          "opensAt": "2026-12-07",
          "opened": true,
          "due": "2026-12-13",
          "overdue": false,
          "points": 82
        }
      ]
    },
    {
      "courseID_Enc": "enc-course-2",
      "subjectID_Enc": "enc-subject-12",
      "staffID_Enc": "enc-staff-2",
      "teacherName": "Преподаватель B",
      "semesterNo": 1,
      "mode": 1,
      "windowStart": "2026-12-07",
      "windowEnd": "2026-12-13",
      "accepted": 0,
      "total": 0,
      "works": []
    }
  ],
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F04 · Ещё не открыто, доступно и просрочено

`GET /api/tasks/remote/my` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "The courses loaded.",
  "data": [
    {
      "courseID_Enc": "enc-course-1",
      "subjectID_Enc": "enc-subject-11",
      "staffID_Enc": "enc-staff-1",
      "teacherName": "Преподаватель A",
      "semesterNo": 1,
      "mode": 0,
      "windowStart": null,
      "windowEnd": null,
      "accepted": 0,
      "total": 3,
      "works": [
        {
          "assignmentID_Enc": "enc-assignment-old",
          "weekNo": 3,
          "taskTitle": "Упражнение A",
          "status": 0,
          "opensAt": "2026-11-30",
          "opened": true,
          "due": "2026-12-06",
          "overdue": true,
          "points": null
        },
        {
          "assignmentID_Enc": "enc-assignment-1",
          "weekNo": 4,
          "taskTitle": "Упражнение A",
          "status": 0,
          "opensAt": "2026-12-07",
          "opened": true,
          "due": "2026-12-13",
          "overdue": false,
          "points": null
        },
        {
          "assignmentID_Enc": null,
          "weekNo": 5,
          "taskTitle": "Упражнение A",
          "status": 0,
          "opensAt": "2026-12-14",
          "opened": false,
          "due": "2026-12-20",
          "overdue": false,
          "points": null
        }
      ]
    }
  ],
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F05 · Открытое задание с обязательным текстом

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-1",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 1,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 0,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F06 · Обязательный файл

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-file",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 0,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 0,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F07 · Текст или файл, допустим ответ обоих видов

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-mixed",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Вычислите $\\frac{1}{2}$.\nПриложите решение.",
    "taskBodyFormat": 1,
    "expectedAnswerKind": 2,
    "expectedTextFormat": 1,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 0,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F08 · Поздний комбинированный ответ на проверке

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-mixed",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 2,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 1,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [
      {
        "submissionID_Enc": "enc-submission-1",
        "attemptNo": 1,
        "submittedAt": "2026-12-14 00:10",
        "answerText": "Подробности в приложении.",
        "answerFormat": 0,
        "isLate": true,
        "files": [
          {
            "fileID_Enc": "enc-answer-file-1",
            "originalName": "answer.pdf",
            "mimeType": "application/pdf",
            "sizeBytes": 4096
          }
        ],
        "review": null,
        "ai": null
      }
    ],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-14T05:00:00Z"
}
```

### F09 · Возврат без балла

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-1",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 1,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 2,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [
      {
        "submissionID_Enc": "enc-submission-1",
        "attemptNo": 1,
        "submittedAt": "2026-12-12 10:42",
        "answerText": "Ответ",
        "answerFormat": 0,
        "isLate": false,
        "files": [],
        "review": {
          "reviewID_Enc": "enc-review-1",
          "reviewerStaffID_Enc": "enc-staff-1",
          "reviewedAt": "2026-12-12 11:32",
          "decision": 1,
          "points": null,
          "comment": "Уточните второй шаг",
          "aiPoints": null,
          "teacherPoints": null,
          "aiAccepted": false
        },
        "ai": null
      }
    ],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F10 · Ожидает принятия

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-1",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 1,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 3,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [
      {
        "submissionID_Enc": "enc-submission-1",
        "attemptNo": 1,
        "submittedAt": "2026-12-12 10:42",
        "answerText": "Ответ",
        "answerFormat": 0,
        "isLate": false,
        "files": [],
        "review": {
          "reviewID_Enc": "enc-review-1",
          "reviewerStaffID_Enc": "enc-staff-1",
          "reviewedAt": "2026-12-12 11:32",
          "decision": 0,
          "points": 82,
          "comment": "Проверено",
          "aiPoints": null,
          "teacherPoints": null,
          "aiAccepted": false
        },
        "ai": null
      }
    ],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F11 · Принятая работа

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-1",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 2,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 1,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 4,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": 82,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [
      {
        "submissionID_Enc": "enc-submission-1",
        "attemptNo": 1,
        "submittedAt": "2026-12-12 10:42",
        "answerText": "Ответ",
        "answerFormat": 0,
        "isLate": false,
        "files": [],
        "review": {
          "reviewID_Enc": "enc-review-1",
          "reviewerStaffID_Enc": "enc-staff-1",
          "reviewedAt": "2026-12-12 11:32",
          "decision": 0,
          "points": 82,
          "comment": "Проверено",
          "aiPoints": null,
          "teacherPoints": null,
          "aiAccepted": false
        },
        "ai": null
      }
    ],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F12 · Оценка 0 и статус доработки

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-1",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 1,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 2,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [
      {
        "submissionID_Enc": "enc-submission-1",
        "attemptNo": 1,
        "submittedAt": "2026-12-12 10:42",
        "answerText": "Ответ",
        "answerFormat": 0,
        "isLate": false,
        "files": [],
        "review": {
          "reviewID_Enc": "enc-review-1",
          "reviewerStaffID_Enc": "enc-staff-1",
          "reviewedAt": "2026-12-12 11:32",
          "decision": 0,
          "points": 0,
          "comment": "Нужно повторить",
          "aiPoints": null,
          "teacherPoints": null,
          "aiAccepted": false
        },
        "ai": null
      }
    ],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F13 · Две попытки в обратном порядке

`GET /api/tasks/my/detail` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task retrieved.",
  "data": {
    "requirementID_Enc": null,
    "assignmentID_Enc": "enc-assignment-1",
    "studentID_Enc": "enc-student-1",
    "groupID_Enc": null,
    "subjectID_Enc": "enc-subject-11",
    "activityType": 0,
    "date": "2026-12-07",
    "weekNo": 4,
    "topicTitle": null,
    "requirementStatus": 1,
    "requirementDeadline": null,
    "taskID_Enc": "enc-task-1",
    "taskTitle": "Упражнение A",
    "taskDescription": null,
    "taskBody": "Прочитайте условие.\nОтветьте на вопрос.",
    "taskBodyFormat": 0,
    "expectedAnswerKind": 1,
    "expectedTextFormat": null,
    "taskFiles": [
      {
        "fileID_Enc": "enc-material-1",
        "originalName": "worksheet.pdf",
        "mimeType": "application/pdf",
        "sizeBytes": 4096
      }
    ],
    "assignmentStatus": 1,
    "deadlineDate": "2026-12-13",
    "overdue": false,
    "assignedAt": "2026-12-06 10:00",
    "assignedByID_Enc": "enc-auth-1",
    "assignedByStaffID_Enc": "enc-staff-1",
    "finalPoints": null,
    "minPassingPoints": 50,
    "aiGradingEnabled": false,
    "followups": [],
    "boundDeadline": null,
    "submissions": [
      {
        "submissionID_Enc": "enc-submission-2",
        "attemptNo": 2,
        "submittedAt": "2026-12-13 12:00",
        "answerText": "Исправленный ответ",
        "answerFormat": 0,
        "isLate": false,
        "files": [],
        "review": null,
        "ai": null
      },
      {
        "submissionID_Enc": "enc-submission-1",
        "attemptNo": 1,
        "submittedAt": "2026-12-12 10:42",
        "answerText": "Ответ",
        "answerFormat": 0,
        "isLate": false,
        "files": [],
        "review": {
          "reviewID_Enc": "enc-review-1",
          "reviewerStaffID_Enc": "enc-staff-1",
          "reviewedAt": "2026-12-12 11:32",
          "decision": 1,
          "points": null,
          "comment": "Уточните второй шаг",
          "aiPoints": null,
          "teacherPoints": null,
          "aiAccepted": false
        },
        "ai": null
      }
    ],
    "covers": [],
    "remote": {
      "courseID_Enc": "enc-course-1",
      "weekNo": 4,
      "mode": 0,
      "opensAt": "2026-12-07 00:00",
      "opened": true,
      "teacherStaffID_Enc": "enc-staff-1"
    }
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F14 · Правила загрузки со значениями по умолчанию

`GET /api/tasks/settings/upload-rules` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Upload rules.",
  "data": {
    "allowedTypes": [
      "docx",
      "pdf",
      "xlsx",
      "png",
      "jpg",
      "jpeg",
      "mp4"
    ],
    "maxFileSizeMB": 500,
    "maxFilesPerSubmission": 20,
    "maxTaskFilesPerUpload": 10,
    "maxFilesPerTask": 10
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F15 · Успешный submit

`POST /api/tasks/submissions/submit` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Attempt 1 submitted.",
  "data": {
    "submissionID_Enc": "enc-submission-1",
    "attemptNo": 1,
    "submittedAt": "2026-12-12 10:42",
    "answerText": "Ответ",
    "answerFormat": 0,
    "isLate": false,
    "files": [],
    "review": null,
    "ai": null
  },
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F16 · Успешный accept

`POST /api/tasks/my/accept` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Task accepted — the absence is marked as made up.",
  "data": true,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F17 · Gateway закрыл путь для Mobile

`GET /api/tasks/remote/my` · HTTP 403

```json
{
  "success": false,
  "status": 403,
  "message": "This address is not open to the mobile app.",
  "data": null,
  "errors": [
    "not_for_app"
  ],
  "details": {
    "code": "not_for_app"
  }
}
```

### F18 · Пакет названий двух дисциплин

`GET /api/subject/all` · HTTP 200

```json
{
  "success": true,
  "status": 200,
  "message": "Subjects retrieved successfully.",
  "data": {
    "items": [
      {
        "subjectID": 11,
        "subjectID_Enc": "enc-subject-11",
        "name": "Математика",
        "code": "MATH"
      },
      {
        "subjectID": 12,
        "subjectID_Enc": "enc-subject-12",
        "name": "Физика",
        "code": null
      }
    ],
    "totalCount": 2,
    "pageNumber": 1,
    "pageSize": 100,
    "totalPages": 1,
    "hasPreviousPage": false,
    "hasNextPage": false
  },
  "errors": null,
  "requestId": "118f9df85f684b20981f000000000001",
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### F19 · Обычный Bearer challenge без тела

`GET /api/tasks/remote/my` · HTTP 401

```http
HTTP/1.1 401 Unauthorized
WWW-Authenticate: Bearer
Content-Length: 0
```

### F20 · Gateway maintenance

`POST /api/tasks/submissions/submit` · HTTP 503 · `Retry-After: 300`

```json
{
  "success": false,
  "status": 503,
  "message": "На платформе идут технические работы. Пожалуйста, попробуйте позже.",
  "data": null,
  "errors": [
    "maintenance"
  ],
  "details": {
    "code": "maintenance",
    "endsAt": "2026-12-13T12:05:00Z"
  },
  "maintenance": {
    "isActive": true,
    "endsAt": "2026-12-13T12:05:00Z"
  }
}
```

### F21 · Недоступна проверка сессии, пустое тело

`POST /api/tasks/submissions/submit` · HTTP 503

```http
HTTP/1.1 503 Service Unavailable
Content-Length: 0
```

### E01 · Admin запретил запрос без числового user_id

`GET /api/subject/all` · HTTP 401

```json
{
  "success": false,
  "status": 401,
  "message": "Current user not found.",
  "data": null,
  "errors": [
    "User ID claim is missing or invalid."
  ],
  "details": {
    "code": "signin"
  },
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E04 · Профиль студента не разрешён

`GET /api/tasks/remote/my` · HTTP 400

```json
{
  "success": false,
  "status": 400,
  "message": "Your student profile could not be resolved.",
  "data": null,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E05 · Работа скрыта, например до открытия

`GET /api/tasks/my/detail` · HTTP 404

```json
{
  "success": false,
  "status": 404,
  "message": "Task not found.",
  "data": null,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E06 · Автоматический ответ binder (иллюстрация)

`GET /api/subject/all` · HTTP 400

```json
{
  "type": "https://tools.ietf.org/html/rfc9110#section-15.5.1",
  "title": "One or more validation errors occurred.",
  "status": 400,
  "errors": {
    "pageSize": [
      "The value 'abc' is not valid."
    ]
  },
  "traceId": "00-00000000000000000000000000000001-0000000000000001-00"
}
```

### E07 · Ошибка чтения настроек

`GET /api/tasks/settings/upload-rules` · HTTP 500

```json
{
  "success": false,
  "status": 500,
  "message": "An error occurred while loading the upload rules.",
  "data": null,
  "errors": [
    "Synthetic settings error."
  ],
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E08 · Отказ файловой проверки

`GET /api/tasks/bank/files/download` · HTTP 403

```json
{
  "success": false,
  "status": 403,
  "message": "You do not have access to this file.",
  "data": false,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E09 · Запись есть, файла на диске нет

`GET /api/tasks/submissions/download` · HTTP 404

```json
{
  "success": false,
  "status": 404,
  "message": "The stored file is missing.",
  "data": false,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E10 · Нет требуемого файла

`POST /api/tasks/submissions/submit` · HTTP 400

```json
{
  "success": false,
  "status": 400,
  "message": "This task requires a file.",
  "data": null,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E11 · Исчерпан настроенный лимит

`POST /api/tasks/submissions/submit` · HTTP 400

```json
{
  "success": false,
  "status": 400,
  "message": "You have used all 2 attempt(s).",
  "data": null,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```

### E12 · Работа уже принята либо в ином неподходящем статусе

`POST /api/tasks/my/accept` · HTTP 400

```json
{
  "success": false,
  "status": 400,
  "message": "This task is not awaiting your decision.",
  "data": false,
  "errors": null,
  "requestId": null,
  "responseTime": "2026-12-13T12:00:00Z"
}
```


## 11. Уведомления дистанционных курсов

Следующие события — внутренний контракт Tasks → Notifications. Объект `params` содержит параметры шаблона; список получателей сервер преобразует в аккаунты. Пути относительные к веб-интерфейсу. Сегменты с ID кодируются однократно через `Uri.EscapeDataString`. В таблице `student` и `subject` — строковые имена, `week` — число, `points` — число или null, `note` — строка или null.

| Событие / тип | Получатель | Payload и метаданные | `link` и идентификаторы |
|---|---|---|---|
| Зачисление `tasks.remote.enrolled` | Новые/вновь активированные студенты | `params:{subject}`, `sourceRef:"remote-course:<numericCourseId>"`, fallback «Дистанционный курс: …» | `/home/tasks/remote/my`. В link и params нет ID курса/работы. Внутренний sourceRef содержит ID курса |
| Новое задание | — | `RemoteCourseService.AddItemAsync` создаёт назначения активным студентам. Отдельное событие или рассылка при открытии в этой ветке не реализованы | — |
| Сдача `tasks.remote.submitted` | Преподаватель курса | `params:{student,subject}`, `collapseKey:"tasks:remote-review"`; снимает старое уведомление студента о проверке | `/home/tasks/remote/<encodedCourseId>?work=<encodedAssignmentId>`, fallback `/home/tasks/remote` если не удалось шифровать один из ID |
| Проверка с проходным баллом `tasks.remote.graded` | Студент | `params:{subject,week,points,note:null}`, `high:true`, `sourceRef:"remote-review:<numericAssignmentId>"` | `/home/tasks/my/<encodedAssignmentId>`, fallback `/home/tasks/my`. ID курса в link отсутствует |
| Возврат `tasks.remote.returned` | Студент | `params:{subject,week,points,note}`; `points=null` при явном возврате, числовой при непроходной оценке. `note` свёрнут до одной строки и сокращается после 140 символов. `high:true`, тот же sourceRef | Как для graded, только ID работы при успешном шифровании |
| Принятие | Снятие предыдущего уведомления у студента | `Closed` вызывает withdraw для `remote-review:<numericAssignmentId>` и общего `makeup-review:<numericAssignmentId>`. Нового события нет | — |

При переходе из уведомления о проверке разрешите URL-кодированный ID работы и запросите `my/detail` с актуальным токеном. Для fallback или зачисления подходит список курсов. Ссылку преподавателя этот студенческий модуль не обслуживает. Отправка уведомлений best effort, источник истины для статуса — GET. Таблица описывает payload Tasks, способ доставки и внешний формат push провайдера для приложения этим контрактом не подтверждены.

Источники: `UTS.MS-Tasks/Services/TasksNotices.cs:38–45,89–117,255–281,298–314,339–372` (`StudentLinkAsync`, `SubmittedAsync`, `ReviewedAsync`, `Closed`, `RemoteEnrolledAsync`), `UTS.MS-Tasks/Services/RemoteCourseService.cs:413–439,575–623` (`AddItemAsync`, `EnrollAsync`), `UTS.MS-Tasks/Services/ISubmissionService.cs:525–529,659–662,769–774`, `UTS.Common/Notifications/Notifier.cs:21–47,124,146–175`, `UTS.MS-Notifications/Services/NotificationTypes.cs:228–243`, `UTS.Frontend/src/pages/Tasks/Remote/MyRemoteCourses.jsx:34–38`.

## 12. Известные ограничения и backend backlog

| Область | Наблюдение по коду | Backlog |
|---|---|---|
| Надёжность submit | Запись попытки, диск и публикация статуса разделены. Возможна частичная видимая попытка, файлы-сироты, 500 после commit, гонка конкурирующих запросов (§5) | Определить идемпотентность, согласованное состояние попытки и восстановление после ошибок диска/БД; добавить корреляцию запроса |
| Accept | Последовательный дубликат даёт бизнес-ошибку, нет атомарной проверки статуса при конкурирующих изменениях; сообщение говорит об отработке для T.D36 (§4) | Уточнить гарантию конкурентного закрытия и специфичное для курса сообщение |
| Upload rules | Клиенту выдаются лимиты поштучно, aggregate cap и `MaxAttempts` не выданы. Данные GET и валидатора имеют разную нормализацию (§4, §6) | Опубликовать эффективные лимиты и использовать общую нормализацию |
| Files | Правила скачивания не совпадают с видимостью detail при снятии, отсутствуют валидаторы для безопасного продолжения (§6) | Определить ожидаемую политику доступа после снятия, рассмотреть версионирование файла или стабильный валидатор |
| Subject lookup | Нет верхней границы pageSize, сортировка через имя EF-поля, ошибки запроса могут стать пустой страницей (§2) | Валидировать параметры с явным максимумом и публичным списком сортировок; различать пустой справочник и сбой |
| Ошибки и закрытие путей | Нет единого тела для MVC, Gateway, Nginx и потоковых ошибок; семь необходимых путей не покрыты исходным seed (§8) | Согласовать коды ошибок для мобильного клиента и отдельно согласовать добавление путей при развёртывании |
| Временные поля | Список и detail передают разные форматы открытия; доменные timestamps без смещения (§3, §9) | Зафиксировать отдельные типы календарной даты и instant в будущей версии контракта |

## 13. Внешние зависимости и неподтверждённые сведения

- Runtime: Gateway/YARP и Nginx, Admin (профиль, справочник, мобильная сессия, allowlist), SecurityManager (непрозрачные ID), Tasks/MySQL и том загрузок. Timetable предоставляет учебный период при настройке курса. Notifications и AI-проверка — фоновые функции, их результат не является подтверждением submit. Источники: `UTS.Gateway/appsettings.json:181–191,366–376,590–602`, `UTS.MS-Tasks/Services/RemoteCourseService.cs:64–87,324–345`, `UTS.MS-Tasks/Services/ISubmissionService.cs:506–548`, `UTS.MS-Tasks/Services/IFileStorageService.cs:6–10,45–50`.
- Staging/production: реальные строки allowlist и целевой адрес, секреты/настройки токенов, runtime-настройки попыток, проходного балла и файлов, версия образов, фактические часы контейнера, прокси-лимиты и заголовки за пределами репозитория не проверялись. Проверки живых API, мутаций, Range на развёрнутом сервере, доставки push и нагрузки не выполнялись.
- Коды и payload, зависящие от framework/proxy (MVC binding, Kestrel, стандартный JWT challenge), приведены как поведение соответствующего слоя; точные тексты framework ошибок и дополнительные заголовки окружения не закреплены.
