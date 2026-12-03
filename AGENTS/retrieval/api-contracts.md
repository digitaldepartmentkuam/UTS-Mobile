# HTTP-контракты, которые вызывает приложение

База: `AppConfig.apiBaseUrl`. Ответ UTS — envelope `{ success, status, message, data, errors }`. Репозитории читают `data`.

## Auth — `lib/features/auth/data/api_auth_repository.dart`

| Метод | Путь | Модель |
|---|---|---|
| POST | `/api/auth/login` | затем полный профиль с `/me` |
| GET | `/api/auth/me` | `AuthUser` (`lib/features/auth/domain/auth_user.dart`) |
| GET | `/api/auth/profile` | профиль |
| POST | `/api/auth/logout` | сброс cookie |

`AuthUser`: `userType`, `username`, ФИО, `email`, `phoneNumber`, `photoUrl`, `courseName`, `groupName`, `subgroupName`, `year`, `enrollmentTypeName`, `permissions[]`. `isStudent` = `userType == STUDENT`.

## Абитуриент — `features/admissions/account/data/api_applicant_account_repository.dart`

| Метод | Путь | Тело (ключевые поля) |
|---|---|---|
| POST | `/api/auth/applicant/register` | `firstName`, `lastName`, `middleName?`, `phone`, `email?`, `password` |

Логин после регистрации — нормализованный телефон, тот же `/api/auth/login`.

## Публичный каталог — `features/admissions/programs/data/api_program_repository.dart`

Только если `DATA_SOURCE=api`. Иначе `MockProgramRepository`.

| Метод | Путь | Модель |
|---|---|---|
| GET | `/api/admissions/public/programs?academicYearId&page&pageSize` | `ProgramsPage` |
| GET | `/api/admissions/public/programs/{id_Enc}` | `EducationProgram` |

`EducationProgram` (`domain/education_program.dart`) читает:

- `id_Enc`, `courseID_Enc`, `parentCourseID_Enc`, `academicYearID_Enc`
- `courseCode`, `courseName`, `description`, `educationLevel`, `academicYear`
- `courseLanguageTrack`, `profileSubjects`, `examType`, `minScorePaid`, `minScoreGrant`

Пустой активный год на сервере даёт 503 «Active admissions year is not configured» — это ответ admissions-api, не баг Dio.

## Студент: расписание и отметка — `api_schedule_repository.dart`

| Метод | Путь |
|---|---|
| GET | `/api/student/me` |
| GET | `/api/timetable/terms/all` |
| GET | `/api/timetable/grid/byGroup` |
| GET | `/api/attendance/myStatus` |
| POST | `/api/attendance/checkin` |
| POST | `/api/attendance/checkin/pin` |
| GET | `/api/subject/all` |
| GET | `/api/room/all` |
| GET | `/api/studentgroups/curatorCandidates` |
| GET | `/api/student/groups` |

Сводка посещаемости: `GET /api/attendance/mySummary` — `api_attendance_summary_repository.dart`.

## Силлабус — `api_syllabus_repository.dart`

| Метод | Путь |
|---|---|
| GET | `/api/syllabus/student/list` |
| GET | `/api/syllabus/student/view/{id}` |

## Анкета — `api_person_card_repository.dart` → `PersonCard`

| Метод | Путь |
|---|---|
| GET | `/api/auth/card` |
| PUT | `/api/auth/card/contacts` |
| PUT | `/api/auth/card/personal` |
| PUT | `/api/auth/card/document` |
| PUT | `/api/auth/card/dormitory` |
| POST | `/api/auth/card/notes` |
| POST | `/api/auth/card/reveal` |
| GET | `/api/auth/card/lists` |

## Фото — `api_profile_photo_repository.dart`

| Метод | Путь |
|---|---|
| GET/POST/DELETE | `/api/profile/photo` |
| GET | `/api/profile/photo/{name}` |
| GET | `/api/profile/photo/state` |

## Не сервер (локально в приложении)

Документы приёма и чек-лист — SharedPreferences. FAQ, контакты, tuition, календарь приёма, черновик заявления — mock/in-memory, пока нет своих `api_*_repository` на эти разделы.
