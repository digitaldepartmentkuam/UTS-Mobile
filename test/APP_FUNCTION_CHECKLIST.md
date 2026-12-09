# Чеклист функций UTS Mobile

Прогон всего набора: `flutter test`.
Сквозной проход по экранам абитуриента и тонкие правила заявки: `flutter test test/app_function_flow_test.dart`.
Живой шлюз не входит в обычный прогон. Его включают отдельно, когда поднят `http://127.0.0.1:5000`:

```
flutter test test/admissions/gateway_contract_test.dart --dart-define=LIVE_ADMISSIONS=true --dart-define=LIVE_USERNAME=... --dart-define=LIVE_PASSWORD=...
```

## Вход, сессия, блокировка

- Логин открывается сразу, без выбора роли. Кнопка абитуриента ведёт в приёмную, а не в регистрацию. `test/widget_test.dart`, `test/admissions/applicant_account_test.dart`.
- Неверный пароль, истёкшая сессия, смена пароля и выход не воскрешают старый токен. `test/auth_test.dart`, `test/auth_refresh_test.dart`.
- Повтор входа блокируется до конца Retry-After и сам снимает блокировку. `test/login_retry_notice_test.dart`.
- PIN: четыре цифры, подтверждение, чужой PIN не открывает, выход стирает защиту, поздний ответ не открывает чужой аккаунт. `test/app_lock/`.

## Абитуриент

- Док остаётся нажимаемым поверх вложенного экрана. Назад из раздела возвращает на главную, назад с главной — на вход. `test/widget_test.dart`, `test/app_function_flow_test.dart`.
- Программы: страница, поиск, фильтр, детали без подмены цены нулём. Вариант без `admissionProgramID_Enc` нельзя подать. `test/program_catalog_test.dart`.
- Календарь поступления: пустой день, смена месяца, чужой год не затирает выбранный, 401 не разлогинивает студента. `test/admission_calendar_test.dart`, `test/admissions/public_calendar_test.dart`.
- Документы: пустой список допустим, слишком большой шаблон отменяется, код ошибки сохраняется. `test/admissions/public_documents_test.dart`.
- Общежитие ещё не раздел: плашка «в разработке», без перехода. `test/app_function_flow_test.dart`.
- Контакты: пустой call-центр допустим, битый телефон отклоняется. `test/admissions/gateway_contract_test.dart`.
- FAQ: раскрытие, сжатие, фильтр, повторный запрос при возврате, 429 не зацикливается. `test/admissions/faq_screen_test.dart`, `test/admissions/public_faq_test.dart`.
- Карусель главной: свайп и открытие поста. `test/admissions/public_content_test.dart`.

## Заявка

- Пустой черновик: «Ознакомьтесь с договором», «Осталось 16 полей», «Осталось 3». Фон карточки обычный, без обводки. `test/app_function_flow_test.dart`.
- Готовый шаг красит только подложку иконки. Стрелка остаётся сапфировой. Там же.
- Анкета: 16 групп, ИИН ровно 12 цифр, дата документа не раньше рождения, «нет отчества» и неизвестные родители не подставляют пустые строки, несовместимые льготы не завершают карточку. Несохранённый Назад спрашивает. `test/admissions/personal_card_test.dart`, `test/admissions/admissions_draft_screen_test.dart`.
- Отправка сначала пишет `requestId` и `secretCode` локально. Тело содержит `referenceCodes`. Таймаут, 409, 429, 503 и чужой секрет не зачищаются успехом. `test/admissions/application_submission_test.dart`.
- Уже отправленная заявка: галочка на «Отправить заявку» и окно «Заявка уже создана», в том числе с экрана программы. Отклонённая открывает анкету заново. Неподтверждённая отправка просит повторить тот же запрос. Там же.
- В списке нет номера. Отклонена — крестик, отправлена — часы, принята и ожидание звонка — галочка. Номер остаётся внутри открытой заявки. `test/app_function_flow_test.dart`, `test/admissions/application_submission_test.dart`.
- Локальный черновик переживает перезапуск и выход студента. Битый файл не стирается молча. `test/admissions/admissions_draft_repository_test.dart`.

## Студент

- Док не скрывается прокруткой и доступен с Главной, Учёбы и Профиля. `test/student_shell_test.dart`.
- Расписание: неделя, пустая неделя, перенос, отмена, чужая группа не подменяется своей. `test/schedule_test.dart`.
- Посещаемость: QR, PIN преподавателя, геозона, сводка без подмены неизвестного нулём. `test/attendance_test.dart`, `test/attendance_contract_test.dart`, `test/attendance_summary_test.dart`.
- Силлабус, учебный план и материал занятия. `test/syllabus/`.
- Академический календарь: високосный год, пустой ответ, смена языка без нового запроса. `test/academic_calendar/`.
- Профиль: личные данные, контакты, фото, сессии телефона. `test/profile_personal_screen_test.dart`, `test/profile_contacts_screen_test.dart`, `test/profile_photo_test.dart`, `test/person_card_test.dart`.
- Языки RU, KK и EN не ломают экраны на узкой ширине. `test/student_localization_test.dart`.
