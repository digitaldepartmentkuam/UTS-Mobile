# Связь с UTS-MS

| | |
|---|---|
| Репозиторий | `C:\Users\Islam\Desktop\KUAM\UTS-MS` |
| GitHub | `digitaldepartmentkuam/UTS-MS` |
| Ветка staging | `staging` |
| Локальный gateway | `http://127.0.0.1:5000` (compose project `uts-test`) |
| Прод по умолчанию в приложении | `https://uts.kuam.kz` |
| Playbook облака | `docs/railway-staging.md` |

Приложение знает только префиксы gateway. Имена кластеров YARP — в `UTS.Gateway/appsettings.json`.

| Префикс, который зовёт приложение | Сервис UTS-MS | Где смотреть контракт |
|---|---|---|
| `/api/auth/**` | admin-api | `UTS.MS-Admin/Controllers/AuthController.cs`, PersonCard |
| `/api/student/**` | admin-api | student controllers |
| `/api/subject/**`, `/api/room/**`, `/api/studentgroups/**` | admin-api | справочники |
| `/api/profile/photo/**` | admin-api | профиль |
| `/api/timetable/**`, `/api/attendance/**` | timetable-api | `UTS.MS-Timetable` |
| `/api/syllabus/**` | syllabus-api | `UTS.MS-Syllabus` |
| `/api/admissions/public/**` | admissions-api | `UTS.MS-Admissions/Controllers/PublicController.cs` |

## Типы аккаунтов (admin `authdetails.UserRole`)

| userType в `/api/auth/me` | Кто | Что умеет приложение |
|---|---|---|
| `STUDENT` | студент | shell: главная, расписание, посещаемость, профиль, силлабус |
| `APPLICANT` | абитуриент (`UserRole=3`) | регистрация есть; полноценный кабинет заявок на API ещё не доведён (заявки в приложении mock) |
| staff | сотрудник | мобильный кабинет сотрудника не является целью приложения |

Id между сервисами в JSON для клиента — строки `*_Enc`, не сырые int.

## Чего в приложении нет, хотя есть в UTS-MS

Клубы, мероприятия, уведомления, тестирование, KPI, задания, видеодекции, общежитие как сервис, staff CMS «Приёмная» (`/home/admissions`, permission `admissions.manage`). Это веб UTS.Frontend.
