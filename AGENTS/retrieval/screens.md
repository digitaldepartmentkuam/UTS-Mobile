# Экраны и навигация

Именованный маршрут один: `/student-login` → `LoginScreen`. Остальное — `Navigator.push` + `MaterialPageRoute`. `home` приложения — `LoginScreen` (`lib/app/app.dart`).

## Вход

| Экран | Файл | Куда ведёт |
|---|---|---|
| Welcome | `features/welcome/welcome_screen.dart` | абитуриент → `ApplicantEntry`; студент → `LoginScreen` |
| Login | `features/auth/login_screen.dart` | сессия студента → `StudentShell` |
| Applicant entry | `features/admissions/account/presentation/applicant_entry.dart` | дом приёма / регистрация |

## Приём (`AdmissionsHomeScreen`)

Файл: `features/admissions/presentation/admissions_home_screen.dart`.

| Секция | Экран |
|---|---|
| Программы | `programs/presentation/programs_screen.dart` → `program_details_screen.dart` |
| Стоимость | `tuition/presentation/` |
| Контакты | `contacts/presentation/contacts_screen.dart` |
| Заявления | `application/presentation/applicant_applications_content.dart` (черновик, отправка) → `application_status_screen.dart` |
| Календарь | `calendar/presentation/admission_calendar_screen.dart` |
| FAQ | `faq/presentation/` |
| Общежитие | заглушка «в разработке» |
| Регистрация | приостановлена: `account/presentation/applicant_signup_screen.dart` ни откуда не открывается |

## Студент (`StudentShell`)

Нижние вкладки: главная, расписание, профиль. IndexedStack сохраняет состояние.

| Зона | Экран |
|---|---|
| Главная | `student/home/presentation/student_dashboard_screen.dart` |
| Расписание | `student/schedule/presentation/schedule_screen.dart` |
| Посещаемость | `student/attendance/presentation/attendance_summary_screen.dart` |
| Профиль | `student/profile/presentation/student_profile_screen.dart` |
| Личные / документ / контакты / учёба | `profile_detail_screens.dart` |
| Силлабус | `student/syllabus/presentation/syllabus_screen.dart`, details, curriculum, material |

Док описан в корневом `AGENTS.md`: на главной виден всегда, в остальных модулях прячется при скролле.
