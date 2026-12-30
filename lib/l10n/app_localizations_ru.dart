// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get notificationGroupStudy => 'Учёба';

  @override
  String get notificationGroupCampus => 'Жизнь университета';

  @override
  String get notificationGroupAccount => 'Учётная запись и поддержка';

  @override
  String get notificationAlwaysOn => 'Всегда включены';

  @override
  String get notificationsRead => 'Прочитано';

  @override
  String get remoteOpenOutside => 'Открыть через другое приложение';

  @override
  String get remotePause => 'Пауза';

  @override
  String get remotePlay => 'Воспроизвести';

  @override
  String get remoteCourses => 'Дистанционные курсы';

  @override
  String get remoteCourse => 'Дистанционный курс';

  @override
  String get remoteWork => 'Задание';

  @override
  String get remoteUnknownSubject => 'Дисциплина не указана';

  @override
  String get remoteMissingSubjects => 'Часть названий дисциплин недоступна.';

  @override
  String get remoteEmpty => 'У вас пока нет дистанционных курсов.';

  @override
  String get remoteEmptyWork => 'Нет заданий';

  @override
  String get remoteComplete => 'Все задания приняты';

  @override
  String remoteProgress(String accepted, String total, String percent) {
    return 'Принято $accepted из $total · $percent%';
  }

  @override
  String remoteSemester(String number) {
    return 'Семестр $number';
  }

  @override
  String remoteWeek(String number) {
    return 'Неделя $number';
  }

  @override
  String remoteWindow(String start, String end) {
    return 'Период выполнения $start — $end';
  }

  @override
  String remoteDue(String date) {
    return 'Срок сдачи $date';
  }

  @override
  String remoteOpens(String date) {
    return 'Откроется $date';
  }

  @override
  String remotePoints(String number) {
    return 'Балл $number';
  }

  @override
  String remotePassing(String number) {
    return 'Проходной балл $number';
  }

  @override
  String get remoteClosed => 'Ещё не открыто';

  @override
  String get remoteOverdue => 'Просрочено';

  @override
  String get remoteLate => 'Сдано после срока';

  @override
  String get remoteAssigned => 'Назначено';

  @override
  String get remoteSubmitted => 'На проверке';

  @override
  String get remoteReturned => 'На доработке';

  @override
  String get remoteAwaiting => 'Ожидает принятия';

  @override
  String get remoteAccepted => 'Принято';

  @override
  String get remoteSuperseded => 'Заменено';

  @override
  String get remoteCancelled => 'Отменено';

  @override
  String get remoteUnknownStatus => 'Статус неизвестен';

  @override
  String get remoteInstructions => 'Условие';

  @override
  String get remoteMaterials => 'Материалы преподавателя';

  @override
  String get remoteAnswer => 'Ответ';

  @override
  String get remoteAnswerText => 'Текст ответа';

  @override
  String get remoteAnswerFormat => 'Формат ответа';

  @override
  String get remotePreview => 'Предпросмотр ответа';

  @override
  String get remotePlain => 'Обычный текст';

  @override
  String get remoteMath => 'Математика';

  @override
  String get remoteChemistry => 'Химия';

  @override
  String get remotePhysics => 'Физика';

  @override
  String get remoteCode => 'Код';

  @override
  String get remoteNeedsFile => 'Прикрепите файл';

  @override
  String get remoteNeedsText => 'Введите ответ';

  @override
  String get remoteNeedsEither =>
      'Введите ответ, прикрепите файл или сделайте и то и другое';

  @override
  String get remoteChooseFiles => 'Выбрать файлы';

  @override
  String get remoteRemoveFile => 'Убрать файл';

  @override
  String remoteUploadRules(String count, String megabytes, String types) {
    return 'До $count файлов, до $megabytes МБ на файл. Форматы $types.';
  }

  @override
  String remoteFileSize(String number) {
    return '$number МБ';
  }

  @override
  String get remoteFileRejected =>
      'Проверьте доступность, формат и размер выбранных файлов.';

  @override
  String get remoteHistory => 'История попыток';

  @override
  String remoteAttempt(String number) {
    return 'Попытка $number';
  }

  @override
  String get remoteComment => 'Комментарий преподавателя';

  @override
  String get remoteDownload => 'Скачать';

  @override
  String get remoteOpen => 'Открыть';

  @override
  String get remoteFileUnavailable => 'Файл недоступен';

  @override
  String get remoteStorage =>
      'Не удалось записать файл. Проверьте свободное место.';

  @override
  String get remoteIncomplete =>
      'Файл не скачался полностью. Повторите скачивание.';

  @override
  String get remoteSend => 'Отправить на проверку';

  @override
  String get remoteResend => 'Отправить доработку';

  @override
  String get remoteSending => 'Передаём ответ…';

  @override
  String get remoteWaiting => 'Ожидаем ответ сервера…';

  @override
  String get remoteChecking => 'Проверяем статус отправки…';

  @override
  String get remoteCheckStatus => 'Проверить статус';

  @override
  String get remoteUncertain =>
      'Результат операции не подтверждён. Черновик сохранён.';

  @override
  String get remoteObserved =>
      'На сервере видна новая попытка с совпадающими данными. Сверьте историю перед следующей отправкой.';

  @override
  String get remoteServerAdvanced =>
      'Состояние задания на сервере изменилось. Исход прежней отправки не подтверждён. Черновик сохранён.';

  @override
  String get remoteRetryTitle => 'Повторить действие?';

  @override
  String get remoteRetryWarning =>
      'Последние проверки не показали изменения. Предыдущее действие всё ещё может сохраниться.';

  @override
  String get remoteSent => 'Ответ отправлен на проверку.';

  @override
  String get remoteAccept => 'Принять работу';

  @override
  String get remoteAcceptPrompt => 'Подтвердите принятие проверенной работы.';

  @override
  String get remoteWorkAccepted => 'Проверенная работа принята.';

  @override
  String get remoteUnavailable =>
      'Дистанционные курсы недоступны в мобильном приложении.';

  @override
  String get remoteUnauthorized =>
      'Не удалось подтвердить сессию. Обновите данные.';

  @override
  String get remoteForbidden =>
      'У вас нет доступа к этому ресурсу или действию.';

  @override
  String get remoteNotFound => 'Курс, задание или файл больше недоступны.';

  @override
  String get remoteInvalid =>
      'Сервер отклонил действие или не удалось прочитать данные. Обновите задание и проверьте ответ.';

  @override
  String get remoteTooLarge =>
      'Размер вложений превышает лимит запроса. Уменьшите объём файлов.';

  @override
  String get remoteMaintenance =>
      'Идут технические работы. Проверьте статус после восстановления доступа.';

  @override
  String get remoteNetwork =>
      'Не удалось подключиться. Проверьте соединение и повторите.';

  @override
  String get remoteError =>
      'Не удалось загрузить данные или выполнить действие.';

  @override
  String studentLessonDetailsDate(String date, String weekday) {
    return '$date, $weekday';
  }

  @override
  String get attendanceLessonNotStarted => 'Занятие ещё не началось';

  @override
  String get attendanceCheckinTitle => 'Отметка посещаемости';

  @override
  String get attendanceEnterPin => 'Введите PIN-код';

  @override
  String get attendanceCheckedIn => 'Вы отметились!';

  @override
  String get attendanceDone => 'Готово';

  @override
  String get attendanceVerifiedStatus => 'Текущий статус посещения';

  @override
  String get attendanceVerifying => 'Проверяем посещение…';

  @override
  String get attendanceUnconfirmed => 'Не удалось подтвердить отметку';

  @override
  String get attendanceUnconfirmedBody =>
      'Результат пока неизвестен. Проверьте статус посещения.';

  @override
  String get attendanceAuthorizationRefreshed =>
      'Сессия обновлена. Повторите отметку.';

  @override
  String get attendanceStatusCheckFailed =>
      'Не удалось загрузить статус. Проверьте ещё раз.';

  @override
  String get attendanceRetryAfterCheck =>
      'Сервер пока не показывает отметку. Можно повторить попытку вручную.';

  @override
  String get attendanceCheckStatus => 'Проверить статус';

  @override
  String get attendanceCheckinFailed => 'Отметку не удалось отправить';

  @override
  String get attendanceScanAgain => 'Отсканировать другой QR-код';

  @override
  String attendancePreviousStatus(String status) {
    return 'Предыдущий статус: $status';
  }

  @override
  String attendanceLastKnown(String status) {
    return 'Последний известный статус: $status';
  }

  @override
  String attendanceCardNotUpdated(String status) {
    return '$status · не обновлено';
  }

  @override
  String get studentAllLessons => 'Все занятия';

  @override
  String get studentUiLessonTimeAndPlace => 'Время и место';

  @override
  String studentUpcomingDate(String day, String date) {
    return '$day, $date';
  }

  @override
  String studentUpcomingRoom(String number) {
    return 'ауд. $number';
  }

  @override
  String studentUpcomingBuilding(String number) {
    return 'Корпус $number';
  }

  @override
  String studentUpcomingLocation(String building, String room) {
    return '$building · $room';
  }

  @override
  String get maintenanceTitle => 'Идут технические работы';

  @override
  String get maintenanceDefaultMessage =>
      'UTS Mobile временно недоступен, пока мы обновляем платформу.';

  @override
  String maintenanceEstimatedEnd(String time) {
    return 'Ориентировочное завершение: $time';
  }

  @override
  String get maintenanceContinues => 'Технические работы продолжаются.';

  @override
  String get maintenanceChecking => 'Проверяем доступность…';

  @override
  String get maintenanceCheck => 'Проверить доступность';

  @override
  String get maintenanceCheckFailed =>
      'Не удалось проверить доступность. Попробуйте ещё раз.';

  @override
  String get maintenanceAutoCheck =>
      'Пока приложение открыто, доступность проверяется автоматически.';

  @override
  String get maintenanceSessionSaved =>
      'Ваша сессия сохранена на этом устройстве.';

  @override
  String get maintenanceScheduled => 'Запланированы технические работы';

  @override
  String maintenanceStarts(String time) {
    return 'Начало: $time';
  }

  @override
  String get maintenanceDismiss => 'Закрыть уведомление о технических работах';

  @override
  String attendanceOpensAt(String time) {
    return 'Открывается: $time (время кампуса).';
  }

  @override
  String attendanceClosesAt(String time) {
    return 'Закрывается: $time (время кампуса).';
  }

  @override
  String get attendanceDeviceUnavailable =>
      'Не удалось получить данные устройства. Отметка не отправлена. Повторите попытку.';

  @override
  String get attendanceSharedPhone =>
      'С этого устройства на данном занятии уже отмечен другой студент.';

  @override
  String get attendanceStaleQr =>
      'QR-код устарел. Отсканируйте актуальный код.';

  @override
  String get attendanceNotFound => 'Занятие или QR-код не найден.';

  @override
  String get attendanceNotInList => 'Вас нет в списке студентов этого занятия.';

  @override
  String get attendanceNotStudent => 'Отметка доступна только студентам.';

  @override
  String get attendancePinWrong => 'Неверный код посещаемости.';

  @override
  String get attendancePinLocked =>
      'Ввод кода заблокирован сервером после неудачных попыток.';

  @override
  String get attendancePinDigits => 'Введите четырёхзначный код посещаемости.';

  @override
  String get attendanceMaintenance =>
      'Сервис временно недоступен: технические работы.';

  @override
  String get attendanceNotForApp =>
      'Эта операция недоступна в мобильном приложении.';

  @override
  String get attendanceGeneralError =>
      'Не удалось отметить посещение. Повторите попытку.';

  @override
  String attendanceAttemptsLeft(int count) {
    return 'Осталось попыток: $count.';
  }

  @override
  String attendanceWaitMinutes(int count) {
    return 'Подождите $count мин.';
  }

  @override
  String get attendanceLocationTitle => 'Подтверждение местоположения';

  @override
  String get attendanceLocationExplanation =>
      'Посещение уже отмечено. Университет запросил местоположение для проверки этой отметки. Координаты передаются однократно, только пока приложение открыто; история перемещений не сохраняется. Можно отказаться.';

  @override
  String get attendanceLocationAllow => 'Продолжить';

  @override
  String get attendanceLocationDecline => 'Не передавать';

  @override
  String get attendanceLocationRequesting => 'Запрашивается местоположение…';

  @override
  String get attendanceLocationSaved => 'Местоположение передано.';

  @override
  String get attendanceLocationNotSaved =>
      'Местоположение не сохранено. Повторная отметка не требуется.';

  @override
  String get lockTitle => 'Защита приложения';

  @override
  String get lockEnterPin => 'Введите PIN-код';

  @override
  String get lockCreatePin => 'Создайте PIN-код';

  @override
  String get lockConfirmPin => 'Повторите PIN-код';

  @override
  String get lockCurrentPin => 'Введите текущий PIN-код';

  @override
  String get lockSetupDescription =>
      'Защитите приложение четырёхзначным PIN-кодом. Его можно включить позднее в настройках безопасности.';

  @override
  String get lockSkip => 'Пропустить';

  @override
  String get lockMismatch => 'PIN-коды не совпадают. Создайте PIN заново.';

  @override
  String get lockWrongPin => 'Неверный PIN-код';

  @override
  String get lockStorageError =>
      'Не удалось прочитать или сохранить защиту. Повторите попытку или завершите сеанс и войдите заново.';

  @override
  String get lockBiometricTitle => 'Включить биометрию?';

  @override
  String get lockBiometricDescription =>
      'Разблокируйте приложение системной биометрией. PIN-код останется резервным способом входа.';

  @override
  String get lockBiometricReason => 'Подтвердите доступ к UTS Mobile';

  @override
  String get lockBiometricEnable => 'Включить биометрию';

  @override
  String get lockBiometricUse => 'Использовать биометрию';

  @override
  String get lockBiometricCanceled => 'Биометрия отменена. Введите PIN-код.';

  @override
  String get lockBiometricUnavailable =>
      'Биометрия недоступна или не настроена. Используйте PIN-код.';

  @override
  String get lockBiometricLocked =>
      'Система заблокировала биометрию. Используйте PIN-код.';

  @override
  String get lockBiometricError =>
      'Не удалось проверить биометрию. Используйте PIN-код.';

  @override
  String get lockNotNow => 'Не сейчас';

  @override
  String get lockForgotPin => 'Забыли PIN-код?';

  @override
  String get lockForgotDescription =>
      'Для сброса PIN-кода необходимо завершить текущий сеанс и повторно войти с логином и паролем. Локальная защита будет очищена.';

  @override
  String get lockSignOut => 'Выйти и войти заново';

  @override
  String get lockPinEnabled => 'PIN-код включён';

  @override
  String get lockPinDisabled => 'PIN-код отключён';

  @override
  String get lockEnablePin => 'Включить PIN-код';

  @override
  String get lockDisablePin => 'Отключить PIN-код';

  @override
  String get lockChangePin => 'Изменить PIN-код';

  @override
  String get lockBiometrics => 'Биометрия';

  @override
  String get lockOn => 'Включена';

  @override
  String get lockOff => 'Отключена';

  @override
  String get lockDeleteDigit => 'Удалить последнюю цифру';

  @override
  String get lockRetry => 'Повторить';

  @override
  String get lockCancel => 'Отмена';

  @override
  String lockWait(int seconds) {
    return 'Слишком много попыток. Подождите $seconds с.';
  }

  @override
  String lockPinProgress(int count) {
    return 'Введено цифр: $count из 4';
  }

  @override
  String authRetryAfter(int seconds) {
    return 'Повторить можно через $seconds с.';
  }

  @override
  String get authSessionNotFound => 'Сеанс уже завершён или не найден.';

  @override
  String get authSessionInvalid =>
      'Не удалось определить сеанс. Обновите список.';

  @override
  String get authAccountUnavailable =>
      'Учётная запись недоступна. Обратитесь в поддержку.';

  @override
  String get authRecoveryRequired =>
      'Безопасное восстановление сеанса недоступно. Выполните вход повторно.';

  @override
  String get authSessionChecking => 'Проверка сохранённой сессии';

  @override
  String get authSessionOffline => 'Нет подключения к интернету';

  @override
  String get authSessionOfflineDescription =>
      'Приложение не может проверить сохранённую сессию. Проверьте соединение и повторите попытку.';

  @override
  String get authSessionCheckUnavailable =>
      'Не удалось проверить сохранённую сессию';

  @override
  String get authSessionStorageUnavailable =>
      'Хранилище сессии недоступно. Повторите попытку.';

  @override
  String get authUnknownDevice => 'Неизвестное устройство';

  @override
  String get applicantApplicationsTab => 'Заявки';

  @override
  String get applicantApplicationsDevelopment => 'В разработке';

  @override
  String get universityAbout => 'Об университете';

  @override
  String get universityStudyTitle => 'Знакомьтесь, это наш университет';

  @override
  String get universityStudyBody =>
      'Здесь начинается новая глава: интересные занятия, первые проекты и люди, с которыми хочется идти дальше. Присоединяйся!';

  @override
  String get universityCampusTitle => 'Место, где хочется быть';

  @override
  String get universityCampusBody =>
      'Встретиться с друзьями перед парой, обсудить идею на перемене и остаться после занятий ради своего проекта. Вот такой у нас вайб.';

  @override
  String get universityLifeTitle => 'Твои люди. Твои лучшие моменты.';

  @override
  String get universityLifeBody =>
      'Учёба — только часть истории. Знакомства, события, творчество и общие победы — здесь будет что вспомнить!';

  @override
  String get catalogAllTests => 'Все тесты';

  @override
  String get catalogLevel => 'Уровень образования';

  @override
  String get examEnt => 'Единое национальное тестирование (ЕНТ)';

  @override
  String get examComplex => 'Комплексное тестирование (КТ)';

  @override
  String get examCreative => 'Творческий экзамен';

  @override
  String get examInterview => 'Собеседование';

  @override
  String get examInternal => 'Вступительный экзамен';

  @override
  String get subjectMathematics => 'Математика';

  @override
  String get subjectInformatics => 'Информатика';

  @override
  String get subjectPhysics => 'Физика';

  @override
  String get subjectChemistry => 'Химия';

  @override
  String get subjectBiology => 'Биология';

  @override
  String get subjectGeography => 'География';

  @override
  String get subjectWorldHistory => 'Всемирная история';

  @override
  String get subjectKazakhstanHistory => 'История Казахстана';

  @override
  String get subjectLaw => 'Основы права';

  @override
  String get subjectForeignLanguage => 'Иностранный язык';

  @override
  String get subjectEnglish => 'Английский язык';

  @override
  String get subjectKazakh => 'Казахский язык';

  @override
  String get subjectRussian => 'Русский язык';

  @override
  String get subjectKazakhLiterature => 'Казахская литература';

  @override
  String get subjectRussianLiterature => 'Русская литература';

  @override
  String get catalogSearch => 'Название или код программы';

  @override
  String get catalogAll => 'Все уровни';

  @override
  String get catalogBachelor => 'Бакалавриат';

  @override
  String get catalogMaster => 'Магистратура';

  @override
  String get catalogDoctorate => 'Докторантура';

  @override
  String get catalogEmpty => 'Программы не найдены';

  @override
  String get catalogError => 'Не удалось загрузить программы';

  @override
  String get carouselError => 'Не удалось загрузить записи';

  @override
  String get applicantServerError => 'Ошибка сервера';

  @override
  String get catalogPageHint =>
      'Поиск и фильтр применяются к текущей странице.';

  @override
  String get catalogAbout => 'О программе';

  @override
  String get catalogDescription => 'Описание программы';

  @override
  String get catalogLanguage => 'Язык обучения';

  @override
  String get catalogSubjects => 'Профильные предметы';

  @override
  String get catalogExam => 'Вступительный экзамен';

  @override
  String get catalogPaid => 'Платное';

  @override
  String get catalogGrant => 'Грант';

  @override
  String get catalogScore => 'Минимальный балл';

  @override
  String get catalogPrevious => 'Назад';

  @override
  String get catalogNext => 'Далее';

  @override
  String get catalogRefresh => 'Обновить';

  @override
  String get catalogClear => 'Очистить поиск';

  @override
  String catalogCount(Object count, Object total) {
    return 'Показано: $count · Всего направлений: $total';
  }

  @override
  String catalogPage(Object page) {
    return 'Страница $page';
  }

  @override
  String get catalogConditions => 'Условия поступления';

  @override
  String get catalogNote =>
      'Минимальные баллы и условия поступления уточняйте в приёмной комиссии.';

  @override
  String get catalogTuitionNote =>
      'Стоимость для выбранного варианта программы.';

  @override
  String get catalogReset => 'Сбросить фильтры';

  @override
  String get appTitle => 'KUAM University';

  @override
  String get applicant => 'Абитуриент';

  @override
  String get applicantEntry => 'Я абитуриент';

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
  String get appStateLoading => 'Загрузка';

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
  String get authPasswordChangeRequired =>
      'Для входа в приложение сначала измените первоначальный пароль на сайте UTS.';

  @override
  String get authClientInvalid =>
      'Ошибка конфигурации приложения. Обратитесь в службу поддержки.';

  @override
  String get authMobileSignInUnavailable =>
      'Вход через мобильное приложение временно недоступен. Воспользуйтесь сайтом UTS.';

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
  String get mobileSessionsTitle => 'Активные сеансы';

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
  String get mobileSessionsCurrentDevice => 'Текущее устройство';

  @override
  String get mobileSessionsOtherDevices => 'Другие устройства';

  @override
  String mobileSessionsLastActivity(String date) {
    return 'Последняя активность: $date';
  }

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
  String get attendanceLessonStatus => 'Статус посещения';

  @override
  String get attendanceEntryNotYet => 'Отметка по коду и QR ещё не открыта';

  @override
  String get attendanceEntryClosed => 'Время отметки по коду и QR истекло';

  @override
  String get attendanceEntryOff => 'Отметка по коду и QR отключена';

  @override
  String get attendanceEntryUnavailable => 'Отметка по коду и QR недоступна';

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
      'Управление подключёнными устройствами';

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
  String get attendanceExcusedCount => 'По уважительной причине';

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
  String get studentUiRetry => 'Повторить';

  @override
  String get studentUiCancel => 'Отмена';

  @override
  String get studentUiSave => 'Сохранить';

  @override
  String get studentUiClose => 'Закрыть';

  @override
  String get appExitTitle => 'Закрыть приложение?';

  @override
  String get appExitDescription => 'Вы уверены, что хотите закрыть приложение?';

  @override
  String get studentUiEdit => 'Редактировать';

  @override
  String get studentUiShow => 'Показать';

  @override
  String get studentUiHide => 'Скрыть';

  @override
  String get studentUiDelete => 'Удалить';

  @override
  String get studentUiSend => 'Отправить';

  @override
  String get studentUiUnspecified => 'Не указано';

  @override
  String get studentUiNotSpecified => 'не указано';

  @override
  String get studentUiNotSpecifiedMasculine => 'не указан';

  @override
  String get studentUiNotFilled => 'не заполнено';

  @override
  String get studentUiNotAssigned => 'не назначена';

  @override
  String get studentUiPersonalData => 'Личные данные';

  @override
  String get studentUiPersonalSummary =>
      'ИИН, дата рождения, гражданство и др.';

  @override
  String get studentUiContacts => 'Контакты';

  @override
  String get studentUiContactsSummary => 'Телефон, почта и доп. контакты';

  @override
  String get studentUiIdentityDocument => 'Документ, удостоверяющий личность';

  @override
  String get studentUiIdentitySummary => 'Номер, серия, кем и когда выдан';

  @override
  String get studentUiStudy => 'Учёба';

  @override
  String get studentUiStudySummary =>
      'Программа, форма обучения, год поступления';

  @override
  String get studentUiEditUsername => 'Изменить логин';

  @override
  String get studentUiUsername => 'Логин';

  @override
  String get studentUiPhone => 'Телефон';

  @override
  String get studentUiFullName => 'ФИО';

  @override
  String get studentUiIin => 'ИИН';

  @override
  String get studentUiNumber => 'номер';

  @override
  String get studentUiReportError => 'Сообщить об ошибке';

  @override
  String get studentUiLatinNames => 'Имя латиницей, как в документе';

  @override
  String get studentUiLastName => 'Фамилия';

  @override
  String get studentUiFirstName => 'Имя';

  @override
  String get studentUiMiddleName => 'Отчество';

  @override
  String get studentUiLatinNameHint =>
      'Латинские буквы, как в документе. Пустое поле уберёт значение.';

  @override
  String get studentUiLatinHint =>
      'Латинские буквы. Пустое поле уберёт значение.';

  @override
  String get studentUiPreviousNames => 'Прежние имя и фамилия';

  @override
  String get studentUiPreviousLastName => 'Прежняя фамилия';

  @override
  String get studentUiPreviousFirstName => 'Прежнее имя';

  @override
  String get studentUiPreviousMiddleName => 'Прежнее отчество';

  @override
  String get studentUiBasic => 'Основное';

  @override
  String get studentUiBirthDate => 'Дата рождения';

  @override
  String get studentUiSex => 'Пол';

  @override
  String get studentUiNationality => 'Национальность';

  @override
  String get studentUiCitizenship => 'Гражданство';

  @override
  String get studentUiMaritalStatus => 'Семейное положение';

  @override
  String get studentUiArrivalBirthplace => 'Приезд и место рождения';

  @override
  String get studentUiArrivalFrom => 'Откуда прибыл(а)';

  @override
  String get studentUiArrivalCountry => 'Страна приезда';

  @override
  String get studentUiArrivalRegion => 'Регион приезда';

  @override
  String get studentUiBirthplace => 'Место рождения';

  @override
  String get studentUiBornAbroad => 'Родился(ась) за рубежом';

  @override
  String get studentUiRegistration => 'Прописка';

  @override
  String get studentUiLocality => 'Населённый пункт';

  @override
  String get studentUiAddress => 'Адрес';

  @override
  String get studentUiLatinOnly => 'Только латинские буквы';

  @override
  String get studentUiClearValueHint => 'Пустое поле уберёт значение.';

  @override
  String get studentUiNoReferenceValues => 'В справочнике нет значений.';

  @override
  String get studentUiReferenceLoadFailed => 'Не удалось загрузить справочник.';

  @override
  String get studentUiDocumentNumber => 'Номер документа';

  @override
  String get studentUiNumberEmptyHint =>
      'Пустое поле оставит номер не указанным.';

  @override
  String get studentUiDeleteNumber => 'Удалить номер';

  @override
  String get studentUiCardNotLoaded => 'Анкета ещё не загружена.';

  @override
  String get studentUiDocument => 'Документ';

  @override
  String get studentUiDocumentUnavailable =>
      'Документ сейчас недоступен: на сервере не настроен ключ данных.';

  @override
  String get studentUiDocumentKind => 'Вид документа';

  @override
  String get studentUiSeries => 'Серия';

  @override
  String get studentUiIssueDate => 'Дата выдачи';

  @override
  String get studentUiValidUntil => 'Действует до';

  @override
  String get studentUiIssuer => 'Кем выдан';

  @override
  String get studentUiOtherIssuer => 'Кем выдан, если нет в списке';

  @override
  String get studentUiPrimaryContacts => 'Основные контакты';

  @override
  String get studentUiEmail => 'Электронная почта';

  @override
  String get studentUiAdditionalEmail => 'Дополнительная почта';

  @override
  String get studentUiAdditionalPhone => 'Дополнительный телефон';

  @override
  String get studentUiAdditionalPhoneHint =>
      'Например, +7XXXXXXXXXX. Пустое поле уберёт номер.';

  @override
  String get studentUiHomePhone => 'Домашний телефон';

  @override
  String get studentUiResidence => 'Место проживания';

  @override
  String get studentUiSocialNetworks => 'Социальные сети';

  @override
  String get studentUiSocialHint =>
      'Ник или ссылка. Пустое поле уберёт значение.';

  @override
  String get studentUiContactPersons => 'Дополнительные контактные лица';

  @override
  String get studentUiNoContactPersons => 'Контактные лица пока не добавлены';

  @override
  String get studentUiContactLimit => 'Уже добавлено 8 контактных лиц.';

  @override
  String get studentUiAddContactPerson => 'Добавить контактное лицо';

  @override
  String get studentUiGrant => 'Грант';

  @override
  String get studentUiPaid => 'Платное обучение';

  @override
  String get studentUiProgram => 'Образовательная программа';

  @override
  String get studentUiProgramCode => 'Код программы';

  @override
  String get studentUiProgramGroup => 'Группа образовательных программ';

  @override
  String get studentUiDegree => 'Академическая степень';

  @override
  String get studentUiGroup => 'Группа';

  @override
  String get studentUiCourseYear => 'Курс';

  @override
  String get studentUiLanguageOfInstruction => 'Язык обучения';

  @override
  String get studentUiStudyMode => 'Форма обучения';

  @override
  String get studentUiFunding => 'Форма оплаты';

  @override
  String get studentUiAdmissionDate => 'Дата поступления';

  @override
  String get studentUiAdmissionYear => 'Учебный год поступления';

  @override
  String get studentUiDormitory => 'Общежитие';

  @override
  String get studentUiEditDormitory => 'Указать про общежитие';

  @override
  String get studentUiCardLoadFailed => 'Не удалось загрузить анкету.';

  @override
  String get studentUiYourNotes => 'Ваши обращения';

  @override
  String get studentUiWaitingReply => 'Ждёт ответа учебного отдела';

  @override
  String get studentUiClosedNoReply => 'Закрыто без ответа';

  @override
  String get studentUiRevealFailed => 'Не удалось показать значение.';

  @override
  String get studentUiDescribeError => 'Опишите ошибку: минимум 5 символов.';

  @override
  String get studentUiMaxNoteLength => 'Не больше 1000 символов.';

  @override
  String get studentUiNoteSent => 'Обращение отправлено в учебный отдел.';

  @override
  String get studentUiNoteHint =>
      'Опишите, какое поле указано неверно. Обращение получит учебный отдел.';

  @override
  String get studentUiNoteExample =>
      'Например: неверная дата рождения или фамилия';

  @override
  String get studentUiDormitoryQuestion => 'Нужно ли вам место в общежитии?';

  @override
  String get studentUiNeeded => 'Нуждаюсь';

  @override
  String get studentUiNotNeeded => 'Не нуждаюсь';

  @override
  String get studentUiUsernameHint =>
      'Минимум 4 символа: латинские буквы, цифры, точка, _ или -';

  @override
  String get studentUiUsernameShort => 'Минимум 4 символа';

  @override
  String get studentUiUsernameInvalid => 'Только латиница, цифры и . _ -';

  @override
  String get studentUiUsernameTaken => 'Этот логин уже занят';

  @override
  String get studentUiTimeout => 'Сервер не ответил вовремя';

  @override
  String get studentUiConnection => 'Нет соединения с сервером';

  @override
  String get studentUiSaveUsernameFailed => 'Не удалось сохранить логин';

  @override
  String get studentUiInvalidEmail => 'Некорректный адрес почты';

  @override
  String get studentUiContactChanged =>
      'Это контактное лицо уже изменено. Откройте список ещё раз.';

  @override
  String get studentUiEditPhone => 'Изменить телефон';

  @override
  String get studentUiPhoneFormat => 'Формат: +7XXXXXXXXXX';

  @override
  String get studentUiPhoneNumber => 'Номер телефона';

  @override
  String get studentUiEnterPhone => 'Введите номер в формате +7XXXXXXXXXX';

  @override
  String get studentUiInvalidPhone => 'Некорректный номер телефона';

  @override
  String get studentUiSavePhoneFailed => 'Не удалось сохранить телефон';

  @override
  String get studentUiEnterFullName => 'Укажите ФИО';

  @override
  String get studentUiContactPerson => 'Контактное лицо';

  @override
  String get studentUiNewContactPerson => 'Новое контактное лицо';

  @override
  String get studentUiContactPersonHint =>
      'Кем приходится, ФИО и как связаться. Остальные контакты не меняются.';

  @override
  String get studentUiRelationship => 'Кем приходится';

  @override
  String get studentUiContactMethod => 'Телефон или другой способ связи';

  @override
  String get studentUiOptionalChoiceHint =>
      'Можно оставить «Не указано», чтобы убрать значение.';

  @override
  String get studentUiDateClearHint =>
      'Дату можно убрать: поле останется пустым.';

  @override
  String get studentUiChooseDate => 'Выбрать дату';

  @override
  String get studentUiRemoveDate => 'Убрать дату';

  @override
  String get studentUiIinLength => 'ИИН — 12 цифр';

  @override
  String get studentUiIinEmptyHint =>
      '12 цифр. Пустое поле оставит ИИН не указанным.';

  @override
  String get studentUiDeleteIin => 'Удалить ИИН';

  @override
  String get studentUiLocal => 'Местный (из этого города)';

  @override
  String get studentUiCame => 'Приехал(а) из другого города';

  @override
  String get studentUiYesAbroad => 'Да, за рубежом';

  @override
  String get studentUiNo => 'Нет';

  @override
  String get studentUiPersonalUnavailable =>
      'Личные данные сейчас недоступны: на сервере не настроен ключ данных. Значения не показаны.';

  @override
  String get studentUiPersonalVerified =>
      'Учебный отдел утвердил эти данные. Самостоятельно их уже не изменить. Ошибку можно сообщить кнопкой ниже.';

  @override
  String get studentUiPersonalLocked => 'Сейчас изменить личные данные нельзя.';

  @override
  String get studentUiPersonalWaiting =>
      'Обязательные поля заполнены. Анкета ждёт утверждения учебным отделом. До проверки каждое поле ещё можно исправить отдельно.';

  @override
  String get studentUiPersonalIntro =>
      'Эти данные заполняете вы, каждое поле своим окном. Когда будут фамилия и имя латиницей, ИИН, дата рождения, пол, национальность и гражданство, анкета уйдёт на утверждение учебному отделу.';

  @override
  String get studentUiMale => 'Мужской';

  @override
  String get studentUiFemale => 'Женский';

  @override
  String get studentUiSingle => 'Не женат / не замужем';

  @override
  String get studentUiMarried => 'Женат / замужем';

  @override
  String get studentUiDivorced => 'Разведён / разведена';

  @override
  String get studentUiWidowed => 'Вдовец / вдова';

  @override
  String get studentUiIdentityCard => 'Удостоверение личности';

  @override
  String get studentUiPassport => 'Паспорт';

  @override
  String get studentUiResidencePermit => 'Вид на жительство';

  @override
  String get studentUiBirthCertificate => 'Свидетельство о рождении';

  @override
  String get studentUiOtherDocument => 'Другой документ';

  @override
  String get studentUiMother => 'Мама';

  @override
  String get studentUiFather => 'Папа';

  @override
  String get studentUiGuardian => 'Опекун';

  @override
  String get studentUiSpouse => 'Супруг(а)';

  @override
  String get studentUiRelative => 'Родственник';

  @override
  String get studentUiOther => 'Другое';

  @override
  String get studentUiPlaceProvided => 'Место предоставлено';

  @override
  String get studentUiKazakh => 'Казахский';

  @override
  String get studentUiRussian => 'Русский';

  @override
  String get studentUiEnglish => 'Английский';

  @override
  String get studentUiEmptyRecord => 'Не заполнено';

  @override
  String get studentUiIncompleteRecord => 'Заполнено частично';

  @override
  String get studentUiWaitingRecord => 'Ждёт утверждения учебным отделом';

  @override
  String get studentUiVerifiedRecord => 'Проверено учебным отделом';

  @override
  String get studentUiSyllabusModule => 'УМКД';

  @override
  String get studentUiSyllabiSubtitle => 'Силлабусы дисциплин';

  @override
  String get studentUiSyllabiLoadFailed => 'Не удалось загрузить силлабусы';

  @override
  String get studentUiNoSyllabi => 'Силлабусы не найдены';

  @override
  String get studentUiSubject => 'Дисциплина';

  @override
  String get studentUiSyllabusNotCreated =>
      'Силлабус для этой дисциплины ещё не создан';

  @override
  String get studentUiChooseEnrollment => 'Выберите тип зачисления';

  @override
  String get studentUiGeneralInfo => 'Общие сведения';

  @override
  String get studentUiCurriculumExtract => 'Выписка из учебного плана';

  @override
  String get studentUiTeachers => 'Преподаватели';

  @override
  String get studentUiTeacher => 'Преподаватель';

  @override
  String get studentUiSyllabusAuthor => 'Автор силлабуса';

  @override
  String get studentUiLearningOutcomes => 'Результаты обучения';

  @override
  String get studentUiLearningOutcome => 'Результат обучения';

  @override
  String get studentUiAssessment => 'Оценивание';

  @override
  String get studentUiLiterature => 'Литература';

  @override
  String get studentUiExtraInfo => 'Дополнительные сведения';

  @override
  String get studentUiTopicPlan => 'Тематический план';

  @override
  String get studentUiSyllabusHeading => 'СИЛЛАБУС';

  @override
  String get studentUiCredits => 'Кредиты';

  @override
  String get studentUiDeliveryFormat => 'Формат обучения';

  @override
  String get studentUiStatus => 'Статус';

  @override
  String get studentUiVersion => 'Версия';

  @override
  String get studentUiPrerequisites => 'Пререквизиты';

  @override
  String get studentUiPostrequisites => 'Постреквизиты';

  @override
  String get studentUiCourseAim => 'Цель и задачи дисциплины';

  @override
  String get studentUiCourseDescription => 'Описание дисциплины';

  @override
  String get studentUiCompetencies => 'Компетенции';

  @override
  String get studentUiAssessmentMethods => 'Методы оценивания';

  @override
  String get studentUiResearchTasks => 'Задания по исследовательским навыкам';

  @override
  String get studentUiTeachingApproaches => 'Методы и подходы к обучению';

  @override
  String get studentUiSpecialNeeds =>
      'Поддержка обучающихся с особыми потребностями';

  @override
  String get studentUiCoursePolicy => 'Политика курса';

  @override
  String get studentUiExtract => 'Выписка';

  @override
  String get studentUiLectures => 'Лекции';

  @override
  String get studentUiPractice => 'Практика';

  @override
  String get studentUiLabs => 'Лабораторные';

  @override
  String get studentUiLabAbbreviation => 'Лаб.';

  @override
  String get studentUiIndependentWithTeacher => 'СРОП';

  @override
  String get studentUiIndependentStudy => 'СРО';

  @override
  String get studentUiHourLectures => 'Лекции';

  @override
  String get studentUiHourPractice => 'Практика';

  @override
  String get studentUiHourLabs => 'Лаб.';

  @override
  String get studentUiHourSrop => 'СРОП';

  @override
  String get studentUiHourSro => 'СРО';

  @override
  String get studentUiTotalHours => 'Всего часов';

  @override
  String get studentUiMaxPoints => 'Макс. баллы';

  @override
  String get studentUiPracticalClasses => 'Практические занятия';

  @override
  String get studentUiLaboratoryClasses => 'Лабораторные занятия';

  @override
  String get studentUiIndependentWork => 'Самостоятельная работа (СРО)';

  @override
  String get studentUiTeacherGuidedWork => 'Работа с преподавателем (СРОП)';

  @override
  String get studentUiOtherClasses => 'Другие занятия';

  @override
  String get studentUiTeachingMethod => 'Метод обучения';

  @override
  String get studentUiDeadline => 'Срок';

  @override
  String get studentUiSubmissionFormat => 'Форма сдачи';

  @override
  String get studentUiHours => 'Часы';

  @override
  String get studentUiUntitledTopic => 'Тема без названия';

  @override
  String get studentUiResource => 'Ресурс';

  @override
  String get studentUiTopicMaterial => 'Материал к теме';

  @override
  String get studentUiOpenMaterial => 'Открыть материал';

  @override
  String get studentUiLinkFailed => 'Не удалось открыть ссылку';

  @override
  String get studentUiSyllabusExpired =>
      'Сессия истекла. Войдите в приложение заново.';

  @override
  String get studentUiSyllabusForbidden => 'Нет доступа к этому силлабусу.';

  @override
  String get studentUiSyllabusNotFound =>
      'Силлабус не найден. Возможно, он был удалён или перемещён.';

  @override
  String get studentUiServerUnavailable =>
      'Сервер временно недоступен. Попробуйте позже.';

  @override
  String get studentUiRequestRejected => 'Сервер не смог выполнить запрос.';

  @override
  String get studentUiNoInternet =>
      'Нет соединения с сервером. Проверьте интернет.';

  @override
  String get studentUiRequestTimeout =>
      'Сервер не ответил вовремя. Повторите попытку.';

  @override
  String get studentUiRequestCancelled =>
      'Запрос был отменён. Повторите попытку.';

  @override
  String get studentUiInvalidResponse => 'Сервер вернул некорректные данные.';

  @override
  String get studentUiSyllabusLoadFailed => 'Не удалось загрузить силлабус.';

  @override
  String get studentUiSectionEmpty => 'В этом разделе пока нет данных';

  @override
  String get studentUiInPerson => 'Очно';

  @override
  String get studentUiRemote => 'Дистанционно';

  @override
  String get studentUiBlended => 'Смешанный';

  @override
  String get studentUiDraft => 'Черновик';

  @override
  String get studentUiUnderReview => 'На проверке';

  @override
  String get studentUiApproved => 'Утверждён';

  @override
  String get studentUiReturned => 'Возвращён';

  @override
  String get studentUiArchived => 'В архиве';

  @override
  String get studentUiRequiredReading => 'Основная литература';

  @override
  String get studentUiFurtherReading => 'Дополнительная литература';

  @override
  String get studentUiElectronicResource => 'Электронный ресурс';

  @override
  String get studentUiStudyMaterial => 'Учебный материал';

  @override
  String get studentUiLessonMaterial => 'Материал занятия';

  @override
  String get studentUiDemoMaterial => 'ДЕМО МАТЕРИАЛ';

  @override
  String get studentUiAboutMaterial => 'О материале';

  @override
  String get studentUiDemoMaterialDescription =>
      'Это пример оформления учебного материала. Здесь появятся конспект, материалы преподавателя и ссылки из силлабуса. Сейчас содержание заполнено демонстрационным текстом.';

  @override
  String get studentUiLessonGoals => 'Цели занятия';

  @override
  String get studentUiGoalConcepts =>
      'Разобраться в основных понятиях и терминах темы.';

  @override
  String get studentUiGoalPractice =>
      'Увидеть, как теория применяется в учебной и практической работе.';

  @override
  String get studentUiGoalDiscussion =>
      'Подготовиться к обсуждению и проверочным вопросам.';

  @override
  String get studentUiNotes => 'Конспект';

  @override
  String get studentUiKeyIdea => 'Ключевая идея';

  @override
  String get studentUiMaterialGuideTitle => 'Как работать с материалом';

  @override
  String get studentUiMaterialGuide =>
      'Прочитайте краткий конспект, выпишите незнакомые термины и ответьте на вопросы ниже. На занятии обсудите примеры с преподавателем и уточните спорные моменты.';

  @override
  String get studentUiFromSyllabus => 'Из силлабуса';

  @override
  String get studentUiCheckYourself => 'Проверьте себя';

  @override
  String get studentUiQuestionConcepts =>
      'Какие понятия в этой теме являются основными?';

  @override
  String get studentUiQuestionExample =>
      'Как объяснить идею темы на собственном примере?';

  @override
  String get studentUiQuestionFurther =>
      'Какие вопросы требуют дополнительного изучения?';

  @override
  String get studentUiAssignment => 'Задание';

  @override
  String get studentUiDemoAssignment =>
      'Составьте краткий план темы и запишите три главных вывода. Подготовьте один пример для обсуждения на занятии.';

  @override
  String get studentUiCurriculum => 'Индивидуальный учебный план';

  @override
  String get studentUiCurriculumShort => 'ИУП';

  @override
  String get studentUiCurriculumLoadFailed =>
      'Не удалось загрузить индивидуальный учебный план';

  @override
  String get studentUiCurriculumEmpty =>
      'В индивидуальном учебном плане нет дисциплин';

  @override
  String get studentUiSemesterEmpty => 'Дисциплин нет';

  @override
  String get studentUiSemesterUnspecified => 'Семестр не указан';

  @override
  String get studentUiCurrentSemester => 'Текущий семестр';

  @override
  String get studentUiSyllabusNotApproved =>
      'Силлабус для этой дисциплины ещё не утверждён';

  @override
  String get studentUiChooseSyllabus => 'Выберите силлабус';

  @override
  String get studentUiOpenCurriculumSyllabus => 'Открыть силлабус';

  @override
  String get studentUiNavigation => 'Основная навигация';

  @override
  String get studentUiStudentEntry => 'Вход в личный кабинет';

  @override
  String get studentUiLessonTypeUnknown => 'Тип не указан';

  @override
  String get studentUiLecture => 'Лекция';

  @override
  String get studentUiLaboratory => 'Лабораторная';

  @override
  String get studentUiSeminar => 'Семинар';

  @override
  String get studentUiTorchOff => 'Выключить фонарик';

  @override
  String get studentUiTorchOn => 'Включить фонарик';

  @override
  String get studentUiPointCamera => 'Наведите камеру на QR-код в рамке';

  @override
  String get studentUiReferencesPartial => 'Часть названий временно недоступна';

  @override
  String get studentUiWeekDatesMissing => 'Даты недели недоступны';

  @override
  String get studentUiIncompleteGrid =>
      'Сервер вернул неполную календарную сетку.';

  @override
  String get studentUiEmptyDayUnconfirmed =>
      'Не удалось подтвердить пустой день';

  @override
  String get studentUiInvalidScheduleData =>
      'Часть расписания содержит некорректные данные о датах или группах.';

  @override
  String get studentUiDayFree => 'На выбранный день расписание свободно.';

  @override
  String get studentUiScheduleForbidden => 'Нет доступа к расписанию';

  @override
  String get studentUiWeekUnavailable => 'Недоступная учебная неделя';

  @override
  String get studentUiScheduleLoadFailed => 'Не удалось загрузить расписание';

  @override
  String get studentUiScheduleHttpForbidden => 'Сервер отклонил доступ (403).';

  @override
  String get studentUiScheduleHttpInvalid =>
      'Сервер отклонил параметры запроса (400).';

  @override
  String get studentUiCheckConnectionRetry =>
      'Проверьте подключение и повторите попытку.';

  @override
  String get studentUiLessonCancelled => 'Отменено';

  @override
  String get studentUiLessonMoved => 'Перенесено';

  @override
  String get studentUiSubjectLoading => 'Название загружается…';

  @override
  String get studentUiSubjectReferencesUnavailable =>
      'Справочник дисциплин недоступен';

  @override
  String get studentUiSubjectNameMissing => 'Название дисциплины не найдено';

  @override
  String get studentUiRoomUnassigned => 'Аудитория не назначена';

  @override
  String get studentUiRoomLoading => 'Аудитория загружается…';

  @override
  String get studentUiRoomReferencesUnavailable =>
      'Справочник аудиторий недоступен';

  @override
  String get studentUiRoomMissing => 'Номер аудитории не найден';

  @override
  String get studentUiTeacherUnassigned => 'Преподаватель не назначен';

  @override
  String get studentUiTeacherLoading => 'Преподаватель загружается…';

  @override
  String get studentUiTeacherReferencesUnavailable =>
      'Справочник преподавателей недоступен';

  @override
  String get studentUiTeacherMissing => 'Имя преподавателя не найдено';

  @override
  String get studentUiGroupLoading => 'Название группы загружается…';

  @override
  String get studentUiGroupReferencesUnavailable =>
      'Справочник групп недоступен';

  @override
  String get studentUiGroupMissing => 'Название группы не найдено';

  @override
  String get studentUiStudyGroup => 'Учебная группа';

  @override
  String get studentUiAllSubgroups => ' · Все активные подгруппы';

  @override
  String get studentUiSubgroup => ' · Подгруппа';

  @override
  String get studentUiDateTime => 'Дата и время';

  @override
  String get studentUiRoom => 'Аудитория';

  @override
  String get studentUiStudyGroups => 'Учебные группы';

  @override
  String get studentUiGroupsUnspecified => 'Группы не указаны';

  @override
  String get studentUiSyllabusSearching => 'Ищем силлабус дисциплины…';

  @override
  String get studentUiMaterialsLoadFailed => 'Не удалось загрузить УМКД';

  @override
  String get studentUiSubjectSyllabusMissing =>
      'Для этой дисциплины силлабус не найден';

  @override
  String get studentUiMultipleSyllabi =>
      'Несколько вариантов. Выберите тип зачисления';

  @override
  String get studentUiOpenSubjectSyllabus => 'Открыть силлабус дисциплины';

  @override
  String get studentUiLoginInvalidRequest => 'Проверьте введённые данные.';

  @override
  String get studentUiLoginInvalidCredentials => 'Неверный логин или пароль.';

  @override
  String get studentUiLoginForbidden => 'Недостаточно прав для входа.';

  @override
  String get studentUiLoginUnavailable => 'Сервис авторизации недоступен.';

  @override
  String get studentUiLoginRateLimited =>
      'Слишком много попыток. Повторите вход немного позже.';

  @override
  String get studentUiLoginServer =>
      'Сервер временно недоступен. Повторите позже.';

  @override
  String get studentUiLoginTimeout =>
      'Сервер не ответил вовремя. Проверьте сеть.';

  @override
  String get studentUiLoginConnection => 'Нет подключения к серверу UTS.';

  @override
  String get studentUiLoginTls =>
      'Не удалось установить защищённое соединение.';

  @override
  String get studentUiLoginInvalidResponse =>
      'Сервер вернул неподдерживаемый ответ.';

  @override
  String get studentUiLoginStudentOnly =>
      'Этот раздел доступен только студенческим учётным записям.';

  @override
  String get studentUiLoginFailed =>
      'Не удалось выполнить вход. Повторите попытку.';

  @override
  String get studentUiLoginTitle => 'Вход в UTS';

  @override
  String get studentUiStudentAccount => 'Студенческий кабинет';

  @override
  String get studentUiLoginDescription =>
      'Используйте действующую учётную запись UTS.';

  @override
  String get studentUiEnterUsername => 'Введите логин';

  @override
  String get studentUiPassword => 'Пароль';

  @override
  String get studentUiShowPassword => 'Показать пароль';

  @override
  String get studentUiHidePassword => 'Скрыть пароль';

  @override
  String get studentUiEnterPassword => 'Введите пароль';

  @override
  String get studentUiSignIn => 'Войти';

  @override
  String get studentUiRetrySessionCheck => 'Повторить проверку сессии';

  @override
  String get studentUiLatinLastName => 'фамилия латиницей';

  @override
  String get studentUiLatinFirstName => 'имя латиницей';

  @override
  String get studentUiLatinMiddleName => 'отчество латиницей';

  @override
  String get studentUiPreviousLastNameField => 'прежняя фамилия';

  @override
  String get studentUiPreviousFirstNameField => 'прежнее имя';

  @override
  String get studentUiPreviousMiddleNameField => 'прежнее отчество';

  @override
  String get studentUiBirthDateField => 'дата рождения';

  @override
  String get studentUiSexField => 'пол';

  @override
  String get studentUiNationalityField => 'национальность';

  @override
  String get studentUiCitizenshipField => 'гражданство';

  @override
  String get studentUiMaritalStatusField => 'семейное положение';

  @override
  String get studentUiArrivalCountryField => 'страна приезда';

  @override
  String get studentUiArrivalRegionField => 'регион приезда';

  @override
  String get studentUiBirthplaceField => 'место рождения';

  @override
  String get studentUiRegisteredLocality => 'населённый пункт прописки';

  @override
  String get studentUiRegisteredAddress => 'адрес прописки';

  @override
  String get studentUiDocumentKindField => 'вид документа';

  @override
  String get studentUiDocumentNumberField => 'номер документа';

  @override
  String get studentUiSeriesField => 'серия';

  @override
  String get studentUiIssueDateField => 'дата выдачи';

  @override
  String get studentUiValidityField => 'срок действия';

  @override
  String get studentUiIssuerField => 'кем выдан';

  @override
  String get studentUiEmailField => 'электронная почта';

  @override
  String get studentUiOtherEmailField => 'доп. почта';

  @override
  String get studentUiOtherPhoneField => 'доп. телефон';

  @override
  String get studentUiHomePhoneField => 'домашний телефон';

  @override
  String get studentUiResidentialLocality => 'населённый пункт проживания';

  @override
  String get studentUiResidentialAddress => 'адрес проживания';

  @override
  String get studentUiContactPersonsField => 'контактные лица';

  @override
  String get studentUiDormitoryField => 'общежитие';

  @override
  String studentUiApprovalMissing(String intro, String fields) {
    return '$intro Сейчас не хватает: $fields.';
  }

  @override
  String studentUiExistingNumber(String value) {
    return 'Сейчас указан $value. Пустое поле его не меняет.';
  }

  @override
  String studentUiGrantType(String value) {
    return 'Грант: $value';
  }

  @override
  String studentUiVerifiedOn(String date) {
    return 'Утверждено $date';
  }

  @override
  String studentUiReply(String text) {
    return 'Ответ: $text';
  }

  @override
  String studentUiMaxContacts(int count) {
    return 'Не больше $count контактных лиц.';
  }

  @override
  String get studentUiInvalidIin =>
      'Некорректный ИИН. Проверьте введённые цифры.';

  @override
  String get studentUiIinMismatch =>
      'ИИН не соответствует дате рождения или полу. Проверьте эти данные.';

  @override
  String get studentUiIinTaken =>
      'Этот ИИН уже указан в другой проверенной анкете.';

  @override
  String get studentUiCheckFields => 'Проверьте заполнение полей.';

  @override
  String get studentUiTooManyNotes =>
      'Уже отправлено три обращения. Дождитесь ответа учебного отдела.';

  @override
  String get studentUiActionForbidden =>
      'Недостаточно прав для этого действия.';

  @override
  String get studentUiSaveFailed => 'Не удалось сохранить. Попробуйте ещё раз.';

  @override
  String studentUiInvalidFields(String fields) {
    return 'Проверьте поля: $fields.';
  }

  @override
  String studentUiCreditCount(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString кредита',
      many: '$countString кредитов',
      few: '$countString кредита',
      one: '$countString кредит',
    );
    return '$_temp0';
  }

  @override
  String studentUiSectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count раздела',
      many: '$count разделов',
      few: '$count раздела',
      one: '$count раздел',
    );
    return '$_temp0';
  }

  @override
  String studentUiDisciplineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дисциплины',
      many: '$count дисциплин',
      few: '$count дисциплины',
      one: '$count дисциплина',
    );
    return '$_temp0';
  }

  @override
  String studentUiSemesterNumber(String number) {
    return '$number семестр';
  }

  @override
  String studentUiCreditValue(String value) {
    return 'Кредиты: $value';
  }

  @override
  String get studentUiWeekLoadFailed =>
      'Не удалось загрузить неделю. Проверьте подключение.';

  @override
  String studentUiWeekHttpFailed(int status) {
    return 'Не удалось загрузить неделю (HTTP $status)';
  }

  @override
  String studentUiSemesterHeader(String value) {
    return 'Семестры: $value';
  }

  @override
  String studentUiVersionValue(String value) {
    return 'Версия $value';
  }

  @override
  String studentUiYearNumber(String value) {
    return '$value курс';
  }

  @override
  String studentUiAssessmentForm(String value) {
    return 'Форма контроля: $value';
  }

  @override
  String studentUiWeekRange(String from, String to) {
    return 'Недели $from–$to';
  }

  @override
  String studentUiWeekNumber(String value) {
    return '$value-я неделя';
  }

  @override
  String studentUiHourValue(String value) {
    return '$value ч.';
  }

  @override
  String studentUiSemesterCredits(String semester, String credits) {
    return '$semester · $credits';
  }

  @override
  String studentUiVariant(String number) {
    return 'Вариант $number';
  }

  @override
  String studentUiTopicOverview(String title) {
    return 'Тема «$title» рассматривается через основные определения, примеры и последовательность работы. Сначала изучите понятия, затем сопоставьте подходы и сформулируйте собственный вывод.';
  }

  @override
  String studentUiDeadlineValue(String value) {
    return 'Срок: $value';
  }

  @override
  String studentUiSyllabusNumber(String number) {
    return 'Силлабус $number';
  }

  @override
  String get studentUiToday => 'Сегодня';

  @override
  String get studentUiTomorrow => 'Завтра';

  @override
  String studentUiLessonSlot(String number) {
    return 'Пара №$number';
  }

  @override
  String get studentUiCurriculumSubtitle => 'Дисциплины и часы';

  @override
  String get acTitle => 'Академический календарь';

  @override
  String get acSubtitle => 'Периоды и важные даты';

  @override
  String get acToday => 'Сегодня';

  @override
  String acStartsIn(String days) {
    return 'До начала — $days';
  }

  @override
  String get acMonth => 'Месяц';

  @override
  String get acYear => 'Год';

  @override
  String get acList => 'Список';

  @override
  String get acCalendar => 'Календарь';

  @override
  String get acNoYears => 'Учебные годы недоступны';

  @override
  String acUnnamedYear(String number) {
    return 'Название года недоступно ($number)';
  }

  @override
  String get acEmpty => 'Опубликованный календарь пока не содержит периодов';

  @override
  String get acNoEvents => 'На эту дату нет периодов и исключений';

  @override
  String get acNoCurrent => 'Текущих и предстоящих периодов нет';

  @override
  String get acCurrent => 'Сейчас';

  @override
  String get acUpcoming => 'Предстоящие';

  @override
  String get acPast => 'Завершённые';

  @override
  String acDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String acRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'До окончания — $count дня',
      many: 'До окончания — $count дней',
      few: 'До окончания — $count дня',
      one: 'До окончания — $count день',
    );
    return '$_temp0';
  }

  @override
  String acWeek(String number) {
    return 'Учебная неделя: $number';
  }

  @override
  String acSemester(String number) {
    return 'Семестр $number';
  }

  @override
  String get acNoTerm => 'Без семестра';

  @override
  String get acAllTypes => 'Все типы';

  @override
  String get acAllTerms => 'Все семестры';

  @override
  String acUnknownType(String id) {
    return 'Неизвестный тип ($id)';
  }

  @override
  String get acInactive => 'Неактивен';

  @override
  String get acExceptions => 'Исключения';

  @override
  String get acException => 'Исключение в учебном календаре';

  @override
  String acVersion(String number) {
    return 'Версия $number';
  }

  @override
  String get acTypesError => 'Не удалось загрузить справочник типов периодов';

  @override
  String get acInvalidRequest => 'Не удалось запросить выбранный учебный год';

  @override
  String get acUnauthorized => 'Сессия завершена. Войдите снова';

  @override
  String get acUnavailable => 'Календарь недоступен мобильному приложению';

  @override
  String get acUnassigned =>
      'На этот учебный год нет назначенного опубликованного календаря';

  @override
  String get acGroup =>
      'Не удалось определить учебную группу. Обратитесь в университет';

  @override
  String get acRateLimit => 'Слишком много запросов. Повторите позже';

  @override
  String get acServer => 'Временная ошибка сервера. Повторите позже';

  @override
  String get acOffline => 'Нет соединения с интернетом';

  @override
  String get acTimeout => 'Сервер не ответил вовремя';

  @override
  String get acMalformed => 'Сервер вернул некорректные данные календаря';

  @override
  String get acError => 'Не удалось загрузить календарь';

  @override
  String get acWarningMismatch => 'Даты периода и семестра различаются';

  @override
  String get acWarningInvalid =>
      'Учебные недели одного из семестров недоступны';

  @override
  String get acWarningCoverage => 'Учебные недели покрывают не весь семестр';

  @override
  String get acPreviousMonth => 'Предыдущий месяц';

  @override
  String get acNextMonth => 'Следующий месяц';

  @override
  String get acNoMatches => 'Нет периодов с выбранными фильтрами';

  @override
  String get acLoading => 'Загрузка календаря';

  @override
  String get acLegend => 'Типы периодов';

  @override
  String get acTypeFilter => 'Тип периода';

  @override
  String get acTermFilter => 'Семестр';

  @override
  String get contactsPlacesTitle => 'Наши корпуса';

  @override
  String get contactsPhonesTitle => 'Телефоны университета';

  @override
  String get contactsCall => 'Позвонить';

  @override
  String get contactsOpenMap => 'Открыть на карте';

  @override
  String get contactsOpenFailed => 'Не удалось открыть приложение';

  @override
  String get catalogShowFilters => 'Показать фильтры';

  @override
  String get catalogHideFilters => 'Скрыть фильтры';

  @override
  String get scheduleSettingsTitle => 'Настройки расписания';

  @override
  String get schedulePreviousWeek => 'Предыдущая неделя';

  @override
  String get scheduleNextWeek => 'Следующая неделя';

  @override
  String get admissionDraftHeading => 'Онлайн заявка';

  @override
  String get admissionDraftSessionNotice =>
      'Незавершённая анкета доступна, пока приложение открыто. Если полностью закрыть приложение до отправки, анкету нужно будет заполнить заново.';

  @override
  String get admissionShowLogin => 'Показать логин';

  @override
  String get admissionCopyLogin => 'Копировать логин';

  @override
  String get admissionLocalStatus => 'Статус заявки';

  @override
  String get admissionAccepted => 'Принята';

  @override
  String get admissionAwaitFeedback =>
      'Заявка принята. Ожидайте обратной связи из call-центра.';

  @override
  String get admissionDraftIntro =>
      'Выберите образовательную программу и заполните личную карточку.';

  @override
  String get admissionPersonalCard => 'Личная карточка';

  @override
  String get admissionPaidContract => 'Договор на оказание платных услуг';

  @override
  String get admissionContractUnavailable => 'Договор пока недоступен';

  @override
  String get contractUnpublished =>
      'Договор пока не опубликован приёмной комиссией';

  @override
  String get contractInvalidPdf =>
      'Не удалось прочитать PDF. Загрузите договор повторно.';

  @override
  String contractBytes(String size) {
    return '$size байт';
  }

  @override
  String get admissionDocumentDownloadError => 'Не удалось загрузить файл';

  @override
  String get admissionTemplateMissing => 'Файл отсутствует на сервере';

  @override
  String get admissionSendApplication => 'Отправить заявку';

  @override
  String get admissionDraftLocalNotice =>
      'Черновик хранится только на этом устройстве. Данные ещё не отправлены в университет.';

  @override
  String admissionDraftProgress(int completed) {
    return 'Заполнено: $completed из 16';
  }

  @override
  String admissionDraftStep(int step, int total) {
    return 'Шаг $step из $total';
  }

  @override
  String get admissionDraftSelectProgram =>
      'Выберите образовательную программу';

  @override
  String get admissionDraftProgramsError =>
      'Список программ сейчас недоступен. Личную карточку можно заполнить отдельно.';

  @override
  String get admissionDraftProgramsEmpty => 'Программы пока не опубликованы';

  @override
  String get admissionDraftMorePrograms => 'Загрузить ещё программы';

  @override
  String get admissionDraftLoadError => 'Не удалось открыть данные заявки.';

  @override
  String get admissionDraftSaveError =>
      'Не удалось сохранить данные. Попробуйте ещё раз.';

  @override
  String get admissionDraftSaved => 'Анкета сохранена';

  @override
  String get admissionApplicationsHistory => 'Моя заявка';

  @override
  String get admissionSaveToHistory => 'Сохранить в историю';

  @override
  String get admissionApplicationsHistoryEmpty =>
      'Сохранённых заявок пока нет.';

  @override
  String get admissionDraftSave => 'Сохранить анкету';

  @override
  String get admissionDraftFinish => 'Завершить';

  @override
  String get admissionDraftEdit => 'Заполнить или продолжить';

  @override
  String get admissionDraftReady => 'Карточка заполнена';

  @override
  String get admissionDraftContractHint => 'Данные для подготовки договора';

  @override
  String get admissionDraftSubmitHint => 'Проверьте готовность документов';

  @override
  String get admissionDraftContractPending =>
      'Официальный бланк договора будет добавлен позже. Сейчас можно подготовить личную карточку и выбрать программу.';

  @override
  String get admissionDraftSendingPending =>
      'Проверьте данные перед отправкой заявки в университет.';

  @override
  String get admissionLegacy =>
      'Заявка сохранена только на устройстве. Проверьте анкету, выберите программу и подтвердите отправку.';

  @override
  String get admissionSubmitted => 'Отправлена';

  @override
  String get admissionRejected => 'Отклонена';

  @override
  String get admissionRejectedBody =>
      'Заявка отклонена. Заполните анкету заново и отправьте новую заявку.';

  @override
  String get admissionRestart => 'Заполнить заново';

  @override
  String get admissionBadFields =>
      'Проверьте поля анкеты, программу и ознакомление с договором.';

  @override
  String get admissionMissing => 'Заявка с этими данными доступа не найдена.';

  @override
  String get admissionConflict =>
      'В этом году уже есть активная заявка на этот ИИН.';

  @override
  String get admissionAlreadyCreatedTitle => 'Заявка уже создана';

  @override
  String get admissionAlreadyCreatedBody =>
      'Анкета уже создана. Дождитесь ответа по ней.';

  @override
  String get admissionRate => 'Слишком много запросов. Повторите позже.';

  @override
  String get admissionUnavailable =>
      'Защищённое хранилище временно недоступно.';

  @override
  String get admissionNetwork =>
      'Не удалось получить подтверждение сервера. Повторите попытку.';

  @override
  String get admissionPending =>
      'Отправка не подтверждена. Повторите тот же запрос.';

  @override
  String get admissionUpdated => 'Обновлено';

  @override
  String get admissionDraftChecklistProgram =>
      'Образовательная программа выбрана';

  @override
  String get admissionDraftChecklistCard => 'Личная карточка заполнена';

  @override
  String get admissionDraftChecklistContract => 'Официальный бланк договора';

  @override
  String get admissionDraftNotReady => 'Ещё не готово';

  @override
  String get admissionDraftClear => 'Очистить данные';

  @override
  String get admissionDraftClearQuestion => 'Очистить данные заявки?';

  @override
  String get admissionDraftClearBody =>
      'Выбранная программа и заполненная личная карточка будут удалены.';

  @override
  String get admissionDraftCancel => 'Отмена';

  @override
  String get admissionDraftDelete => 'Удалить';

  @override
  String get admissionDraftClose => 'Закрыть';

  @override
  String get admissionDraftDiscardTitle => 'Изменения не сохранены';

  @override
  String get admissionDraftDiscardBody =>
      'Вернитесь к заполнению или закройте карточку без сохранения последних изменений.';

  @override
  String get admissionDraftContinueEditing => 'Продолжить заполнение';

  @override
  String get admissionDraftDiscard => 'Не сохранять';

  @override
  String get admissionDraftPersonalStep => 'Личные данные';

  @override
  String get admissionDraftIdentityStep => 'Удостоверение личности';

  @override
  String get admissionDraftEducationStep => 'Образование и контакты';

  @override
  String get admissionDraftParentsStep => 'Сведения о родителях';

  @override
  String get admissionDraftSocialStep => 'Социальный статус';

  @override
  String get admissionDraftLastName => 'Фамилия';

  @override
  String get admissionDraftFirstName => 'Имя';

  @override
  String get admissionDraftMiddleName => 'Отчество';

  @override
  String get admissionDraftNoMiddleName => 'Нет отчества';

  @override
  String get admissionDraftGender => 'Пол';

  @override
  String get admissionDraftMale => 'Мужской';

  @override
  String get admissionDraftFemale => 'Женский';

  @override
  String get admissionDraftBirthDate => 'Дата рождения';

  @override
  String get admissionDraftNationality => 'Национальность';

  @override
  String get admissionDraftCitizenship => 'Гражданство';

  @override
  String get admissionDraftIdentityNumber => 'Номер удостоверения личности';

  @override
  String get admissionDraftIdentityIssuer => 'Кем выдано';

  @override
  String get admissionDraftIdentityDate => 'Дата выдачи';

  @override
  String get admissionDraftIin => 'ИИН';

  @override
  String get admissionDraftInstitution => 'Какое учебное заведение окончили';

  @override
  String get admissionDraftGraduationYear => 'Год окончания';

  @override
  String get admissionDraftStudyLanguage => 'Язык обучения';

  @override
  String get admissionDraftKazakh => 'Казахский';

  @override
  String get admissionDraftRussian => 'Русский';

  @override
  String get admissionDraftEnglish => 'Английский';

  @override
  String get admissionDraftAddress => 'Адрес прописки';

  @override
  String get admissionDraftPhones => 'Контактные телефоны';

  @override
  String get admissionDraftPhonesHint =>
      'Несколько номеров укажите через запятую';

  @override
  String get admissionDraftFather => 'Отец';

  @override
  String get admissionDraftMother => 'Мать';

  @override
  String get admissionDraftParentName => 'ФИО родителя';

  @override
  String get admissionDraftParentWork => 'Место работы';

  @override
  String get admissionDraftParentAddress => 'Место жительства';

  @override
  String get admissionDraftParentUnknown => 'Нет сведений';

  @override
  String get admissionDraftSocialHint =>
      'Можно выбрать несколько подходящих категорий.';

  @override
  String get admissionDraftSocialNone =>
      'Не отношусь к перечисленным категориям';

  @override
  String get admissionDraftSocialOrphan => 'Сирота';

  @override
  String get admissionDraftSocialChildDisability => 'Инвалидность с детства';

  @override
  String get admissionDraftSocialGroup1 => 'Инвалидность I группы';

  @override
  String get admissionDraftSocialGroup2 => 'Инвалидность II группы';

  @override
  String get admissionDraftSocialLargeFamily => 'Из многодетной семьи';

  @override
  String get admissionDraftRequired => 'Заполните это поле';

  @override
  String get admissionDraftInvalidIin => 'Введите 12 цифр ИИН';

  @override
  String get admissionDraftInvalidDate => 'Проверьте дату';

  @override
  String get admissionDraftInvalidYear => 'Укажите корректный год окончания';

  @override
  String get admissionDraftInvalidPhone => 'Проверьте номера телефонов';

  @override
  String get admissionDraftChooseDate => 'Выберите дату';

  @override
  String get admissionContractPrompt => 'Ознакомьтесь с договором';

  @override
  String get admissionContractDone => 'Ознакомлен';

  @override
  String admissionFieldsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Осталось $count поля',
      many: 'Осталось $count полей',
      few: 'Осталось $count поля',
      one: 'Осталось $count поле',
    );
    return '$_temp0';
  }

  @override
  String get admissionFormFilled => 'Анкета заполнена';

  @override
  String admissionStepsLeft(int count) {
    return 'Осталось $count';
  }

  @override
  String get admissionApplicationSent => 'Заявка отправлена';

  @override
  String get notificationsTitle => 'Уведомления';

  @override
  String get notificationsEmpty => 'Уведомлений пока нет';

  @override
  String get notificationsEmptyCategory => 'В этом разделе нет уведомлений';

  @override
  String get notificationsYesterday => 'Вчера';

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
  String get notificationsSections => 'Разделы уведомлений';

  @override
  String get notificationsClearSection => 'Сбросить фильтр по разделу';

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

  @override
  String get teacherRatingTitle => 'Оценивание преподавателей';

  @override
  String get teacherRatingAction => 'Оценить преподавателя';

  @override
  String get teacherRatingEdit => 'Изменить оценку';

  @override
  String get teacherRatingNoRound => 'Нет активного раунда';

  @override
  String get teacherRatingNoAvailablePairs =>
      'Нет доступных пар для оценивания';

  @override
  String get teacherRatingAllSent => 'Все доступные оценки отправлены';

  @override
  String teacherRatingOpensOn(String date) {
    return 'Начало $date';
  }

  @override
  String teacherRatingClosesOn(String date) {
    return 'Окончание $date';
  }

  @override
  String teacherRatingProgress(String rated, String total) {
    return 'Оценено $rated из $total';
  }

  @override
  String teacherRatingAttendance(String attended, String held) {
    return 'Посещено занятий $attended из $held';
  }

  @override
  String get teacherRatingAll => 'Все';

  @override
  String get teacherRatingUnrated => 'Не оценены';

  @override
  String get teacherRatingRated => 'Оценены';

  @override
  String get teacherRatingPending => 'Оценка не выставлена';

  @override
  String get teacherRatingUnavailable => 'Оценивание недоступно.';

  @override
  String get teacherRatingNoPairs =>
      'В этом периоде нет преподавателей для оценивания.';

  @override
  String get teacherRatingNoMatches =>
      'Нет результатов для выбранного фильтра.';

  @override
  String get teacherRatingLoading => 'Загрузка оценивания';

  @override
  String get teacherRatingError =>
      'Не удалось загрузить или сохранить данные оценивания.';

  @override
  String get teacherRatingRoundEnded =>
      'Период оценивания завершён или больше недоступен.';

  @override
  String get teacherRatingCriteriaChanged =>
      'Форма оценивания изменилась. Проверьте критерии и баллы.';

  @override
  String get teacherRatingSelectionChanged =>
      'Данные для оценивания изменились. Проверьте список преподавателей.';

  @override
  String get teacherRatingCommentRequired =>
      'Добавьте комментарий к низкой оценке.';

  @override
  String get teacherRatingStudentOnly =>
      'Оценивание доступно только студентам.';

  @override
  String get teacherRatingGateway =>
      'Доступ к оцениванию преподавателей в мобильном приложении пока ограничен';

  @override
  String get teacherRatingComment => 'Комментарий';

  @override
  String get teacherRatingAllScores => 'Выберите балл для каждого критерия.';

  @override
  String get teacherRatingSaving => 'Сохранение…';

  @override
  String get teacherRatingSaved => 'Оценка сохранена.';

  @override
  String teacherRatingScore(String criterion, int score) {
    return '$criterion, балл $score';
  }

  @override
  String get notificationCategorySupport => 'Служба поддержки';

  @override
  String get supportTitle => 'Служба поддержки';

  @override
  String get supportHubApplicantSubtitle =>
      'Частые вопросы и чат с колл-центром';

  @override
  String get supportHubFaqTitle => 'Частые вопросы';

  @override
  String get supportHubFaqSubtitle => 'Ответы на популярные вопросы';

  @override
  String get supportHubChatTitle => 'Написать в поддержку';

  @override
  String get supportHubChatSubtitle => 'Ответит сотрудник колл-центра';

  @override
  String get supportHubChatSignIn =>
      'Войдите в аккаунт, чтобы написать в поддержку';

  @override
  String get supportHubChatOff => 'Чат временно недоступен';

  @override
  String get supportHubCallTitle => 'Позвонить в колл-центр';

  @override
  String supportHubHours(String hours) {
    return 'Часы работы: $hours';
  }

  @override
  String get supportHubLoadFailed => 'Не удалось загрузить данные поддержки';

  @override
  String supportUnreadSemantics(int count) {
    return 'Непрочитанных ответов: $count';
  }

  @override
  String get supportChatEmpty =>
      'Напишите нам — сотрудник ответит в рабочее время';

  @override
  String get supportChatHint => 'Сообщение…';

  @override
  String get supportChatSend => 'Отправить';

  @override
  String get supportChatSending => 'Отправляется…';

  @override
  String get supportChatFailed => 'Не отправлено';

  @override
  String get supportChatSupportLabel => 'Поддержка';

  @override
  String get supportChatAutoReply => 'Автоответ';

  @override
  String get supportChatClosedNote =>
      'Обращение завершено. Новое сообщение начнёт новое обращение.';

  @override
  String get supportChatEnd => 'Завершить обращение';

  @override
  String get supportChatEndConfirm =>
      'Завершить обращение? Вы сможете написать снова — начнётся новое.';

  @override
  String get supportChatEndYes => 'Завершить';

  @override
  String get supportCancel => 'Отмена';

  @override
  String get supportChatLoadFailed => 'Не удалось загрузить переписку';

  @override
  String get supportChatOffNote =>
      'Чат поддержки сейчас выключен. Позвоните в колл-центр.';

  @override
  String get supportChatRateLimited =>
      'Слишком часто. Подождите немного и повторите.';

  @override
  String get supportChatInvalidText =>
      'Проверьте сообщение: оно пустое или слишком длинное.';

  @override
  String get supportChatSendError =>
      'Сообщение не отправлено. Проверьте соединение и повторите.';

  @override
  String get supportChatSessionError => 'Войдите в аккаунт заново.';

  @override
  String get supportChatOlder => 'Показаны последние сообщения';

  @override
  String get updateRequiredTitle => 'Требуется обновление';

  @override
  String get updateRequiredMessage =>
      'Эта версия UTS Mobile больше не поддерживается. Обновите приложение, чтобы продолжить.';

  @override
  String get updateAvailableTitle => 'Доступно обновление';

  @override
  String get updateAvailableMessage =>
      'Доступна новая версия UTS Mobile. Обновите приложение, чтобы получить последние улучшения.';

  @override
  String get updateAction => 'Обновить';

  @override
  String get updateLater => 'Позже';

  @override
  String get updateOpenStoreFailed =>
      'Не удалось открыть магазин. Откройте магазин приложений и обновите UTS Mobile там.';

  @override
  String get studentUiStudies => 'Учёба';

  @override
  String get dashboardShortcutSaveError => 'Не удалось сохранить ярлыки';

  @override
  String get dashboardShortcutAddTitle => 'Добавить на главную';

  @override
  String get dashboardShortcutChoose => 'Выберите модуль для быстрого доступа';

  @override
  String get dashboardShortcutAllAdded => 'Все модули уже добавлены';

  @override
  String get dashboardShortcutAdd => 'Добавить';

  @override
  String get dashboardShortcutRemove => 'Удалить ярлык';

  @override
  String get authActivationRequired => 'Требуется активация аккаунта';

  @override
  String get admissionFaqSubtitle => 'Ответы о поступлении';

  @override
  String get admissionApply => 'Подать заявку';

  @override
  String get admissionFaqUnavailable => 'Раздел пока недоступен';

  @override
  String get admissionFaqLoadError => 'Не удалось загрузить вопросы';

  @override
  String get admissionFaqHero => 'Всё о поступлении';

  @override
  String get admissionFaqTopics => 'Документы, экзамены и условия обучения';

  @override
  String get admissionFaqSearch => 'Поиск по вопросам';

  @override
  String get commonClear => 'Очистить';

  @override
  String admissionFaqQuestionCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Вопросов: $countString';
  }

  @override
  String get admissionFaqEmpty => 'Вопросов пока нет';

  @override
  String get admissionFaqNoMatches => 'По вашему запросу ничего не найдено';

  @override
  String get admissionFaqResetSearch => 'Сбросить поиск';

  @override
  String get admissionFaqMoreQuestions => 'Остались вопросы?';

  @override
  String get admissionFaqContact => 'Связаться с приёмной комиссией';

  @override
  String get admissionFaqDisclaimer =>
      'Ответы носят справочный характер. Актуальные требования уточняйте в приёмной комиссии.';

  @override
  String get admissionDocumentRequirementsEmpty =>
      'Требования пока не опубликованы';

  @override
  String get admissionDocumentOptional => 'Необязательно';

  @override
  String get admissionDocumentQuantity => 'Количество';

  @override
  String get admissionDocumentOriginal => 'Оригинал';

  @override
  String get admissionDocumentCopy => 'Копия';

  @override
  String get admissionDocumentPreview => 'Предпросмотр документа';

  @override
  String get admissionDocumentRequirements => 'Требования к документу';

  @override
  String get admissionDocumentShareError => 'Не удалось открыть экспорт';

  @override
  String get commonSearch => 'Поиск';

  @override
  String get commonShare => 'Поделиться';

  @override
  String get admissionDocumentSearch => 'Найти в документе';

  @override
  String get admissionDocumentNextMatch => 'Следующее совпадение';

  @override
  String get admissionDocumentDisplayError =>
      'Не удалось показать документ. Можно повторить или экспортировать файл.';

  @override
  String get admissionDocumentPreviousPage => 'Предыдущая страница';

  @override
  String get admissionDocumentNextPage => 'Следующая страница';

  @override
  String get admissionDocumentZoomOut => 'Уменьшить';

  @override
  String get admissionDocumentFitWidth => 'По ширине';

  @override
  String get admissionDocumentZoomIn => 'Увеличить';

  @override
  String get admissionCalendarDefaultYear => 'Выбранный администрацией';

  @override
  String get admissionContractSample => 'Образец · № 000';

  @override
  String get admissionContractDescription =>
      'Университет оказывает образовательные услуги. Срок обучения и условия оплаты будут указаны в итоговом договоре.';

  @override
  String get admissionContractReviewed => 'С договором ознакомлен(а)';

  @override
  String get admissionActivationHasCode => 'У меня есть код активации';

  @override
  String get admissionActivationTitle => 'Активируйте аккаунт';

  @override
  String get admissionActivationInvalid => 'Проверьте пароль и данные.';

  @override
  String get admissionActivationUnavailable =>
      'Активация недоступна. Обратитесь в приёмную комиссию.';

  @override
  String get admissionActivationSetPassword =>
      'Задайте пароль для входа в UTS Mobile.';

  @override
  String get admissionActivationApplicationNumber => 'Номер заявки';

  @override
  String get admissionActivationCode => 'Код активации';

  @override
  String get admissionActivationPasswordRules =>
      '6–128 символов; не default и не пробелы.';

  @override
  String get admissionActivationConfirmPassword => 'Подтвердите пароль';

  @override
  String get admissionActivationUncertain =>
      'Результат активации неизвестен. Не повторяйте смену пароля. Если логин неизвестен, обратитесь в комиссию за помощью.';

  @override
  String get admissionActivationSubmit => 'Активировать';

  @override
  String get admissionActivationSuccess => 'Аккаунт успешно активирован!';

  @override
  String get admissionActivationLoginInstructions =>
      'Используйте этот логин и установленный вами пароль для входа в UTS Mobile и на сайт uts.kuam.kz.';

  @override
  String admissionSectionComingSoon(String section) {
    return '$section: Раздел пока в разработке';
  }

  @override
  String get applicantSignupCredentials => 'Данные для входа';

  @override
  String get applicantSignupIntro =>
      'Почта, телефон и ФИО нужны, чтобы создать учётную запись. Остальную анкету можно заполнить сразу или позже.';

  @override
  String get applicantSignupOptional => 'Можно не указывать';

  @override
  String get applicantSignupPhoneInvalid => 'Укажите номер — не меньше 10 цифр';

  @override
  String get applicantSignupEmailInvalid => 'Укажите почту';

  @override
  String get applicantSignupPasswordHelp =>
      'Не короче 6 символов. Дальше вход по номеру телефона и этому паролю.';

  @override
  String get applicantSignupAccountCreated => 'Учётная запись создана';

  @override
  String applicantSignupNextStep(String phone) {
    return 'Дальше можно входить по номеру $phone. Остальные данные анкеты можно заполнить сейчас или вернуться к ним позже.';
  }

  @override
  String get applicantSignupFillNow => 'Заполнить анкету';

  @override
  String get commonLater => 'Позже';

  @override
  String get applicationPreviewResetZoom => 'Сбросить масштаб';

  @override
  String get applicationPreviewZoomDescription =>
      'Масштаб относительно ширины экрана';

  @override
  String get admissionEnrolled => 'Зачислен';

  @override
  String get admissionChecklistApplication => 'Заявление на имя ректора';

  @override
  String get admissionChecklistPhotos => 'Фотографии 3×4 — 6 штук';

  @override
  String get admissionChecklistMedical =>
      'Медицинская справка № 075-У, включая флюорографию';

  @override
  String get admissionChecklistBachelorEducation =>
      'Аттестат или диплом с приложением';

  @override
  String get admissionChecklistBachelorIdentity =>
      'Копия удостоверения личности';

  @override
  String get admissionChecklistEnt => 'Сертификат ЕНТ';

  @override
  String get admissionChecklistDiploma => 'Диплом с приложениями';

  @override
  String get admissionChecklistEmployment => 'Документ о трудовой деятельности';

  @override
  String get admissionChecklistIdentityCopies =>
      'Копия удостоверения личности — 2 штуки';

  @override
  String get admissionChecklistPublications => 'Список научных работ';

  @override
  String get admissionChecklistComprehensiveTest =>
      'Сертификат комплексного тестирования';

  @override
  String get admissionChecklistResearch =>
      'Публикации за 3 года, план исследования и эссе';

  @override
  String get admissionChecklistKaztest => 'Сертификат КАЗТЕСТ';

  @override
  String get admissionChecklistRequirementDescription =>
      'Требование из оригинального опубликованного перечня.';

  @override
  String applicationPreviewRecipient(String university) {
    return 'Ректору $university';
  }

  @override
  String applicationPreviewApplicant(String name) {
    return 'от $name';
  }

  @override
  String applicationPreviewAddress(String value) {
    return 'Адрес: $value';
  }

  @override
  String applicationPreviewPhone(String value) {
    return 'Телефон: $value';
  }

  @override
  String applicationPreviewEmail(String value) {
    return 'Email: $value';
  }

  @override
  String applicationPreviewBody(String university) {
    return 'Прошу рассмотреть мои документы для предварительной проверки при поступлении в $university.';
  }

  @override
  String applicationPreviewEducationLine(String value) {
    return 'Уровень образования: $value.';
  }

  @override
  String applicationPreviewProgramLine(String code, String name) {
    return 'Образовательная программа: $code — $name.';
  }

  @override
  String applicationPreviewStudyModeLine(String value) {
    return 'Форма обучения: $value.';
  }

  @override
  String applicationPreviewFundingLine(String value) {
    return 'Основание обучения: $value.';
  }

  @override
  String applicationPreviewDateLine(String value) {
    return 'Дата: $value';
  }

  @override
  String get applicationPreviewSignature => 'Подпись: __________________';

  @override
  String get applicationPreviewDocumentTitle => 'ЗАЯВЛЕНИЕ';

  @override
  String get applicationPreviewRecipientShort => 'Ректору университета';

  @override
  String get applicationPreviewRecipientReference =>
      'Официальные сведения — на стр. 2';

  @override
  String get applicationPreviewApplicantShort => 'от заявителя';

  @override
  String get applicationPreviewApplicantReference =>
      'Полные сведения — на стр. 2';

  @override
  String get applicationPreviewDetailsReference =>
      'Уровень, образовательная программа, форма и основание обучения указаны на странице 2.';

  @override
  String get applicationPreviewUniversity => 'Университет';

  @override
  String get applicationPreviewRector => 'Ректор';

  @override
  String get applicationPreviewName => 'ФИО заявителя';

  @override
  String get applicationPreviewProgramCode => 'Код программы';

  @override
  String get applicationPreviewContinuation => 'ПРОДОЛЖЕНИЕ К ЗАЯВЛЕНИЮ';

  @override
  String get applicationPreviewContinuationHelp =>
      'Данные не сокращены. При особенно длинных значениях эту страницу можно прокручивать внутри листа; будущая серверная генерация должна выполнять постраничную верстку.';

  @override
  String get applicationDemoProgramCode => 'Код программы уточняется (демо)';

  @override
  String get housingFitHigh => 'Отлично подходит';

  @override
  String get housingFitMedium => 'Подходит';

  @override
  String get housingFitLow => 'Слабо подходит';

  @override
  String get housingFitEmpty => 'Пустая комната';

  @override
  String housingFitScore(int score) {
    return '$score%';
  }

  @override
  String get housingFitWhyEmpty => 'Пока никто не живёт';

  @override
  String housingFitWhyDepartment(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count человека с вашей кафедры',
      many: '$count человек с вашей кафедры',
      few: '$count человека с вашей кафедры',
      one: '$count человек с вашей кафедры',
    );
    return '$_temp0';
  }

  @override
  String housingFitWhyFaculty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count человека с вашего факультета',
      many: '$count человек с вашего факультета',
      few: '$count человека с вашего факультета',
      one: '$count человек с вашего факультета',
    );
    return '$_temp0';
  }

  @override
  String housingFitWhyOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count человека с других факультетов',
      many: '$count человек с других факультетов',
      few: '$count человека с других факультетов',
      one: '$count человек с других факультетов',
    );
    return '$_temp0';
  }

  @override
  String get housingFitCourseAll => 'курс близкий';

  @override
  String get housingFitCourseNone => 'курсы сильно отличаются';

  @override
  String housingFitCourseSome(int near, int total) {
    return 'курс близкий у $near из $total';
  }

  @override
  String get housingFitRecommended => 'Рекомендуем';

  @override
  String get housingFitRecommendedHint => 'Лучше всего подходят вам по соседям';

  @override
  String get housingFitNote =>
      'Оценка — только подсказка: выбрать можно любую комнату.';

  @override
  String get housingRoomSexMismatch =>
      'В этой комнате живут студенты другого пола. Выберите другую комнату.';

  @override
  String get housingChooseAnotherRoom => 'К списку комнат';

  @override
  String get studyGroupClasses => 'Занятия и оценки';

  @override
  String get studyGroupMaterials => 'Материалы и план';

  @override
  String get studyGroupServices => 'Документы и сервисы';

  @override
  String get gradesTitle => 'Успеваемость';

  @override
  String get gradesGroupBlocked => 'Нет допуска';

  @override
  String get gradesGroupOpen => 'Без итоговой оценки';

  @override
  String get gradesGroupClosed => 'Завершены';

  @override
  String get gradesJournalTitle => 'Журнал успеваемости';

  @override
  String gradesMinimum(String minimum) {
    return 'Порог допуска к экзамену: $minimum';
  }

  @override
  String get gradesRk1 => 'РК1';

  @override
  String get gradesRk2 => 'РК2';

  @override
  String get gradesOutsideRk => 'Вне РК';

  @override
  String get gradesRating => 'Рейтинг';

  @override
  String get gradesExam => 'Экзамен';

  @override
  String get gradesFinal => 'Итог';

  @override
  String gradesUntil(String date) {
    return 'до $date';
  }

  @override
  String get gradesAdmitted => 'Допущен';

  @override
  String get gradesNotAdmitted => 'Не допущен';

  @override
  String get gradesUnavailable => 'Данные сейчас недоступны';

  @override
  String get gradesExamOral => 'устно';

  @override
  String get gradesExamTest => 'тест';

  @override
  String get gradesExamMixed => 'смешанный';

  @override
  String gradesExamLine(String details) {
    return 'Экзамен $details';
  }

  @override
  String get gradesKindFilter => 'Вид';

  @override
  String get gradesAnyKind => 'Все виды';

  @override
  String get gradesFilterMarks => 'С оценкой';

  @override
  String get gradesFilterMissed => 'Пропуски';

  @override
  String get gradesFilterUnmarked => 'Без оценки';

  @override
  String get gradesNoMark => 'нет оценки';

  @override
  String gradesNeedRating(String rating, String minimum) {
    return 'Рейтинг $rating, нужно $minimum';
  }

  @override
  String gradesNoMarksFor(String control) {
    return 'Рейтинга нет без оценки за $control';
  }

  @override
  String get gradesMark => 'Оценка';

  @override
  String get gradesMakeup => 'Отработка';

  @override
  String get gradesCounts => 'Идёт в РК';

  @override
  String gradesMissed(String missed, String madeUp) {
    return 'Пропуски: $missed, отработано: $madeUp';
  }

  @override
  String get gradesNoSubjects => 'Дисциплин нет';

  @override
  String get gradesDemo => 'Демо-данные';

  @override
  String get gradesAttendanceUnavailable => 'Пропуски сейчас не видны';

  @override
  String get gradesMakeupsUnavailable => 'Отработки сейчас не видны';

  @override
  String gradesQuietClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ещё $count занятия без оценок',
      many: 'Ещё $count занятий без оценок',
      few: 'Ещё $count занятия без оценок',
      one: 'Ещё $count занятие без оценки',
    );
    return '$_temp0';
  }

  @override
  String get gradesHideQuiet => 'Свернуть';

  @override
  String get gradesNoClasses => 'Оценок пока нет';

  @override
  String get gradesAllKinds => 'Все';

  @override
  String get gradesKindLecture => 'Лекция';

  @override
  String get gradesKindPractice => 'Практика';

  @override
  String get gradesKindLab => 'Лабораторная';

  @override
  String get gradesKindSrsp => 'СРСП';

  @override
  String get gradesKindSrs => 'СРС';

  @override
  String get gradesKindUnknown => 'Занятие';

  @override
  String get gradesPresenceAbsent => 'н';

  @override
  String get gradesPresenceExcused => 'ув';

  @override
  String get gradesPresenceLate => 'оп';

  @override
  String get gradesMadeUp => 'отработано';

  @override
  String get gradesCountsZero => '0 баллов';

  @override
  String get gradesErrorNotStudent => 'Раздел только для студентов';

  @override
  String get gradesErrorNotFound => 'Ничего не найдено';

  @override
  String get gradesErrorTemporary => 'Оценки временно недоступны';

  @override
  String get gradesErrorNotForApp => 'Раздел пока недоступен';

  @override
  String get gradesErrorGeneric => 'Не удалось загрузить оценки';

  @override
  String get gradesBackToSubjects => 'К списку дисциплин';

  @override
  String get documentsTabServices => 'Услуги';

  @override
  String get documentsTabMine => 'Мои документы';

  @override
  String get documentsGroupNew => 'Новое для вас';

  @override
  String get documentsGroupCertificates => 'Справки';

  @override
  String get documentsGroupApplications => 'Заявления';

  @override
  String get documentsGroupUnavailable => 'Пока недоступны';

  @override
  String documentsUntil(String moment) {
    return 'до $moment';
  }

  @override
  String documentsOpensOn(String day) {
    return 'Откроется $day';
  }

  @override
  String get documentsBlockedUnknown => 'Сейчас недоступно';

  @override
  String get documentsPartial =>
      'Апелляции и пересдачи сейчас могут не показываться';

  @override
  String get documentsSearch => 'Найти услугу';

  @override
  String get documentsNoServices => 'Сейчас заказать нечего';

  @override
  String get documentsNoMatches => 'Ничего не найдено';

  @override
  String get documentsNone => 'Документов пока нет';

  @override
  String get documentsOpenServices => 'Выбрать услугу';

  @override
  String get documentsSectionWaiting => 'Ждут вашей подписи';

  @override
  String get documentsSectionActive => 'В работе';

  @override
  String get documentsSectionDone => 'Готовые';

  @override
  String get documentsSectionClosed => 'Отозванные и отказы';

  @override
  String get documentsMore => 'Показать ещё';

  @override
  String get documentsStatusWaiting => 'Ждёт вашей подписи';

  @override
  String get documentsStatusPreparing => 'Готовится';

  @override
  String get documentsStatusReady => 'Готова';

  @override
  String get documentsStatusReview => 'На рассмотрении';

  @override
  String get documentsStatusSigned => 'Подписан';

  @override
  String get documentsStatusRejected => 'Отказано';

  @override
  String get documentsStatusWithdrawn => 'Отозвано';

  @override
  String get documentsStatusCertificateWithdrawn => 'Отозвана';

  @override
  String get documentsStatusInWork => 'В работе';

  @override
  String documentsValidUntil(String day) {
    return 'Действует до $day';
  }

  @override
  String documentsValidDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Действует $days дня',
      many: 'Действует $days дней',
      few: 'Действует $days дня',
      one: 'Действует $days день',
    );
    return '$_temp0';
  }

  @override
  String documentsClosedReason(String reason) {
    return 'Причина: $reason';
  }

  @override
  String get documentsWhoSigns => 'Кто подпишет';

  @override
  String get documentsYouSign => 'Вы, своей ЭЦП';

  @override
  String get documentsYou => 'Вы';

  @override
  String get documentsSignerMissing => 'Не назначен';

  @override
  String get documentsProfileData => 'Данные из профиля';

  @override
  String get documentsPreview => 'Посмотреть PDF';

  @override
  String get documentsOrder => 'Заказать';

  @override
  String get documentsContinueToSign => 'Продолжить к подписи';

  @override
  String get documentsRequired => 'Заполните поле';

  @override
  String get documentsReasonLabel => 'Причина';

  @override
  String documentsReasonLength(String min, String max) {
    return 'От $min до $max символов';
  }

  @override
  String get documentsAppealWarning => 'По апелляции оценку могут и понизить.';

  @override
  String get documentsSubmitUncertain =>
      'Ответ не пришёл. Проверьте «Мои документы», прежде чем отправлять ещё раз.';

  @override
  String get documentsOrdered =>
      'Справка заказана. Придёт уведомление, когда будет готова.';

  @override
  String get documentsNotSentYet =>
      'Заявление уйдёт дальше после вашей подписи.';

  @override
  String get documentsSign => 'Подписать ЭЦП';

  @override
  String get documentsSignResume => 'Продолжить подписание';

  @override
  String get documentsSignOff => 'Подпись ЭЦП сейчас выключена';

  @override
  String get documentsResubmit => 'Подать заново';

  @override
  String get documentsResubmitUnavailable =>
      'Сейчас эту услугу заказать нельзя';

  @override
  String get documentsSigners => 'Подписи';

  @override
  String documentsSignedAt(String moment) {
    return 'Подписано $moment';
  }

  @override
  String get documentsSignerTurn => 'Подписывает сейчас';

  @override
  String get documentsSignerNext => 'В очереди';

  @override
  String get documentsSignerNone => 'Не подписано';

  @override
  String get documentsEcpNameDiffers => 'Имя в ЭЦП не совпадает с подписантом';

  @override
  String get documentsCode => 'Код документа';

  @override
  String get documentsCopyCode => 'Скопировать код';

  @override
  String get documentsCodeCopied => 'Код скопирован';

  @override
  String get documentsOpenPdf => 'Открыть PDF';

  @override
  String get documentsActions => 'Действия';

  @override
  String get documentsWithdraw => 'Отозвать';

  @override
  String get documentsWithdrawTitle => 'Отозвать документ?';

  @override
  String get documentsWithdrawReason => 'Причина (необязательно)';

  @override
  String get documentsReject => 'Отказать';

  @override
  String get documentsRejectTitle => 'Отказаться подписывать?';

  @override
  String get documentsEcpTitle => 'Моя ЭЦП';

  @override
  String get documentsEcpNone => 'ЭЦП не привязана';

  @override
  String get documentsEcpPending => 'Ждёт проверки сотрудником';

  @override
  String get documentsEcpRejected => 'Привязка отклонена';

  @override
  String get documentsEcpMismatch => 'ЭЦП не совпала с профилем';

  @override
  String get documentsEcpConfirmed => 'ЭЦП привязана';

  @override
  String get documentsEcpUnknown => 'Состояние неизвестно';

  @override
  String get documentsEcpBind => 'Привязать ЭЦП';

  @override
  String get documentsEcpRebind => 'Привязать заново';

  @override
  String get documentsEcpOwner => 'Владелец';

  @override
  String get documentsEcpBoundAt => 'Привязана';

  @override
  String get documentsEcpNeeded => 'Без привязки подписать документ нельзя.';

  @override
  String get documentsSigningTitle => 'Подпись ЭЦП';

  @override
  String get documentsBindingTitle => 'Привязка ЭЦП';

  @override
  String get documentsSigningReal => 'Подпись настоящая, отменить её нельзя.';

  @override
  String get documentsSigningSees => 'PDF, ваши ФИО и ИИН увидит сервис SIGEX.';

  @override
  String get documentsBindingSees => 'Ваши ФИО и ИИН увидит сервис SIGEX.';

  @override
  String get documentsSigningConsent => 'Мне это понятно, согласие даю';

  @override
  String documentsSigningOwner(String name) {
    return 'Подпись на имя: $name';
  }

  @override
  String get documentsOpenEgov => 'Открыть eGov mobile';

  @override
  String get documentsOpenEgovBusiness => 'Открыть eGov Business';

  @override
  String get documentsSigningWaiting => 'Подтвердите в eGov mobile';

  @override
  String get documentsSigningScanned => 'Открыто в eGov mobile';

  @override
  String get documentsSigningLater =>
      'Результат сохранится, даже если закрыть приложение.';

  @override
  String get documentsSigningOpenFailed =>
      'Приложение не открылось. Отсканируйте QR другим телефоном.';

  @override
  String get documentsSigningLinkFailed =>
      'Приложение не открылось. Проверьте, что оно установлено.';

  @override
  String get documentsSigningQr => 'QR для другого телефона';

  @override
  String get documentsSigningOffline => 'Нет связи. Проверим снова сами.';

  @override
  String get documentsSigningSigned => 'Документ подписан';

  @override
  String get documentsBindingSigned => 'ЭЦП отправлена';

  @override
  String get documentsSigningCancelled => 'Отменено в eGov mobile';

  @override
  String get documentsSigningExpired => 'Время вышло';

  @override
  String get documentsSigningFailed => 'Подпись не принята';

  @override
  String get documentsSigningAgain => 'Начать заново';

  @override
  String get documentsSigningBusy => 'Сначала завершите начатую подпись';

  @override
  String get documentsSigningContinue => 'Продолжить';

  @override
  String get documentsSigningUnfinished => 'Подпись не завершена';

  @override
  String get documentsBindingUnfinished => 'Привязка ЭЦП не завершена';

  @override
  String get documentsErrorForm => 'Отправить нельзя';

  @override
  String get documentsErrorEcpNotBound => 'ЭЦП не привязана или ждёт проверки';

  @override
  String get documentsErrorEcpRejected =>
      'Подпись другой ЭЦП, она не засчитана';

  @override
  String get documentsErrorCardNotReady => 'Подписали ещё не все';

  @override
  String get documentsErrorAlreadySigned => 'Вы уже подписали этот документ';

  @override
  String get documentsErrorNotYourTurn => 'Сначала подписывают другие';

  @override
  String get documentsErrorClosed => 'Документ уже закрыт';

  @override
  String get documentsErrorComplete =>
      'Документ подписан всеми, отозвать нельзя';

  @override
  String get documentsErrorChanged => 'Файл повреждён. Сообщите в университет.';

  @override
  String get documentsErrorFileMissing => 'Файла нет. Сообщите в университет.';

  @override
  String get documentsErrorReason => 'Проверьте длину причины';

  @override
  String get documentsErrorRequestClosed =>
      'Срок подачи прошёл или оценки ещё нет';

  @override
  String get documentsErrorRequestExists => 'Такое заявление уже подано';

  @override
  String get documentsErrorRequestPending =>
      'Другое заявление по этому экзамену ещё рассматривают';

  @override
  String get documentsErrorRequestTooMany =>
      'Сначала подпишите или отзовите начатые заявления';

  @override
  String get documentsErrorTemplate =>
      'Заявление не опубликовано. Обратитесь в учебный отдел.';

  @override
  String get documentsErrorRateLimited => 'Слишком часто. Подождите минуту.';

  @override
  String get documentsErrorNotFound => 'Не найдено';

  @override
  String get documentsErrorForbidden => 'Нет доступа';

  @override
  String get documentsErrorTemporary => 'Документы временно недоступны';

  @override
  String get documentsErrorGeneric => 'Не получилось. Попробуйте ещё раз.';
}
