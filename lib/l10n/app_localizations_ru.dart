// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'UTS Mobile';

  @override
  String get applicant => 'Абитуриент';

  @override
  String get student => 'Студент';

  @override
  String get tuitionTitle => 'Стоимость обучения';

  @override
  String get academicYear => 'Учебный год';

  @override
  String get perYear => 'в год';

  @override
  String get demoData => 'Демонстрационные данные';

  @override
  String get demoWarning => 'Цены приведены только для тестирования.';

  @override
  String get tuitionUnavailable => 'Стоимость пока не опубликована';

  @override
  String get retry => 'Повторить';

  @override
  String get authCheckingSession => 'Проверка серверной сессии…';

  @override
  String get authProfileSyncing => 'Получаем данные профиля…';

  @override
  String get authProfileSyncUnavailable =>
      'Вход выполнен, но данные профиля временно недоступны.';

  @override
  String get authCancelLogin => 'Отменить вход';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get quickSettingsTitle => 'Быстрые настройки';

  @override
  String get appLanguage => 'Язык приложения';

  @override
  String get admissionBannerLabel => 'ПОСТУПЛЕНИЕ В УНИВЕРСИТЕТ';

  @override
  String get admissionBannerTitle => 'Твой путь начинается здесь';

  @override
  String get admissionBannerDescription =>
      'Всё необходимое для будущих студентов в одном приложении.';

  @override
  String get admissionSection => 'Поступление';

  @override
  String get programsTitle => 'Образовательные программы';

  @override
  String get programsSubtitle => 'Специальности и направления';

  @override
  String get tuitionSubtitle => 'Информация об оплате';

  @override
  String get calendarTitle => 'Календарь поступления';

  @override
  String get calendarSubtitle => 'Важные даты';

  @override
  String get documentsTitle => 'Документы';

  @override
  String get documentsSubtitle => 'Что необходимо для поступления';

  @override
  String get dormitoryTitle => 'Общежитие';

  @override
  String get dormitorySubtitle => 'Проживание и заселение';

  @override
  String get contactsTitle => 'Контакты';

  @override
  String get contactsSubtitle => 'Приёмная комиссия';

  @override
  String get admissionInfo =>
      'Информация о поступлении обновляется после получения официальных данных университета.';

  @override
  String get tuitionSearch => 'Поиск образовательной программы';

  @override
  String get tuitionDemoWarning =>
      'Демонстрационные цены. Не являются официальной стоимостью обучения.';

  @override
  String get tuitionDataSource => 'Источник данных';

  @override
  String get tuitionApiUnavailable =>
      'API стоимости обучения пока не подключён';

  @override
  String get tuitionNoResults => 'Программы не найдены';

  @override
  String get tuitionYear => 'Учебный год';

  @override
  String get calendarDemoWarning =>
      'Демонстрационные события. Эти даты не являются официальными сроками приёмной комиссии.';

  @override
  String get calendarApiUnavailable =>
      'Серверный календарь пока не подключён. Официальные даты ещё не опубликованы.';

  @override
  String get calendarLoadError => 'Не удалось загрузить календарь';

  @override
  String get calendarPreviousMonth => 'Предыдущий месяц';

  @override
  String get calendarNextMonth => 'Следующий месяц';

  @override
  String get calendarChooseMonth => 'Выберите дату, месяц и год';

  @override
  String get calendarEventsForDay => 'События дня';

  @override
  String get calendarNoEvents => 'На выбранный день событий нет';

  @override
  String get calendarUpcoming => 'Ближайшие события';

  @override
  String get calendarNoUpcoming => 'Ближайших событий нет';

  @override
  String get calendarLocation => 'Место';

  @override
  String get calendarClose => 'Закрыть';

  @override
  String get mobileSessionsTitle => 'Активные мобильные сеансы';

  @override
  String get mobileSessionsRetry => 'Повторить';

  @override
  String get mobileSessionsEmpty => 'Активных сеансов нет';

  @override
  String get mobileSessionsLogoutOthers => 'Выйти на других устройствах';

  @override
  String get mobileSessionsLogoutAll => 'Выйти на всех устройствах';

  @override
  String get mobileSessionsPassword => 'Текущий пароль';

  @override
  String get mobileSessionsConfirm => 'Подтвердить';

  @override
  String get mobileSessionsCurrent => 'Это устройство';

  @override
  String get mobileSessionsRevoke => 'Завершить сеанс';

  @override
  String get mobileSessionsActionFailed => 'Не удалось обновить сеансы';

  @override
  String get calendarTypeDocuments => 'Приём документов';

  @override
  String get calendarTypeExam => 'Вступительные испытания';

  @override
  String get calendarTypeConsultation => 'Консультация';

  @override
  String get calendarTypeResults => 'Публикация результатов';

  @override
  String get calendarTypeOther => 'Другое мероприятие';

  @override
  String get levelBachelor => 'Бакалавриат';

  @override
  String get levelMaster => 'Магистратура';

  @override
  String get levelDoctorate => 'Докторантура';

  @override
  String get documentsActualityWarning =>
      'Перечень основан на опубликованных PDF университета. Уточняйте актуальность для текущей приёмной кампании. Электронная копия не заменяет оригинал.';

  @override
  String documentsProgress(int prepared, int total) {
    return 'Подготовлено: $prepared из $total';
  }

  @override
  String get documentsOpenOriginal => 'Открыть оригинальный PDF';

  @override
  String get documentsDetails => 'Подробные требования';

  @override
  String get requirementRequired => 'Обязательно';

  @override
  String get requirementConditional => 'При наличии / условно';

  @override
  String get requirementUnspecified => 'Требование уточняется';

  @override
  String get documentsOriginalRequired => 'Требуется оригинал';

  @override
  String documentsCopies(int count) {
    return 'Копии: $count';
  }

  @override
  String get documentsSeeOriginal => 'Смотрите оригинальный перечень';

  @override
  String get documentsOriginalTitle => 'Оригинальный перечень';

  @override
  String get documentsPdfError =>
      'Не удалось проверить PDF. Повторите попытку или откройте оригинальную ссылку.';

  @override
  String get documentsPdfReady =>
      'PDF проверен. Откройте его во встроенном браузере приложения с масштабированием и прокруткой страниц.';

  @override
  String get documentsViewInApp => 'Открыть в приложении';

  @override
  String get documentsOpenBrowser => 'Открыть в браузере';

  @override
  String get applicationSectionTitle => 'Предварительная проверка документов';

  @override
  String get applicationSectionSubtitle =>
      'Демо-заявление без отправки на сервер';

  @override
  String get applicationEntryTitle => 'Подача документов';

  @override
  String get applicationEntrySubtitle =>
      'Подача, проверка заявления и перечень документов';

  @override
  String get applicationSectionDescription =>
      'Раздел предназначен для предварительной проверки документов приёмной комиссией.';

  @override
  String get applicationReleaseUnavailable =>
      'Сервис подачи и проверки заявлений пока недоступен: подключение к университету ещё не выполнено.';

  @override
  String get applicationDemoWarning =>
      'Демонстрационный режим: не вводите реальные персональные данные. Заявление не отправляется в университет.';

  @override
  String get applicationCreate => 'Подать документы';

  @override
  String get applicationCheck => 'Проверить заявление';

  @override
  String get applicationNext => 'Далее';

  @override
  String get applicationBack => 'Назад';

  @override
  String get applicationStepProgram => 'Уровень и программа';

  @override
  String get applicationStepProfile => 'Анкета';

  @override
  String get applicationStepDocuments => 'Документы';

  @override
  String get applicationStepReview => 'Проверка';

  @override
  String get applicationLevel => 'Уровень образования';

  @override
  String get applicationProgram => 'Образовательная программа';

  @override
  String get applicationDemoPrograms =>
      'Демонстрационные программы: API пока не классифицирует программы по уровню';

  @override
  String get applicationPersonalWarning =>
      'Не используйте реальные персональные данные — форма работает только локально в памяти.';

  @override
  String get applicationLastName => 'Фамилия';

  @override
  String get applicationFirstName => 'Имя';

  @override
  String get applicationMiddleName => 'Отчество (необязательно)';

  @override
  String get applicationPhone => 'Телефон';

  @override
  String get applicationEmail => 'Email (необязательно)';

  @override
  String get applicationRequired => 'Заполните обязательное поле';

  @override
  String get applicationInvalidEmail => 'Введите корректный email';

  @override
  String get applicationFakeFilesWarning =>
      'Прикрепление демонстрационное: создаются только вымышленные имена файлов.';

  @override
  String get applicationNoAttachment => 'Демо-вложение отсутствует';

  @override
  String get applicationAttachDemo => 'Прикрепить демо-файл';

  @override
  String get applicationRemoveAttachment => 'Удалить демо-файл';

  @override
  String get applicationApplicant => 'Заявитель';

  @override
  String applicationAttachedCount(int count, int total) {
    return 'Прикреплено: $count из $total';
  }

  @override
  String get applicationSubmit => 'Отправить на предварительную проверку';

  @override
  String get applicationCreated => 'Демо-заявление создано';

  @override
  String get applicationNumber => 'Номер заявления';

  @override
  String get applicationAccessCode => 'Секретный код';

  @override
  String get applicationSaveCode =>
      'Сохраните номер и код. Это демонстрационные реквизиты, они исчезнут после перезапуска приложения.';

  @override
  String get applicationMemoryWarning =>
      'Демо-заявления хранятся только в памяти и исчезают после перезапуска. Секретный код не сохраняется.';

  @override
  String get applicationAccessDenied => 'Неверный номер или секретный код';

  @override
  String get applicationNotFound =>
      'Заявление не найдено или номер и секретный код не совпадают';

  @override
  String get applicationChecking => 'Проверяем…';

  @override
  String get applicationShowCode => 'Показать секретный код';

  @override
  String get applicationHideCode => 'Скрыть секретный код';

  @override
  String get applicationRecentTitle => 'Недавно открытые заявления';

  @override
  String get applicationRecentEmpty =>
      'Здесь появятся заявления, к которым вы получите доступ в этом сеансе.';

  @override
  String get applicationOpen => 'Открыть заявление';

  @override
  String get applicationCreatedAt => 'Создано';

  @override
  String get applicationStatus => 'Статус';

  @override
  String get applicationHistory => 'История статусов';

  @override
  String get applicationDocumentsTitle => 'Необходимые документы';

  @override
  String get applicationDocumentsDescription =>
      'Бакалавриат, магистратура, докторантура';

  @override
  String get applicationDocumentsOpen => 'Посмотреть перечень';

  @override
  String get applicationPreApprovedNotice =>
      'Предварительная проверка пройдена. Это не означает зачисление в университет.';

  @override
  String get applicationReplaceDemo => 'Заменить демо-вложение';

  @override
  String get applicationResubmit => 'Повторно отправить исправления';

  @override
  String get applicationDebugStatus => 'Debug: изменить статус';

  @override
  String get statusDraft => 'Черновик';

  @override
  String get statusSubmitted => 'Отправлено';

  @override
  String get statusUnderReview => 'На проверке';

  @override
  String get statusRevisionRequired => 'Требуется доработка';

  @override
  String get statusPreApproved => 'Предварительно одобрено';

  @override
  String get statusRejected => 'Отклонено';

  @override
  String get statusCancelled => 'Отменено';

  @override
  String get demoProgramBachelor => 'Демо: программа бакалавриата';

  @override
  String get demoProgramMaster => 'Демо: программа магистратуры';

  @override
  String get demoProgramDoctorate => 'Демо: программа докторантуры';

  @override
  String get applicationAddress => 'Адрес проживания';

  @override
  String get applicationStudyMode => 'Форма обучения';

  @override
  String get applicationFundingType => 'Основание обучения';

  @override
  String get applicationFullTime => 'Очная';

  @override
  String get applicationPartTime => 'Заочная';

  @override
  String get applicationGrant => 'Грант';

  @override
  String get applicationPaid => 'Платное обучение';

  @override
  String get applicationPreview => 'Предпросмотр заявления';

  @override
  String get attendanceTitle => 'Посещаемость';

  @override
  String get attendanceScanQr => 'Сканировать QR';

  @override
  String get attendancePinLabel => 'Четырёхзначный код';

  @override
  String get attendanceCheckin => 'Отметиться';

  @override
  String get attendanceMarked => 'Посещение отмечено';

  @override
  String get attendanceNotMarked => 'Отметка отсутствует';

  @override
  String get attendanceCodeNotYet => 'Ввод кода ещё не открыт';

  @override
  String get attendanceCodeClosed => 'Регистрация по коду завершена';

  @override
  String get attendanceCodeOff => 'Отметка по коду отключена';

  @override
  String get attendanceUnavailable => 'Отметка посещаемости недоступна';

  @override
  String attendanceSeconds(int seconds) {
    return 'До изменения: $seconds сек.';
  }

  @override
  String get attendanceCameraPermission =>
      'Нет доступа к камере. Разрешите доступ в настройках устройства.';

  @override
  String get attendanceInvalidQr =>
      'QR-код не относится к этому занятию или получен с недоверенного адреса.';

  @override
  String get attendanceSending => 'Отправка отметки…';

  @override
  String get attendancePresent => 'Посещение успешно отмечено';

  @override
  String get attendanceLate => 'Отмечено опоздание';

  @override
  String get attendanceAlready => 'Посещение уже было отмечено';

  @override
  String get attendanceAlreadyTeacher =>
      'Посещение уже отмечено преподавателем';

  @override
  String get attendanceCorrected => 'Статус посещения исправлен';

  @override
  String get attendanceBadRequest =>
      'Код или QR недействителен либо окно регистрации закрыто.';

  @override
  String get attendanceUnauthorized => 'Требуется повторный вход в систему.';

  @override
  String get attendanceForbidden => 'Нет доступа к отметке посещаемости.';

  @override
  String get attendanceRateLimited => 'Слишком много попыток. Повторите позже.';

  @override
  String get attendanceServerError => 'Сервер временно недоступен.';

  @override
  String get attendanceNetworkError => 'Нет соединения с сервером.';

  @override
  String get attendanceClose => 'Закрыть сканер';

  @override
  String get scheduleTitle => 'Расписание';

  @override
  String get scheduleCurrentWeek => 'Текущая неделя';

  @override
  String get scheduleDetails => 'Подробности занятия';

  @override
  String get scheduleLoading => 'Загружаем расписание…';

  @override
  String get scheduleNoLessons => 'Занятий нет';

  @override
  String get scheduleViewByDay => 'По дням';

  @override
  String get scheduleViewWeekList => 'Списком';

  @override
  String get scheduleNoLessonsWeek => 'Занятий за неделю нет';

  @override
  String get scheduleNoLessonsWeekMessage =>
      'На выбранной учебной неделе занятий нет.';

  @override
  String get scheduleSemester => 'Семестр';

  @override
  String scheduleAcademicWeek(int week) {
    return '$week-я учебная неделя';
  }

  @override
  String scheduleLessonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count занятия',
      many: '$count занятий',
      few: '$count занятия',
      one: '$count занятие',
    );
    return '$_temp0';
  }

  @override
  String get scheduleInvalidWeekTitle => 'Не удалось подтвердить пустую неделю';

  @override
  String get scheduleInvalidWeekMessage =>
      'Часть расписания содержит некорректные данные о датах или группах.';

  @override
  String get studentHomeTab => 'Главная';

  @override
  String get studentProfile => 'Профиль';

  @override
  String get studentGreeting => 'Здравствуйте';

  @override
  String get studentUpcomingLessons => 'Ближайшие занятия';

  @override
  String get studentOpenSchedule => 'Открыть расписание';

  @override
  String get studentScheduleUnavailable => 'Расписание временно недоступно';

  @override
  String get studentNoUpcomingLessons => 'Ближайших занятий нет';

  @override
  String get studentLesson => 'Занятие';

  @override
  String get studentUniversityServices => 'Сервисы университета';

  @override
  String get studentScheduleServiceSubtitle => 'Занятия и учебные недели';

  @override
  String get studentMyAttendance => 'Моя посещаемость';

  @override
  String get studentAttendanceServiceSubtitle => 'Статистика и история';

  @override
  String get studentPersonalInfo => 'Личная информация';

  @override
  String get studentFullName => 'ФИО';

  @override
  String get studentGroup => 'Учебная группа';

  @override
  String get studentSettings => 'Настройки';

  @override
  String get studentSecurity => 'Безопасность';

  @override
  String get studentServerSession => 'Серверная авторизация';

  @override
  String get studentServerSessionDescription =>
      'Доступ подтверждается защищённой серверной сессией';

  @override
  String get studentLogout => 'Выйти';

  @override
  String get studentLogoutConfirm => 'Выйти из студенческого кабинета?';

  @override
  String get profilePhotoChange => 'Изменить фотографию';

  @override
  String get profilePhotoChooseGallery => 'Выбрать из галереи';

  @override
  String get profilePhotoTakePhoto => 'Сделать фотографию';

  @override
  String get profilePhotoDelete => 'Удалить фотографию';

  @override
  String get profilePhotoDeleteConfirm => 'Удалить фотографию профиля?';

  @override
  String get profilePhotoUpdated => 'Фотография обновлена';

  @override
  String get profilePhotoDeleted => 'Фотография удалена';

  @override
  String get profilePhotoUploadFailed => 'Не удалось загрузить фотографию';

  @override
  String get profilePhotoRejected => 'Фотография отклонена';

  @override
  String get profilePhotoRejectionReason => 'Причина отклонения';

  @override
  String get profilePhotoInvalidFile =>
      'Выберите изображение JPEG, PNG или WebP.';

  @override
  String get profilePhotoTooLarge => 'Файл фотографии слишком большой.';

  @override
  String get profilePhotoNoAccess => 'Нет доступа к изменению фотографии.';

  @override
  String get profilePhotoTimeout =>
      'Проверка фотографии заняла слишком много времени. Повторите попытку.';

  @override
  String get profilePhotoReplacementRequired =>
      'Необходимо заменить фотографию профиля';

  @override
  String get profileEditData => 'Редактировать данные';

  @override
  String get profileUsername => 'Логин';

  @override
  String get profilePhone => 'Телефон';

  @override
  String get profilePhoneEmptyHint =>
      'Оставьте поле пустым, чтобы не менять номер';

  @override
  String get profileUsernameTooShort =>
      'Логин должен содержать не менее четырёх символов';

  @override
  String get profileUsernameInvalid =>
      'Используйте латинские буквы, цифры, точку, подчёркивание или дефис';

  @override
  String get profilePhoneInvalid => 'Введите номер в формате +7XXXXXXXXXX';

  @override
  String get profileNoChanges => 'Изменений нет';

  @override
  String get profileSave => 'Сохранить';

  @override
  String get profileDataUpdated => 'Данные профиля обновлены';

  @override
  String get profileChangePassword => 'Изменить пароль';

  @override
  String get profileCurrentPassword => 'Текущий пароль';

  @override
  String get profileNewPassword => 'Новый пароль';

  @override
  String get profileConfirmPassword => 'Подтверждение нового пароля';

  @override
  String get profileCurrentPasswordRequired => 'Введите текущий пароль';

  @override
  String get profilePasswordTooShort =>
      'Пароль должен содержать не менее шести символов';

  @override
  String get profilePasswordsDoNotMatch => 'Пароли не совпадают';

  @override
  String get profilePasswordChanged => 'Пароль изменён';

  @override
  String get profileInvalidCurrentPassword => 'Неверный текущий пароль';

  @override
  String get profileUsernameTaken => 'Этот логин уже занят';

  @override
  String get profileSessionEnded => 'Сессия завершена. Войдите снова.';

  @override
  String get profileUpdateForbidden => 'Нет доступа к изменению профиля';

  @override
  String get profileUpdateRateLimited =>
      'Слишком много попыток. Повторите позже.';

  @override
  String get profileUpdateTimeout =>
      'Сервер не ответил вовремя. Повторите попытку.';

  @override
  String get profileUpdateConnection => 'Нет подключения к серверу UTS';

  @override
  String get profileUpdateServer => 'Сервер временно недоступен';

  @override
  String get profileUpdateFailed => 'Не удалось обновить профиль';

  @override
  String get profileUpdateSavedPendingSync =>
      'Изменение сохранено, но обновить профиль сейчас не удалось.';

  @override
  String get profileRetrySync => 'Повторить обновление';

  @override
  String get scheduleLessonsTab => 'Занятия';

  @override
  String get attendanceOverall => 'Общая статистика';

  @override
  String get attendanceRate => 'Посещаемость';

  @override
  String get attendanceRateWithExcused => 'С уважительными причинами';

  @override
  String get attendanceMarkedCount => 'Отметок';

  @override
  String get attendancePresentCount => 'Присутствовал';

  @override
  String get attendanceLateCount => 'Опоздал';

  @override
  String get attendanceAbsentCount => 'Отсутствовал';

  @override
  String get attendanceExcusedCount => 'Уважительно';

  @override
  String get attendanceMadeUpCount => 'Отработано';

  @override
  String get attendanceBySubject => 'По дисциплинам';

  @override
  String get attendanceHistory => 'История';

  @override
  String get attendanceNoSubjectStats => 'Статистики по дисциплинам пока нет';

  @override
  String get attendanceNoHistory => 'История пропусков пуста';

  @override
  String get attendanceUnknownSubject => 'Название дисциплины недоступно';

  @override
  String get attendanceReferencesPartial =>
      'Часть названий дисциплин временно недоступна.';

  @override
  String get attendanceEmptyTitle => 'Статистики пока нет';

  @override
  String get attendanceEmptyMessage =>
      'После появления отметок здесь отобразится посещаемость.';

  @override
  String get attendanceSummaryUnauthorized => 'Сессия истекла. Войдите снова.';

  @override
  String get attendanceSummaryForbidden =>
      'Нет доступа к статистике посещаемости.';

  @override
  String get attendanceSummaryInvalid => 'Сервер вернул некорректные данные.';

  @override
  String get attendanceSummaryNetwork =>
      'Не удалось загрузить статистику. Проверьте подключение.';

  @override
  String get attendanceStatusAbsent => 'Отсутствовал';

  @override
  String get attendanceStatusLate => 'Опоздал';

  @override
  String get attendanceStatusExcused => 'Уважительная причина';

  @override
  String get attendanceStatusPresent => 'Присутствовал';

  @override
  String get attendanceStatusUnknown => 'Неизвестный статус';

  @override
  String get attendanceMadeUp => 'Отработано';

  @override
  String attendanceWeek(int week) {
    return '$week-я неделя';
  }

  @override
  String get notificationsTitle => 'Уведомления';

  @override
  String get notificationsEmpty => 'Уведомлений пока нет';

  @override
  String get notificationsEmptyUnread => 'Непрочитанных уведомлений нет';

  @override
  String get notificationsEmptyConfirm =>
      'Нет уведомлений, требующих ознакомления';

  @override
  String get notificationsLoadError => 'Не удалось загрузить уведомления';

  @override
  String get notificationsRetry => 'Повторить';

  @override
  String get notificationsFilterAll => 'Все';

  @override
  String get notificationsFilterUnread => 'Непрочитанные';

  @override
  String get notificationsFilterConfirm => 'Нужно ознакомиться';

  @override
  String get notificationsAllSections => 'Все разделы';

  @override
  String get notificationsMarkAllRead => 'Прочитать все';

  @override
  String get notificationsConfirm => 'Ознакомлен(а)';

  @override
  String get notificationsConfirmed => 'Вы ознакомлены';

  @override
  String get notificationsConfirmFailed =>
      'Не удалось подтвердить. Повторите попытку.';

  @override
  String get notificationsEmergency => 'Экстренное';

  @override
  String notificationsCollapsed(int count) {
    return 'Похожих: $count';
  }

  @override
  String notificationsFrom(String sender) {
    return 'От: $sender';
  }

  @override
  String get notificationsOpen => 'Открыть';

  @override
  String get notificationsSettings => 'Настройки уведомлений';

  @override
  String get notificationsSettingsSubtitle => 'Разделы, push, тихие часы';

  @override
  String notificationsUnreadBadge(int count) {
    return 'Непрочитанных: $count';
  }

  @override
  String get notificationSettingsSections => 'Разделы';

  @override
  String get notificationSettingsSectionsHint =>
      'Отключённый раздел не присылает уведомлений. Важное и то, что касается вашей учётной записи, отключить нельзя.';

  @override
  String get notificationSettingsPush => 'Push-уведомления';

  @override
  String get notificationSettingsPushHint =>
      'Уведомления придут на этот телефон, даже когда приложение закрыто.';

  @override
  String get notificationSettingsThisDevice => 'На этом устройстве';

  @override
  String get notificationSettingsCheck => 'Проверить';

  @override
  String notificationSettingsDevices(int count) {
    return 'Подключено устройств: $count';
  }

  @override
  String get notificationSettingsPushInstant => 'Сразу';

  @override
  String notificationSettingsPushDigest(String hour) {
    return 'Вечерней сводкой, в $hour';
  }

  @override
  String get notificationSettingsPushOff => 'Не присылать push';

  @override
  String get notificationSettingsQuietHours => 'Тихие часы';

  @override
  String get notificationSettingsQuietHint =>
      'В это время push не приходят, а утром придёт одна сводка. Экстренные уведомления приходят всегда.';

  @override
  String get notificationSettingsQuietFrom => 'С';

  @override
  String get notificationSettingsQuietTo => 'До';

  @override
  String get notificationSettingsPermissionDenied =>
      'Уведомления запрещены в настройках телефона. Разрешите их для приложения, чтобы получать push.';

  @override
  String get notificationSettingsUnavailable =>
      'Push-уведомления на этом устройстве недоступны. Список уведомлений работает как обычно.';

  @override
  String get notificationSettingsTestSent =>
      'Проверочное уведомление отправлено';

  @override
  String get notificationSettingsTestFailed =>
      'Ни одно устройство не приняло push';

  @override
  String get notificationSettingsSaveFailed => 'Не удалось сохранить настройки';

  @override
  String get notificationSettingsLoadFailed => 'Не удалось загрузить настройки';

  @override
  String get notificationCategoryAnnouncements => 'Объявления';

  @override
  String get notificationCategoryEvents => 'Мероприятия';

  @override
  String get notificationCategoryClubs => 'Кружки';

  @override
  String get notificationCategoryTesting => 'Тесты';

  @override
  String get notificationCategoryTasks => 'Отработки';

  @override
  String get notificationCategoryVlectures => 'Видеолекции';

  @override
  String get notificationCategorySyllabus => 'Силлабусы';

  @override
  String get notificationCategoryTimetable => 'Расписание';

  @override
  String get notificationCategoryKpi => 'KPI';

  @override
  String get notificationCategoryAccount => 'Учётная запись';

  @override
  String get notificationCategoryBanners => 'Баннеры';

  @override
  String get notificationCategoryStudents => 'Студенты';

  @override
  String get notificationCategoryActivity => 'Активность';

  @override
  String get notificationSettingsOpenSettings => 'Открыть настройки';
}
