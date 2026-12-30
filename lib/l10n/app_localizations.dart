import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_kk.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('kk'),
    Locale('ru'),
  ];

  /// No description provided for @notificationGroupStudy.
  ///
  /// In ru, this message translates to:
  /// **'Учёба'**
  String get notificationGroupStudy;

  /// No description provided for @notificationGroupCampus.
  ///
  /// In ru, this message translates to:
  /// **'Жизнь университета'**
  String get notificationGroupCampus;

  /// No description provided for @notificationGroupAccount.
  ///
  /// In ru, this message translates to:
  /// **'Учётная запись и поддержка'**
  String get notificationGroupAccount;

  /// No description provided for @notificationAlwaysOn.
  ///
  /// In ru, this message translates to:
  /// **'Всегда включены'**
  String get notificationAlwaysOn;

  /// No description provided for @notificationsRead.
  ///
  /// In ru, this message translates to:
  /// **'Прочитано'**
  String get notificationsRead;

  /// No description provided for @remoteOpenOutside.
  ///
  /// In ru, this message translates to:
  /// **'Открыть через другое приложение'**
  String get remoteOpenOutside;

  /// No description provided for @remotePause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get remotePause;

  /// No description provided for @remotePlay.
  ///
  /// In ru, this message translates to:
  /// **'Воспроизвести'**
  String get remotePlay;

  /// No description provided for @remoteCourses.
  ///
  /// In ru, this message translates to:
  /// **'Дистанционные курсы'**
  String get remoteCourses;

  /// No description provided for @remoteCourse.
  ///
  /// In ru, this message translates to:
  /// **'Дистанционный курс'**
  String get remoteCourse;

  /// No description provided for @remoteWork.
  ///
  /// In ru, this message translates to:
  /// **'Задание'**
  String get remoteWork;

  /// No description provided for @remoteUnknownSubject.
  ///
  /// In ru, this message translates to:
  /// **'Дисциплина не указана'**
  String get remoteUnknownSubject;

  /// No description provided for @remoteMissingSubjects.
  ///
  /// In ru, this message translates to:
  /// **'Часть названий дисциплин недоступна.'**
  String get remoteMissingSubjects;

  /// No description provided for @remoteEmpty.
  ///
  /// In ru, this message translates to:
  /// **'У вас пока нет дистанционных курсов.'**
  String get remoteEmpty;

  /// No description provided for @remoteEmptyWork.
  ///
  /// In ru, this message translates to:
  /// **'Нет заданий'**
  String get remoteEmptyWork;

  /// No description provided for @remoteComplete.
  ///
  /// In ru, this message translates to:
  /// **'Все задания приняты'**
  String get remoteComplete;

  /// No description provided for @remoteProgress.
  ///
  /// In ru, this message translates to:
  /// **'Принято {accepted} из {total} · {percent}%'**
  String remoteProgress(String accepted, String total, String percent);

  /// No description provided for @remoteSemester.
  ///
  /// In ru, this message translates to:
  /// **'Семестр {number}'**
  String remoteSemester(String number);

  /// No description provided for @remoteWeek.
  ///
  /// In ru, this message translates to:
  /// **'Неделя {number}'**
  String remoteWeek(String number);

  /// No description provided for @remoteWindow.
  ///
  /// In ru, this message translates to:
  /// **'Период выполнения {start} — {end}'**
  String remoteWindow(String start, String end);

  /// No description provided for @remoteDue.
  ///
  /// In ru, this message translates to:
  /// **'Срок сдачи {date}'**
  String remoteDue(String date);

  /// No description provided for @remoteOpens.
  ///
  /// In ru, this message translates to:
  /// **'Откроется {date}'**
  String remoteOpens(String date);

  /// No description provided for @remotePoints.
  ///
  /// In ru, this message translates to:
  /// **'Балл {number}'**
  String remotePoints(String number);

  /// No description provided for @remotePassing.
  ///
  /// In ru, this message translates to:
  /// **'Проходной балл {number}'**
  String remotePassing(String number);

  /// No description provided for @remoteClosed.
  ///
  /// In ru, this message translates to:
  /// **'Ещё не открыто'**
  String get remoteClosed;

  /// No description provided for @remoteOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено'**
  String get remoteOverdue;

  /// No description provided for @remoteLate.
  ///
  /// In ru, this message translates to:
  /// **'Сдано после срока'**
  String get remoteLate;

  /// No description provided for @remoteAssigned.
  ///
  /// In ru, this message translates to:
  /// **'Назначено'**
  String get remoteAssigned;

  /// No description provided for @remoteSubmitted.
  ///
  /// In ru, this message translates to:
  /// **'На проверке'**
  String get remoteSubmitted;

  /// No description provided for @remoteReturned.
  ///
  /// In ru, this message translates to:
  /// **'На доработке'**
  String get remoteReturned;

  /// No description provided for @remoteAwaiting.
  ///
  /// In ru, this message translates to:
  /// **'Ожидает принятия'**
  String get remoteAwaiting;

  /// No description provided for @remoteAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Принято'**
  String get remoteAccepted;

  /// No description provided for @remoteSuperseded.
  ///
  /// In ru, this message translates to:
  /// **'Заменено'**
  String get remoteSuperseded;

  /// No description provided for @remoteCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменено'**
  String get remoteCancelled;

  /// No description provided for @remoteUnknownStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус неизвестен'**
  String get remoteUnknownStatus;

  /// No description provided for @remoteInstructions.
  ///
  /// In ru, this message translates to:
  /// **'Условие'**
  String get remoteInstructions;

  /// No description provided for @remoteMaterials.
  ///
  /// In ru, this message translates to:
  /// **'Материалы преподавателя'**
  String get remoteMaterials;

  /// No description provided for @remoteAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Ответ'**
  String get remoteAnswer;

  /// No description provided for @remoteAnswerText.
  ///
  /// In ru, this message translates to:
  /// **'Текст ответа'**
  String get remoteAnswerText;

  /// No description provided for @remoteAnswerFormat.
  ///
  /// In ru, this message translates to:
  /// **'Формат ответа'**
  String get remoteAnswerFormat;

  /// No description provided for @remotePreview.
  ///
  /// In ru, this message translates to:
  /// **'Предпросмотр ответа'**
  String get remotePreview;

  /// No description provided for @remotePlain.
  ///
  /// In ru, this message translates to:
  /// **'Обычный текст'**
  String get remotePlain;

  /// No description provided for @remoteMath.
  ///
  /// In ru, this message translates to:
  /// **'Математика'**
  String get remoteMath;

  /// No description provided for @remoteChemistry.
  ///
  /// In ru, this message translates to:
  /// **'Химия'**
  String get remoteChemistry;

  /// No description provided for @remotePhysics.
  ///
  /// In ru, this message translates to:
  /// **'Физика'**
  String get remotePhysics;

  /// No description provided for @remoteCode.
  ///
  /// In ru, this message translates to:
  /// **'Код'**
  String get remoteCode;

  /// No description provided for @remoteNeedsFile.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепите файл'**
  String get remoteNeedsFile;

  /// No description provided for @remoteNeedsText.
  ///
  /// In ru, this message translates to:
  /// **'Введите ответ'**
  String get remoteNeedsText;

  /// No description provided for @remoteNeedsEither.
  ///
  /// In ru, this message translates to:
  /// **'Введите ответ, прикрепите файл или сделайте и то и другое'**
  String get remoteNeedsEither;

  /// No description provided for @remoteChooseFiles.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать файлы'**
  String get remoteChooseFiles;

  /// No description provided for @remoteRemoveFile.
  ///
  /// In ru, this message translates to:
  /// **'Убрать файл'**
  String get remoteRemoveFile;

  /// No description provided for @remoteUploadRules.
  ///
  /// In ru, this message translates to:
  /// **'До {count} файлов, до {megabytes} МБ на файл. Форматы {types}.'**
  String remoteUploadRules(String count, String megabytes, String types);

  /// No description provided for @remoteFileSize.
  ///
  /// In ru, this message translates to:
  /// **'{number} МБ'**
  String remoteFileSize(String number);

  /// No description provided for @remoteFileRejected.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте доступность, формат и размер выбранных файлов.'**
  String get remoteFileRejected;

  /// No description provided for @remoteHistory.
  ///
  /// In ru, this message translates to:
  /// **'История попыток'**
  String get remoteHistory;

  /// No description provided for @remoteAttempt.
  ///
  /// In ru, this message translates to:
  /// **'Попытка {number}'**
  String remoteAttempt(String number);

  /// No description provided for @remoteComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий преподавателя'**
  String get remoteComment;

  /// No description provided for @remoteDownload.
  ///
  /// In ru, this message translates to:
  /// **'Скачать'**
  String get remoteDownload;

  /// No description provided for @remoteOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get remoteOpen;

  /// No description provided for @remoteFileUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Файл недоступен'**
  String get remoteFileUnavailable;

  /// No description provided for @remoteStorage.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось записать файл. Проверьте свободное место.'**
  String get remoteStorage;

  /// No description provided for @remoteIncomplete.
  ///
  /// In ru, this message translates to:
  /// **'Файл не скачался полностью. Повторите скачивание.'**
  String get remoteIncomplete;

  /// No description provided for @remoteSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить на проверку'**
  String get remoteSend;

  /// No description provided for @remoteResend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить доработку'**
  String get remoteResend;

  /// No description provided for @remoteSending.
  ///
  /// In ru, this message translates to:
  /// **'Передаём ответ…'**
  String get remoteSending;

  /// No description provided for @remoteWaiting.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаем ответ сервера…'**
  String get remoteWaiting;

  /// No description provided for @remoteChecking.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем статус отправки…'**
  String get remoteChecking;

  /// No description provided for @remoteCheckStatus.
  ///
  /// In ru, this message translates to:
  /// **'Проверить статус'**
  String get remoteCheckStatus;

  /// No description provided for @remoteUncertain.
  ///
  /// In ru, this message translates to:
  /// **'Результат операции не подтверждён. Черновик сохранён.'**
  String get remoteUncertain;

  /// No description provided for @remoteObserved.
  ///
  /// In ru, this message translates to:
  /// **'На сервере видна новая попытка с совпадающими данными. Сверьте историю перед следующей отправкой.'**
  String get remoteObserved;

  /// No description provided for @remoteServerAdvanced.
  ///
  /// In ru, this message translates to:
  /// **'Состояние задания на сервере изменилось. Исход прежней отправки не подтверждён. Черновик сохранён.'**
  String get remoteServerAdvanced;

  /// No description provided for @remoteRetryTitle.
  ///
  /// In ru, this message translates to:
  /// **'Повторить действие?'**
  String get remoteRetryTitle;

  /// No description provided for @remoteRetryWarning.
  ///
  /// In ru, this message translates to:
  /// **'Последние проверки не показали изменения. Предыдущее действие всё ещё может сохраниться.'**
  String get remoteRetryWarning;

  /// No description provided for @remoteSent.
  ///
  /// In ru, this message translates to:
  /// **'Ответ отправлен на проверку.'**
  String get remoteSent;

  /// No description provided for @remoteAccept.
  ///
  /// In ru, this message translates to:
  /// **'Принять работу'**
  String get remoteAccept;

  /// No description provided for @remoteAcceptPrompt.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите принятие проверенной работы.'**
  String get remoteAcceptPrompt;

  /// No description provided for @remoteWorkAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Проверенная работа принята.'**
  String get remoteWorkAccepted;

  /// No description provided for @remoteUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Дистанционные курсы недоступны в мобильном приложении.'**
  String get remoteUnavailable;

  /// No description provided for @remoteUnauthorized.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить сессию. Обновите данные.'**
  String get remoteUnauthorized;

  /// No description provided for @remoteForbidden.
  ///
  /// In ru, this message translates to:
  /// **'У вас нет доступа к этому ресурсу или действию.'**
  String get remoteForbidden;

  /// No description provided for @remoteNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Курс, задание или файл больше недоступны.'**
  String get remoteNotFound;

  /// No description provided for @remoteInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Сервер отклонил действие или не удалось прочитать данные. Обновите задание и проверьте ответ.'**
  String get remoteInvalid;

  /// No description provided for @remoteTooLarge.
  ///
  /// In ru, this message translates to:
  /// **'Размер вложений превышает лимит запроса. Уменьшите объём файлов.'**
  String get remoteTooLarge;

  /// No description provided for @remoteMaintenance.
  ///
  /// In ru, this message translates to:
  /// **'Идут технические работы. Проверьте статус после восстановления доступа.'**
  String get remoteMaintenance;

  /// No description provided for @remoteNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подключиться. Проверьте соединение и повторите.'**
  String get remoteNetwork;

  /// No description provided for @remoteError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные или выполнить действие.'**
  String get remoteError;

  /// No description provided for @studentLessonDetailsDate.
  ///
  /// In ru, this message translates to:
  /// **'{date}, {weekday}'**
  String studentLessonDetailsDate(String date, String weekday);

  /// No description provided for @attendanceLessonNotStarted.
  ///
  /// In ru, this message translates to:
  /// **'Занятие ещё не началось'**
  String get attendanceLessonNotStarted;

  /// No description provided for @attendanceCheckinTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отметка посещаемости'**
  String get attendanceCheckinTitle;

  /// No description provided for @attendanceEnterPin.
  ///
  /// In ru, this message translates to:
  /// **'Введите PIN-код'**
  String get attendanceEnterPin;

  /// No description provided for @attendanceCheckedIn.
  ///
  /// In ru, this message translates to:
  /// **'Вы отметились!'**
  String get attendanceCheckedIn;

  /// No description provided for @attendanceDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get attendanceDone;

  /// No description provided for @attendanceVerifiedStatus.
  ///
  /// In ru, this message translates to:
  /// **'Текущий статус посещения'**
  String get attendanceVerifiedStatus;

  /// No description provided for @attendanceVerifying.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем посещение…'**
  String get attendanceVerifying;

  /// No description provided for @attendanceUnconfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить отметку'**
  String get attendanceUnconfirmed;

  /// No description provided for @attendanceUnconfirmedBody.
  ///
  /// In ru, this message translates to:
  /// **'Результат пока неизвестен. Проверьте статус посещения.'**
  String get attendanceUnconfirmedBody;

  /// No description provided for @attendanceAuthorizationRefreshed.
  ///
  /// In ru, this message translates to:
  /// **'Сессия обновлена. Повторите отметку.'**
  String get attendanceAuthorizationRefreshed;

  /// No description provided for @attendanceStatusCheckFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить статус. Проверьте ещё раз.'**
  String get attendanceStatusCheckFailed;

  /// No description provided for @attendanceRetryAfterCheck.
  ///
  /// In ru, this message translates to:
  /// **'Сервер пока не показывает отметку. Можно повторить попытку вручную.'**
  String get attendanceRetryAfterCheck;

  /// No description provided for @attendanceCheckStatus.
  ///
  /// In ru, this message translates to:
  /// **'Проверить статус'**
  String get attendanceCheckStatus;

  /// No description provided for @attendanceCheckinFailed.
  ///
  /// In ru, this message translates to:
  /// **'Отметку не удалось отправить'**
  String get attendanceCheckinFailed;

  /// No description provided for @attendanceScanAgain.
  ///
  /// In ru, this message translates to:
  /// **'Отсканировать другой QR-код'**
  String get attendanceScanAgain;

  /// No description provided for @attendancePreviousStatus.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущий статус: {status}'**
  String attendancePreviousStatus(String status);

  /// No description provided for @attendanceLastKnown.
  ///
  /// In ru, this message translates to:
  /// **'Последний известный статус: {status}'**
  String attendanceLastKnown(String status);

  /// No description provided for @attendanceCardNotUpdated.
  ///
  /// In ru, this message translates to:
  /// **'{status} · не обновлено'**
  String attendanceCardNotUpdated(String status);

  /// No description provided for @studentAllLessons.
  ///
  /// In ru, this message translates to:
  /// **'Все занятия'**
  String get studentAllLessons;

  /// No description provided for @studentUiLessonTimeAndPlace.
  ///
  /// In ru, this message translates to:
  /// **'Время и место'**
  String get studentUiLessonTimeAndPlace;

  /// No description provided for @studentUpcomingDate.
  ///
  /// In ru, this message translates to:
  /// **'{day}, {date}'**
  String studentUpcomingDate(String day, String date);

  /// No description provided for @studentUpcomingRoom.
  ///
  /// In ru, this message translates to:
  /// **'ауд. {number}'**
  String studentUpcomingRoom(String number);

  /// No description provided for @studentUpcomingBuilding.
  ///
  /// In ru, this message translates to:
  /// **'Корпус {number}'**
  String studentUpcomingBuilding(String number);

  /// No description provided for @studentUpcomingLocation.
  ///
  /// In ru, this message translates to:
  /// **'{building} · {room}'**
  String studentUpcomingLocation(String building, String room);

  /// No description provided for @maintenanceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Идут технические работы'**
  String get maintenanceTitle;

  /// No description provided for @maintenanceDefaultMessage.
  ///
  /// In ru, this message translates to:
  /// **'UTS Mobile временно недоступен, пока мы обновляем платформу.'**
  String get maintenanceDefaultMessage;

  /// No description provided for @maintenanceEstimatedEnd.
  ///
  /// In ru, this message translates to:
  /// **'Ориентировочное завершение: {time}'**
  String maintenanceEstimatedEnd(String time);

  /// No description provided for @maintenanceContinues.
  ///
  /// In ru, this message translates to:
  /// **'Технические работы продолжаются.'**
  String get maintenanceContinues;

  /// No description provided for @maintenanceChecking.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем доступность…'**
  String get maintenanceChecking;

  /// No description provided for @maintenanceCheck.
  ///
  /// In ru, this message translates to:
  /// **'Проверить доступность'**
  String get maintenanceCheck;

  /// No description provided for @maintenanceCheckFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить доступность. Попробуйте ещё раз.'**
  String get maintenanceCheckFailed;

  /// No description provided for @maintenanceAutoCheck.
  ///
  /// In ru, this message translates to:
  /// **'Пока приложение открыто, доступность проверяется автоматически.'**
  String get maintenanceAutoCheck;

  /// No description provided for @maintenanceSessionSaved.
  ///
  /// In ru, this message translates to:
  /// **'Ваша сессия сохранена на этом устройстве.'**
  String get maintenanceSessionSaved;

  /// No description provided for @maintenanceScheduled.
  ///
  /// In ru, this message translates to:
  /// **'Запланированы технические работы'**
  String get maintenanceScheduled;

  /// No description provided for @maintenanceStarts.
  ///
  /// In ru, this message translates to:
  /// **'Начало: {time}'**
  String maintenanceStarts(String time);

  /// No description provided for @maintenanceDismiss.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть уведомление о технических работах'**
  String get maintenanceDismiss;

  /// No description provided for @attendanceOpensAt.
  ///
  /// In ru, this message translates to:
  /// **'Открывается: {time} (время кампуса).'**
  String attendanceOpensAt(String time);

  /// No description provided for @attendanceClosesAt.
  ///
  /// In ru, this message translates to:
  /// **'Закрывается: {time} (время кампуса).'**
  String attendanceClosesAt(String time);

  /// No description provided for @attendanceDeviceUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось получить данные устройства. Отметка не отправлена. Повторите попытку.'**
  String get attendanceDeviceUnavailable;

  /// No description provided for @attendanceSharedPhone.
  ///
  /// In ru, this message translates to:
  /// **'С этого устройства на данном занятии уже отмечен другой студент.'**
  String get attendanceSharedPhone;

  /// No description provided for @attendanceStaleQr.
  ///
  /// In ru, this message translates to:
  /// **'QR-код устарел. Отсканируйте актуальный код.'**
  String get attendanceStaleQr;

  /// No description provided for @attendanceNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Занятие или QR-код не найден.'**
  String get attendanceNotFound;

  /// No description provided for @attendanceNotInList.
  ///
  /// In ru, this message translates to:
  /// **'Вас нет в списке студентов этого занятия.'**
  String get attendanceNotInList;

  /// No description provided for @attendanceNotStudent.
  ///
  /// In ru, this message translates to:
  /// **'Отметка доступна только студентам.'**
  String get attendanceNotStudent;

  /// No description provided for @attendancePinWrong.
  ///
  /// In ru, this message translates to:
  /// **'Неверный код посещаемости.'**
  String get attendancePinWrong;

  /// No description provided for @attendancePinLocked.
  ///
  /// In ru, this message translates to:
  /// **'Ввод кода заблокирован сервером после неудачных попыток.'**
  String get attendancePinLocked;

  /// No description provided for @attendancePinDigits.
  ///
  /// In ru, this message translates to:
  /// **'Введите четырёхзначный код посещаемости.'**
  String get attendancePinDigits;

  /// No description provided for @attendanceMaintenance.
  ///
  /// In ru, this message translates to:
  /// **'Сервис временно недоступен: технические работы.'**
  String get attendanceMaintenance;

  /// No description provided for @attendanceNotForApp.
  ///
  /// In ru, this message translates to:
  /// **'Эта операция недоступна в мобильном приложении.'**
  String get attendanceNotForApp;

  /// No description provided for @attendanceGeneralError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось отметить посещение. Повторите попытку.'**
  String get attendanceGeneralError;

  /// No description provided for @attendanceAttemptsLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось попыток: {count}.'**
  String attendanceAttemptsLeft(int count);

  /// No description provided for @attendanceWaitMinutes.
  ///
  /// In ru, this message translates to:
  /// **'Подождите {count} мин.'**
  String attendanceWaitMinutes(int count);

  /// No description provided for @attendanceLocationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждение местоположения'**
  String get attendanceLocationTitle;

  /// No description provided for @attendanceLocationExplanation.
  ///
  /// In ru, this message translates to:
  /// **'Посещение уже отмечено. Университет запросил местоположение для проверки этой отметки. Координаты передаются однократно, только пока приложение открыто; история перемещений не сохраняется. Можно отказаться.'**
  String get attendanceLocationExplanation;

  /// No description provided for @attendanceLocationAllow.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get attendanceLocationAllow;

  /// No description provided for @attendanceLocationDecline.
  ///
  /// In ru, this message translates to:
  /// **'Не передавать'**
  String get attendanceLocationDecline;

  /// No description provided for @attendanceLocationRequesting.
  ///
  /// In ru, this message translates to:
  /// **'Запрашивается местоположение…'**
  String get attendanceLocationRequesting;

  /// No description provided for @attendanceLocationSaved.
  ///
  /// In ru, this message translates to:
  /// **'Местоположение передано.'**
  String get attendanceLocationSaved;

  /// No description provided for @attendanceLocationNotSaved.
  ///
  /// In ru, this message translates to:
  /// **'Местоположение не сохранено. Повторная отметка не требуется.'**
  String get attendanceLocationNotSaved;

  /// No description provided for @lockTitle.
  ///
  /// In ru, this message translates to:
  /// **'Защита приложения'**
  String get lockTitle;

  /// No description provided for @lockEnterPin.
  ///
  /// In ru, this message translates to:
  /// **'Введите PIN-код'**
  String get lockEnterPin;

  /// No description provided for @lockCreatePin.
  ///
  /// In ru, this message translates to:
  /// **'Создайте PIN-код'**
  String get lockCreatePin;

  /// No description provided for @lockConfirmPin.
  ///
  /// In ru, this message translates to:
  /// **'Повторите PIN-код'**
  String get lockConfirmPin;

  /// No description provided for @lockCurrentPin.
  ///
  /// In ru, this message translates to:
  /// **'Введите текущий PIN-код'**
  String get lockCurrentPin;

  /// No description provided for @lockSetupDescription.
  ///
  /// In ru, this message translates to:
  /// **'Защитите приложение четырёхзначным PIN-кодом. Его можно включить позднее в настройках безопасности.'**
  String get lockSetupDescription;

  /// No description provided for @lockSkip.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить'**
  String get lockSkip;

  /// No description provided for @lockMismatch.
  ///
  /// In ru, this message translates to:
  /// **'PIN-коды не совпадают. Создайте PIN заново.'**
  String get lockMismatch;

  /// No description provided for @lockWrongPin.
  ///
  /// In ru, this message translates to:
  /// **'Неверный PIN-код'**
  String get lockWrongPin;

  /// No description provided for @lockStorageError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать или сохранить защиту. Повторите попытку или завершите сеанс и войдите заново.'**
  String get lockStorageError;

  /// No description provided for @lockBiometricTitle.
  ///
  /// In ru, this message translates to:
  /// **'Включить биометрию?'**
  String get lockBiometricTitle;

  /// No description provided for @lockBiometricDescription.
  ///
  /// In ru, this message translates to:
  /// **'Разблокируйте приложение системной биометрией. PIN-код останется резервным способом входа.'**
  String get lockBiometricDescription;

  /// No description provided for @lockBiometricReason.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите доступ к UTS Mobile'**
  String get lockBiometricReason;

  /// No description provided for @lockBiometricEnable.
  ///
  /// In ru, this message translates to:
  /// **'Включить биометрию'**
  String get lockBiometricEnable;

  /// No description provided for @lockBiometricUse.
  ///
  /// In ru, this message translates to:
  /// **'Использовать биометрию'**
  String get lockBiometricUse;

  /// No description provided for @lockBiometricCanceled.
  ///
  /// In ru, this message translates to:
  /// **'Биометрия отменена. Введите PIN-код.'**
  String get lockBiometricCanceled;

  /// No description provided for @lockBiometricUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Биометрия недоступна или не настроена. Используйте PIN-код.'**
  String get lockBiometricUnavailable;

  /// No description provided for @lockBiometricLocked.
  ///
  /// In ru, this message translates to:
  /// **'Система заблокировала биометрию. Используйте PIN-код.'**
  String get lockBiometricLocked;

  /// No description provided for @lockBiometricError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить биометрию. Используйте PIN-код.'**
  String get lockBiometricError;

  /// No description provided for @lockNotNow.
  ///
  /// In ru, this message translates to:
  /// **'Не сейчас'**
  String get lockNotNow;

  /// No description provided for @lockForgotPin.
  ///
  /// In ru, this message translates to:
  /// **'Забыли PIN-код?'**
  String get lockForgotPin;

  /// No description provided for @lockForgotDescription.
  ///
  /// In ru, this message translates to:
  /// **'Для сброса PIN-кода необходимо завершить текущий сеанс и повторно войти с логином и паролем. Локальная защита будет очищена.'**
  String get lockForgotDescription;

  /// No description provided for @lockSignOut.
  ///
  /// In ru, this message translates to:
  /// **'Выйти и войти заново'**
  String get lockSignOut;

  /// No description provided for @lockPinEnabled.
  ///
  /// In ru, this message translates to:
  /// **'PIN-код включён'**
  String get lockPinEnabled;

  /// No description provided for @lockPinDisabled.
  ///
  /// In ru, this message translates to:
  /// **'PIN-код отключён'**
  String get lockPinDisabled;

  /// No description provided for @lockEnablePin.
  ///
  /// In ru, this message translates to:
  /// **'Включить PIN-код'**
  String get lockEnablePin;

  /// No description provided for @lockDisablePin.
  ///
  /// In ru, this message translates to:
  /// **'Отключить PIN-код'**
  String get lockDisablePin;

  /// No description provided for @lockChangePin.
  ///
  /// In ru, this message translates to:
  /// **'Изменить PIN-код'**
  String get lockChangePin;

  /// No description provided for @lockBiometrics.
  ///
  /// In ru, this message translates to:
  /// **'Биометрия'**
  String get lockBiometrics;

  /// No description provided for @lockOn.
  ///
  /// In ru, this message translates to:
  /// **'Включена'**
  String get lockOn;

  /// No description provided for @lockOff.
  ///
  /// In ru, this message translates to:
  /// **'Отключена'**
  String get lockOff;

  /// No description provided for @lockDeleteDigit.
  ///
  /// In ru, this message translates to:
  /// **'Удалить последнюю цифру'**
  String get lockDeleteDigit;

  /// No description provided for @lockRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get lockRetry;

  /// No description provided for @lockCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get lockCancel;

  /// No description provided for @lockWait.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Подождите {seconds} с.'**
  String lockWait(int seconds);

  /// No description provided for @lockPinProgress.
  ///
  /// In ru, this message translates to:
  /// **'Введено цифр: {count} из 4'**
  String lockPinProgress(int count);

  /// No description provided for @authRetryAfter.
  ///
  /// In ru, this message translates to:
  /// **'Повторить можно через {seconds} с.'**
  String authRetryAfter(int seconds);

  /// No description provided for @authSessionNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Сеанс уже завершён или не найден.'**
  String get authSessionNotFound;

  /// No description provided for @authSessionInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить сеанс. Обновите список.'**
  String get authSessionInvalid;

  /// No description provided for @authAccountUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Учётная запись недоступна. Обратитесь в поддержку.'**
  String get authAccountUnavailable;

  /// No description provided for @authRecoveryRequired.
  ///
  /// In ru, this message translates to:
  /// **'Безопасное восстановление сеанса недоступно. Выполните вход повторно.'**
  String get authRecoveryRequired;

  /// No description provided for @authSessionChecking.
  ///
  /// In ru, this message translates to:
  /// **'Проверка сохранённой сессии'**
  String get authSessionChecking;

  /// No description provided for @authSessionOffline.
  ///
  /// In ru, this message translates to:
  /// **'Нет подключения к интернету'**
  String get authSessionOffline;

  /// No description provided for @authSessionOfflineDescription.
  ///
  /// In ru, this message translates to:
  /// **'Приложение не может проверить сохранённую сессию. Проверьте соединение и повторите попытку.'**
  String get authSessionOfflineDescription;

  /// No description provided for @authSessionCheckUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить сохранённую сессию'**
  String get authSessionCheckUnavailable;

  /// No description provided for @authSessionStorageUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Хранилище сессии недоступно. Повторите попытку.'**
  String get authSessionStorageUnavailable;

  /// No description provided for @authUnknownDevice.
  ///
  /// In ru, this message translates to:
  /// **'Неизвестное устройство'**
  String get authUnknownDevice;

  /// No description provided for @applicantApplicationsTab.
  ///
  /// In ru, this message translates to:
  /// **'Заявки'**
  String get applicantApplicationsTab;

  /// No description provided for @applicantApplicationsDevelopment.
  ///
  /// In ru, this message translates to:
  /// **'В разработке'**
  String get applicantApplicationsDevelopment;

  /// No description provided for @universityAbout.
  ///
  /// In ru, this message translates to:
  /// **'Об университете'**
  String get universityAbout;

  /// No description provided for @universityStudyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Знакомьтесь, это наш университет'**
  String get universityStudyTitle;

  /// No description provided for @universityStudyBody.
  ///
  /// In ru, this message translates to:
  /// **'Здесь начинается новая глава: интересные занятия, первые проекты и люди, с которыми хочется идти дальше. Присоединяйся!'**
  String get universityStudyBody;

  /// No description provided for @universityCampusTitle.
  ///
  /// In ru, this message translates to:
  /// **'Место, где хочется быть'**
  String get universityCampusTitle;

  /// No description provided for @universityCampusBody.
  ///
  /// In ru, this message translates to:
  /// **'Встретиться с друзьями перед парой, обсудить идею на перемене и остаться после занятий ради своего проекта. Вот такой у нас вайб.'**
  String get universityCampusBody;

  /// No description provided for @universityLifeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Твои люди. Твои лучшие моменты.'**
  String get universityLifeTitle;

  /// No description provided for @universityLifeBody.
  ///
  /// In ru, this message translates to:
  /// **'Учёба — только часть истории. Знакомства, события, творчество и общие победы — здесь будет что вспомнить!'**
  String get universityLifeBody;

  /// No description provided for @catalogAllTests.
  ///
  /// In ru, this message translates to:
  /// **'Все тесты'**
  String get catalogAllTests;

  /// No description provided for @catalogLevel.
  ///
  /// In ru, this message translates to:
  /// **'Уровень образования'**
  String get catalogLevel;

  /// No description provided for @examEnt.
  ///
  /// In ru, this message translates to:
  /// **'Единое национальное тестирование (ЕНТ)'**
  String get examEnt;

  /// No description provided for @examComplex.
  ///
  /// In ru, this message translates to:
  /// **'Комплексное тестирование (КТ)'**
  String get examComplex;

  /// No description provided for @examCreative.
  ///
  /// In ru, this message translates to:
  /// **'Творческий экзамен'**
  String get examCreative;

  /// No description provided for @examInterview.
  ///
  /// In ru, this message translates to:
  /// **'Собеседование'**
  String get examInterview;

  /// No description provided for @examInternal.
  ///
  /// In ru, this message translates to:
  /// **'Вступительный экзамен'**
  String get examInternal;

  /// No description provided for @subjectMathematics.
  ///
  /// In ru, this message translates to:
  /// **'Математика'**
  String get subjectMathematics;

  /// No description provided for @subjectInformatics.
  ///
  /// In ru, this message translates to:
  /// **'Информатика'**
  String get subjectInformatics;

  /// No description provided for @subjectPhysics.
  ///
  /// In ru, this message translates to:
  /// **'Физика'**
  String get subjectPhysics;

  /// No description provided for @subjectChemistry.
  ///
  /// In ru, this message translates to:
  /// **'Химия'**
  String get subjectChemistry;

  /// No description provided for @subjectBiology.
  ///
  /// In ru, this message translates to:
  /// **'Биология'**
  String get subjectBiology;

  /// No description provided for @subjectGeography.
  ///
  /// In ru, this message translates to:
  /// **'География'**
  String get subjectGeography;

  /// No description provided for @subjectWorldHistory.
  ///
  /// In ru, this message translates to:
  /// **'Всемирная история'**
  String get subjectWorldHistory;

  /// No description provided for @subjectKazakhstanHistory.
  ///
  /// In ru, this message translates to:
  /// **'История Казахстана'**
  String get subjectKazakhstanHistory;

  /// No description provided for @subjectLaw.
  ///
  /// In ru, this message translates to:
  /// **'Основы права'**
  String get subjectLaw;

  /// No description provided for @subjectForeignLanguage.
  ///
  /// In ru, this message translates to:
  /// **'Иностранный язык'**
  String get subjectForeignLanguage;

  /// No description provided for @subjectEnglish.
  ///
  /// In ru, this message translates to:
  /// **'Английский язык'**
  String get subjectEnglish;

  /// No description provided for @subjectKazakh.
  ///
  /// In ru, this message translates to:
  /// **'Казахский язык'**
  String get subjectKazakh;

  /// No description provided for @subjectRussian.
  ///
  /// In ru, this message translates to:
  /// **'Русский язык'**
  String get subjectRussian;

  /// No description provided for @subjectKazakhLiterature.
  ///
  /// In ru, this message translates to:
  /// **'Казахская литература'**
  String get subjectKazakhLiterature;

  /// No description provided for @subjectRussianLiterature.
  ///
  /// In ru, this message translates to:
  /// **'Русская литература'**
  String get subjectRussianLiterature;

  /// No description provided for @catalogSearch.
  ///
  /// In ru, this message translates to:
  /// **'Название или код программы'**
  String get catalogSearch;

  /// No description provided for @catalogAll.
  ///
  /// In ru, this message translates to:
  /// **'Все уровни'**
  String get catalogAll;

  /// No description provided for @catalogBachelor.
  ///
  /// In ru, this message translates to:
  /// **'Бакалавриат'**
  String get catalogBachelor;

  /// No description provided for @catalogMaster.
  ///
  /// In ru, this message translates to:
  /// **'Магистратура'**
  String get catalogMaster;

  /// No description provided for @catalogDoctorate.
  ///
  /// In ru, this message translates to:
  /// **'Докторантура'**
  String get catalogDoctorate;

  /// No description provided for @catalogEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Программы не найдены'**
  String get catalogEmpty;

  /// No description provided for @catalogError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить программы'**
  String get catalogError;

  /// No description provided for @carouselError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить записи'**
  String get carouselError;

  /// No description provided for @applicantServerError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка сервера'**
  String get applicantServerError;

  /// No description provided for @catalogPageHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск и фильтр применяются к текущей странице.'**
  String get catalogPageHint;

  /// No description provided for @catalogAbout.
  ///
  /// In ru, this message translates to:
  /// **'О программе'**
  String get catalogAbout;

  /// No description provided for @catalogDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание программы'**
  String get catalogDescription;

  /// No description provided for @catalogLanguage.
  ///
  /// In ru, this message translates to:
  /// **'Язык обучения'**
  String get catalogLanguage;

  /// No description provided for @catalogSubjects.
  ///
  /// In ru, this message translates to:
  /// **'Профильные предметы'**
  String get catalogSubjects;

  /// No description provided for @catalogExam.
  ///
  /// In ru, this message translates to:
  /// **'Вступительный экзамен'**
  String get catalogExam;

  /// No description provided for @catalogPaid.
  ///
  /// In ru, this message translates to:
  /// **'Платное'**
  String get catalogPaid;

  /// No description provided for @catalogGrant.
  ///
  /// In ru, this message translates to:
  /// **'Грант'**
  String get catalogGrant;

  /// No description provided for @catalogScore.
  ///
  /// In ru, this message translates to:
  /// **'Минимальный балл'**
  String get catalogScore;

  /// No description provided for @catalogPrevious.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get catalogPrevious;

  /// No description provided for @catalogNext.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get catalogNext;

  /// No description provided for @catalogRefresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get catalogRefresh;

  /// No description provided for @catalogClear.
  ///
  /// In ru, this message translates to:
  /// **'Очистить поиск'**
  String get catalogClear;

  /// No description provided for @catalogCount.
  ///
  /// In ru, this message translates to:
  /// **'Показано: {count} · Всего направлений: {total}'**
  String catalogCount(Object count, Object total);

  /// No description provided for @catalogPage.
  ///
  /// In ru, this message translates to:
  /// **'Страница {page}'**
  String catalogPage(Object page);

  /// No description provided for @catalogConditions.
  ///
  /// In ru, this message translates to:
  /// **'Условия поступления'**
  String get catalogConditions;

  /// No description provided for @catalogNote.
  ///
  /// In ru, this message translates to:
  /// **'Минимальные баллы и условия поступления уточняйте в приёмной комиссии.'**
  String get catalogNote;

  /// No description provided for @catalogTuitionNote.
  ///
  /// In ru, this message translates to:
  /// **'Стоимость для выбранного варианта программы.'**
  String get catalogTuitionNote;

  /// No description provided for @catalogReset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить фильтры'**
  String get catalogReset;

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'KUAM University'**
  String get appTitle;

  /// No description provided for @applicant.
  ///
  /// In ru, this message translates to:
  /// **'Абитуриент'**
  String get applicant;

  /// No description provided for @applicantEntry.
  ///
  /// In ru, this message translates to:
  /// **'Я абитуриент'**
  String get applicantEntry;

  /// No description provided for @student.
  ///
  /// In ru, this message translates to:
  /// **'Студент'**
  String get student;

  /// No description provided for @tuitionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Стоимость обучения'**
  String get tuitionTitle;

  /// No description provided for @academicYear.
  ///
  /// In ru, this message translates to:
  /// **'Учебный год'**
  String get academicYear;

  /// No description provided for @perYear.
  ///
  /// In ru, this message translates to:
  /// **'в год'**
  String get perYear;

  /// No description provided for @demoData.
  ///
  /// In ru, this message translates to:
  /// **'Демонстрационные данные'**
  String get demoData;

  /// No description provided for @demoWarning.
  ///
  /// In ru, this message translates to:
  /// **'Цены приведены только для тестирования.'**
  String get demoWarning;

  /// No description provided for @tuitionUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Стоимость пока не опубликована'**
  String get tuitionUnavailable;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @appStateLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка'**
  String get appStateLoading;

  /// No description provided for @authCheckingSession.
  ///
  /// In ru, this message translates to:
  /// **'Проверка серверной сессии…'**
  String get authCheckingSession;

  /// No description provided for @authProfileSyncing.
  ///
  /// In ru, this message translates to:
  /// **'Получаем данные профиля…'**
  String get authProfileSyncing;

  /// No description provided for @authProfileSyncUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Вход выполнен, но данные профиля временно недоступны.'**
  String get authProfileSyncUnavailable;

  /// No description provided for @authCancelLogin.
  ///
  /// In ru, this message translates to:
  /// **'Отменить вход'**
  String get authCancelLogin;

  /// No description provided for @authPasswordChangeRequired.
  ///
  /// In ru, this message translates to:
  /// **'Для входа в приложение сначала измените первоначальный пароль на сайте UTS.'**
  String get authPasswordChangeRequired;

  /// No description provided for @authClientInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка конфигурации приложения. Обратитесь в службу поддержки.'**
  String get authClientInvalid;

  /// No description provided for @authMobileSignInUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Вход через мобильное приложение временно недоступен. Воспользуйтесь сайтом UTS.'**
  String get authMobileSignInUnavailable;

  /// No description provided for @settingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settingsTitle;

  /// No description provided for @quickSettingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Быстрые настройки'**
  String get quickSettingsTitle;

  /// No description provided for @appLanguage.
  ///
  /// In ru, this message translates to:
  /// **'Язык приложения'**
  String get appLanguage;

  /// No description provided for @admissionBannerLabel.
  ///
  /// In ru, this message translates to:
  /// **'ПОСТУПЛЕНИЕ В УНИВЕРСИТЕТ'**
  String get admissionBannerLabel;

  /// No description provided for @admissionBannerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Твой путь начинается здесь'**
  String get admissionBannerTitle;

  /// No description provided for @admissionBannerDescription.
  ///
  /// In ru, this message translates to:
  /// **'Всё необходимое для будущих студентов в одном приложении.'**
  String get admissionBannerDescription;

  /// No description provided for @admissionSection.
  ///
  /// In ru, this message translates to:
  /// **'Поступление'**
  String get admissionSection;

  /// No description provided for @programsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Образовательные программы'**
  String get programsTitle;

  /// No description provided for @programsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Специальности и направления'**
  String get programsSubtitle;

  /// No description provided for @tuitionSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Информация об оплате'**
  String get tuitionSubtitle;

  /// No description provided for @calendarTitle.
  ///
  /// In ru, this message translates to:
  /// **'Календарь поступления'**
  String get calendarTitle;

  /// No description provided for @calendarSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Важные даты'**
  String get calendarSubtitle;

  /// No description provided for @documentsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get documentsTitle;

  /// No description provided for @documentsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Что необходимо для поступления'**
  String get documentsSubtitle;

  /// No description provided for @dormitoryTitle.
  ///
  /// In ru, this message translates to:
  /// **'Общежитие'**
  String get dormitoryTitle;

  /// No description provided for @dormitorySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Проживание и заселение'**
  String get dormitorySubtitle;

  /// No description provided for @contactsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Контакты'**
  String get contactsTitle;

  /// No description provided for @contactsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Приёмная комиссия'**
  String get contactsSubtitle;

  /// No description provided for @tuitionSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск образовательной программы'**
  String get tuitionSearch;

  /// No description provided for @tuitionDemoWarning.
  ///
  /// In ru, this message translates to:
  /// **'Демонстрационные цены. Не являются официальной стоимостью обучения.'**
  String get tuitionDemoWarning;

  /// No description provided for @tuitionDataSource.
  ///
  /// In ru, this message translates to:
  /// **'Источник данных'**
  String get tuitionDataSource;

  /// No description provided for @tuitionApiUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'API стоимости обучения пока не подключён'**
  String get tuitionApiUnavailable;

  /// No description provided for @tuitionNoResults.
  ///
  /// In ru, this message translates to:
  /// **'Программы не найдены'**
  String get tuitionNoResults;

  /// No description provided for @tuitionYear.
  ///
  /// In ru, this message translates to:
  /// **'Учебный год'**
  String get tuitionYear;

  /// No description provided for @calendarDemoWarning.
  ///
  /// In ru, this message translates to:
  /// **'Демонстрационные события. Эти даты не являются официальными сроками приёмной комиссии.'**
  String get calendarDemoWarning;

  /// No description provided for @calendarApiUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Серверный календарь пока не подключён. Официальные даты ещё не опубликованы.'**
  String get calendarApiUnavailable;

  /// No description provided for @calendarLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить календарь'**
  String get calendarLoadError;

  /// No description provided for @calendarPreviousMonth.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущий месяц'**
  String get calendarPreviousMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In ru, this message translates to:
  /// **'Следующий месяц'**
  String get calendarNextMonth;

  /// No description provided for @calendarChooseMonth.
  ///
  /// In ru, this message translates to:
  /// **'Выберите дату, месяц и год'**
  String get calendarChooseMonth;

  /// No description provided for @calendarEventsForDay.
  ///
  /// In ru, this message translates to:
  /// **'События дня'**
  String get calendarEventsForDay;

  /// No description provided for @calendarNoEvents.
  ///
  /// In ru, this message translates to:
  /// **'На выбранный день событий нет'**
  String get calendarNoEvents;

  /// No description provided for @calendarUpcoming.
  ///
  /// In ru, this message translates to:
  /// **'Ближайшие события'**
  String get calendarUpcoming;

  /// No description provided for @calendarNoUpcoming.
  ///
  /// In ru, this message translates to:
  /// **'Ближайших событий нет'**
  String get calendarNoUpcoming;

  /// No description provided for @calendarLocation.
  ///
  /// In ru, this message translates to:
  /// **'Место'**
  String get calendarLocation;

  /// No description provided for @calendarClose.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get calendarClose;

  /// No description provided for @mobileSessionsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Активные сеансы'**
  String get mobileSessionsTitle;

  /// No description provided for @mobileSessionsRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get mobileSessionsRetry;

  /// No description provided for @mobileSessionsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Активных сеансов нет'**
  String get mobileSessionsEmpty;

  /// No description provided for @mobileSessionsLogoutOthers.
  ///
  /// In ru, this message translates to:
  /// **'Выйти на других устройствах'**
  String get mobileSessionsLogoutOthers;

  /// No description provided for @mobileSessionsLogoutAll.
  ///
  /// In ru, this message translates to:
  /// **'Выйти на всех устройствах'**
  String get mobileSessionsLogoutAll;

  /// No description provided for @mobileSessionsPassword.
  ///
  /// In ru, this message translates to:
  /// **'Текущий пароль'**
  String get mobileSessionsPassword;

  /// No description provided for @mobileSessionsConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get mobileSessionsConfirm;

  /// No description provided for @mobileSessionsCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Это устройство'**
  String get mobileSessionsCurrent;

  /// No description provided for @mobileSessionsRevoke.
  ///
  /// In ru, this message translates to:
  /// **'Завершить сеанс'**
  String get mobileSessionsRevoke;

  /// No description provided for @mobileSessionsActionFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось обновить сеансы'**
  String get mobileSessionsActionFailed;

  /// No description provided for @mobileSessionsCurrentDevice.
  ///
  /// In ru, this message translates to:
  /// **'Текущее устройство'**
  String get mobileSessionsCurrentDevice;

  /// No description provided for @mobileSessionsOtherDevices.
  ///
  /// In ru, this message translates to:
  /// **'Другие устройства'**
  String get mobileSessionsOtherDevices;

  /// No description provided for @mobileSessionsLastActivity.
  ///
  /// In ru, this message translates to:
  /// **'Последняя активность: {date}'**
  String mobileSessionsLastActivity(String date);

  /// No description provided for @calendarTypeDocuments.
  ///
  /// In ru, this message translates to:
  /// **'Приём документов'**
  String get calendarTypeDocuments;

  /// No description provided for @calendarTypeExam.
  ///
  /// In ru, this message translates to:
  /// **'Вступительные испытания'**
  String get calendarTypeExam;

  /// No description provided for @calendarTypeConsultation.
  ///
  /// In ru, this message translates to:
  /// **'Консультация'**
  String get calendarTypeConsultation;

  /// No description provided for @calendarTypeResults.
  ///
  /// In ru, this message translates to:
  /// **'Публикация результатов'**
  String get calendarTypeResults;

  /// No description provided for @calendarTypeOther.
  ///
  /// In ru, this message translates to:
  /// **'Другое мероприятие'**
  String get calendarTypeOther;

  /// No description provided for @levelBachelor.
  ///
  /// In ru, this message translates to:
  /// **'Бакалавриат'**
  String get levelBachelor;

  /// No description provided for @levelMaster.
  ///
  /// In ru, this message translates to:
  /// **'Магистратура'**
  String get levelMaster;

  /// No description provided for @levelDoctorate.
  ///
  /// In ru, this message translates to:
  /// **'Докторантура'**
  String get levelDoctorate;

  /// No description provided for @documentsActualityWarning.
  ///
  /// In ru, this message translates to:
  /// **'Перечень основан на опубликованных PDF университета. Уточняйте актуальность для текущей приёмной кампании. Электронная копия не заменяет оригинал.'**
  String get documentsActualityWarning;

  /// No description provided for @documentsProgress.
  ///
  /// In ru, this message translates to:
  /// **'Подготовлено: {prepared} из {total}'**
  String documentsProgress(int prepared, int total);

  /// No description provided for @documentsOpenOriginal.
  ///
  /// In ru, this message translates to:
  /// **'Открыть оригинальный PDF'**
  String get documentsOpenOriginal;

  /// No description provided for @documentsDetails.
  ///
  /// In ru, this message translates to:
  /// **'Подробные требования'**
  String get documentsDetails;

  /// No description provided for @requirementRequired.
  ///
  /// In ru, this message translates to:
  /// **'Обязательно'**
  String get requirementRequired;

  /// No description provided for @requirementConditional.
  ///
  /// In ru, this message translates to:
  /// **'При наличии / условно'**
  String get requirementConditional;

  /// No description provided for @requirementUnspecified.
  ///
  /// In ru, this message translates to:
  /// **'Требование уточняется'**
  String get requirementUnspecified;

  /// No description provided for @documentsOriginalRequired.
  ///
  /// In ru, this message translates to:
  /// **'Требуется оригинал'**
  String get documentsOriginalRequired;

  /// No description provided for @documentsCopies.
  ///
  /// In ru, this message translates to:
  /// **'Копии: {count}'**
  String documentsCopies(int count);

  /// No description provided for @documentsSeeOriginal.
  ///
  /// In ru, this message translates to:
  /// **'Смотрите оригинальный перечень'**
  String get documentsSeeOriginal;

  /// No description provided for @documentsOriginalTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оригинальный перечень'**
  String get documentsOriginalTitle;

  /// No description provided for @documentsPdfError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить PDF. Повторите попытку или откройте оригинальную ссылку.'**
  String get documentsPdfError;

  /// No description provided for @documentsPdfReady.
  ///
  /// In ru, this message translates to:
  /// **'PDF проверен. Откройте его во встроенном браузере приложения с масштабированием и прокруткой страниц.'**
  String get documentsPdfReady;

  /// No description provided for @documentsViewInApp.
  ///
  /// In ru, this message translates to:
  /// **'Открыть в приложении'**
  String get documentsViewInApp;

  /// No description provided for @documentsOpenBrowser.
  ///
  /// In ru, this message translates to:
  /// **'Открыть в браузере'**
  String get documentsOpenBrowser;

  /// No description provided for @applicationSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Предварительная проверка документов'**
  String get applicationSectionTitle;

  /// No description provided for @applicationSectionSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Демо-заявление без отправки на сервер'**
  String get applicationSectionSubtitle;

  /// No description provided for @applicationEntryTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подача документов'**
  String get applicationEntryTitle;

  /// No description provided for @applicationEntrySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Подача, проверка заявления и перечень документов'**
  String get applicationEntrySubtitle;

  /// No description provided for @applicationSectionDescription.
  ///
  /// In ru, this message translates to:
  /// **'Раздел предназначен для предварительной проверки документов приёмной комиссией.'**
  String get applicationSectionDescription;

  /// No description provided for @applicationReleaseUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сервис подачи и проверки заявлений пока недоступен: подключение к университету ещё не выполнено.'**
  String get applicationReleaseUnavailable;

  /// No description provided for @applicationDemoWarning.
  ///
  /// In ru, this message translates to:
  /// **'Демонстрационный режим: не вводите реальные персональные данные. Заявление не отправляется в университет.'**
  String get applicationDemoWarning;

  /// No description provided for @applicationCreate.
  ///
  /// In ru, this message translates to:
  /// **'Подать документы'**
  String get applicationCreate;

  /// No description provided for @applicationCheck.
  ///
  /// In ru, this message translates to:
  /// **'Проверить заявление'**
  String get applicationCheck;

  /// No description provided for @applicationNext.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get applicationNext;

  /// No description provided for @applicationBack.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get applicationBack;

  /// No description provided for @applicationStepProgram.
  ///
  /// In ru, this message translates to:
  /// **'Уровень и программа'**
  String get applicationStepProgram;

  /// No description provided for @applicationStepProfile.
  ///
  /// In ru, this message translates to:
  /// **'Анкета'**
  String get applicationStepProfile;

  /// No description provided for @applicationStepDocuments.
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get applicationStepDocuments;

  /// No description provided for @applicationStepReview.
  ///
  /// In ru, this message translates to:
  /// **'Проверка'**
  String get applicationStepReview;

  /// No description provided for @applicationLevel.
  ///
  /// In ru, this message translates to:
  /// **'Уровень образования'**
  String get applicationLevel;

  /// No description provided for @applicationProgram.
  ///
  /// In ru, this message translates to:
  /// **'Образовательная программа'**
  String get applicationProgram;

  /// No description provided for @applicationDemoPrograms.
  ///
  /// In ru, this message translates to:
  /// **'Демонстрационные программы: API пока не классифицирует программы по уровню'**
  String get applicationDemoPrograms;

  /// No description provided for @applicationPersonalWarning.
  ///
  /// In ru, this message translates to:
  /// **'Не используйте реальные персональные данные — форма работает только локально в памяти.'**
  String get applicationPersonalWarning;

  /// No description provided for @applicationLastName.
  ///
  /// In ru, this message translates to:
  /// **'Фамилия'**
  String get applicationLastName;

  /// No description provided for @applicationFirstName.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get applicationFirstName;

  /// No description provided for @applicationMiddleName.
  ///
  /// In ru, this message translates to:
  /// **'Отчество (необязательно)'**
  String get applicationMiddleName;

  /// No description provided for @applicationPhone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон'**
  String get applicationPhone;

  /// No description provided for @applicationEmail.
  ///
  /// In ru, this message translates to:
  /// **'Email (необязательно)'**
  String get applicationEmail;

  /// No description provided for @applicationRequired.
  ///
  /// In ru, this message translates to:
  /// **'Заполните обязательное поле'**
  String get applicationRequired;

  /// No description provided for @applicationInvalidEmail.
  ///
  /// In ru, this message translates to:
  /// **'Введите корректный email'**
  String get applicationInvalidEmail;

  /// No description provided for @applicationFakeFilesWarning.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепление демонстрационное: создаются только вымышленные имена файлов.'**
  String get applicationFakeFilesWarning;

  /// No description provided for @applicationNoAttachment.
  ///
  /// In ru, this message translates to:
  /// **'Демо-вложение отсутствует'**
  String get applicationNoAttachment;

  /// No description provided for @applicationAttachDemo.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепить демо-файл'**
  String get applicationAttachDemo;

  /// No description provided for @applicationRemoveAttachment.
  ///
  /// In ru, this message translates to:
  /// **'Удалить демо-файл'**
  String get applicationRemoveAttachment;

  /// No description provided for @applicationApplicant.
  ///
  /// In ru, this message translates to:
  /// **'Заявитель'**
  String get applicationApplicant;

  /// No description provided for @applicationAttachedCount.
  ///
  /// In ru, this message translates to:
  /// **'Прикреплено: {count} из {total}'**
  String applicationAttachedCount(int count, int total);

  /// No description provided for @applicationSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Отправить на предварительную проверку'**
  String get applicationSubmit;

  /// No description provided for @applicationCreated.
  ///
  /// In ru, this message translates to:
  /// **'Демо-заявление создано'**
  String get applicationCreated;

  /// No description provided for @applicationNumber.
  ///
  /// In ru, this message translates to:
  /// **'Номер заявления'**
  String get applicationNumber;

  /// No description provided for @applicationAccessCode.
  ///
  /// In ru, this message translates to:
  /// **'Секретный код'**
  String get applicationAccessCode;

  /// No description provided for @applicationSaveCode.
  ///
  /// In ru, this message translates to:
  /// **'Сохраните номер и код. Это демонстрационные реквизиты, они исчезнут после перезапуска приложения.'**
  String get applicationSaveCode;

  /// No description provided for @applicationMemoryWarning.
  ///
  /// In ru, this message translates to:
  /// **'Демо-заявления хранятся только в памяти и исчезают после перезапуска. Секретный код не сохраняется.'**
  String get applicationMemoryWarning;

  /// No description provided for @applicationAccessDenied.
  ///
  /// In ru, this message translates to:
  /// **'Неверный номер или секретный код'**
  String get applicationAccessDenied;

  /// No description provided for @applicationNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Заявление не найдено или номер и секретный код не совпадают'**
  String get applicationNotFound;

  /// No description provided for @applicationChecking.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем…'**
  String get applicationChecking;

  /// No description provided for @applicationShowCode.
  ///
  /// In ru, this message translates to:
  /// **'Показать секретный код'**
  String get applicationShowCode;

  /// No description provided for @applicationHideCode.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть секретный код'**
  String get applicationHideCode;

  /// No description provided for @applicationRecentTitle.
  ///
  /// In ru, this message translates to:
  /// **'Недавно открытые заявления'**
  String get applicationRecentTitle;

  /// No description provided for @applicationRecentEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Здесь появятся заявления, к которым вы получите доступ в этом сеансе.'**
  String get applicationRecentEmpty;

  /// No description provided for @applicationOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть заявление'**
  String get applicationOpen;

  /// No description provided for @applicationCreatedAt.
  ///
  /// In ru, this message translates to:
  /// **'Создано'**
  String get applicationCreatedAt;

  /// No description provided for @applicationStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get applicationStatus;

  /// No description provided for @applicationHistory.
  ///
  /// In ru, this message translates to:
  /// **'История статусов'**
  String get applicationHistory;

  /// No description provided for @applicationDocumentsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Необходимые документы'**
  String get applicationDocumentsTitle;

  /// No description provided for @applicationDocumentsDescription.
  ///
  /// In ru, this message translates to:
  /// **'Бакалавриат, магистратура, докторантура'**
  String get applicationDocumentsDescription;

  /// No description provided for @applicationDocumentsOpen.
  ///
  /// In ru, this message translates to:
  /// **'Посмотреть перечень'**
  String get applicationDocumentsOpen;

  /// No description provided for @applicationPreApprovedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Предварительная проверка пройдена. Это не означает зачисление в университет.'**
  String get applicationPreApprovedNotice;

  /// No description provided for @applicationReplaceDemo.
  ///
  /// In ru, this message translates to:
  /// **'Заменить демо-вложение'**
  String get applicationReplaceDemo;

  /// No description provided for @applicationResubmit.
  ///
  /// In ru, this message translates to:
  /// **'Повторно отправить исправления'**
  String get applicationResubmit;

  /// No description provided for @applicationDebugStatus.
  ///
  /// In ru, this message translates to:
  /// **'Debug: изменить статус'**
  String get applicationDebugStatus;

  /// No description provided for @statusDraft.
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get statusDraft;

  /// No description provided for @statusSubmitted.
  ///
  /// In ru, this message translates to:
  /// **'Отправлено'**
  String get statusSubmitted;

  /// No description provided for @statusUnderReview.
  ///
  /// In ru, this message translates to:
  /// **'На проверке'**
  String get statusUnderReview;

  /// No description provided for @statusRevisionRequired.
  ///
  /// In ru, this message translates to:
  /// **'Требуется доработка'**
  String get statusRevisionRequired;

  /// No description provided for @statusPreApproved.
  ///
  /// In ru, this message translates to:
  /// **'Предварительно одобрено'**
  String get statusPreApproved;

  /// No description provided for @statusRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонено'**
  String get statusRejected;

  /// No description provided for @statusCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменено'**
  String get statusCancelled;

  /// No description provided for @demoProgramBachelor.
  ///
  /// In ru, this message translates to:
  /// **'Демо: программа бакалавриата'**
  String get demoProgramBachelor;

  /// No description provided for @demoProgramMaster.
  ///
  /// In ru, this message translates to:
  /// **'Демо: программа магистратуры'**
  String get demoProgramMaster;

  /// No description provided for @demoProgramDoctorate.
  ///
  /// In ru, this message translates to:
  /// **'Демо: программа докторантуры'**
  String get demoProgramDoctorate;

  /// No description provided for @applicationAddress.
  ///
  /// In ru, this message translates to:
  /// **'Адрес проживания'**
  String get applicationAddress;

  /// No description provided for @applicationStudyMode.
  ///
  /// In ru, this message translates to:
  /// **'Форма обучения'**
  String get applicationStudyMode;

  /// No description provided for @applicationFundingType.
  ///
  /// In ru, this message translates to:
  /// **'Основание обучения'**
  String get applicationFundingType;

  /// No description provided for @applicationFullTime.
  ///
  /// In ru, this message translates to:
  /// **'Очная'**
  String get applicationFullTime;

  /// No description provided for @applicationPartTime.
  ///
  /// In ru, this message translates to:
  /// **'Заочная'**
  String get applicationPartTime;

  /// No description provided for @applicationGrant.
  ///
  /// In ru, this message translates to:
  /// **'Грант'**
  String get applicationGrant;

  /// No description provided for @applicationPaid.
  ///
  /// In ru, this message translates to:
  /// **'Платное обучение'**
  String get applicationPaid;

  /// No description provided for @applicationPreview.
  ///
  /// In ru, this message translates to:
  /// **'Предпросмотр заявления'**
  String get applicationPreview;

  /// No description provided for @attendanceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Посещаемость'**
  String get attendanceTitle;

  /// No description provided for @attendanceLessonStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус посещения'**
  String get attendanceLessonStatus;

  /// No description provided for @attendanceEntryNotYet.
  ///
  /// In ru, this message translates to:
  /// **'Отметка по коду и QR ещё не открыта'**
  String get attendanceEntryNotYet;

  /// No description provided for @attendanceEntryClosed.
  ///
  /// In ru, this message translates to:
  /// **'Время отметки по коду и QR истекло'**
  String get attendanceEntryClosed;

  /// No description provided for @attendanceEntryOff.
  ///
  /// In ru, this message translates to:
  /// **'Отметка по коду и QR отключена'**
  String get attendanceEntryOff;

  /// No description provided for @attendanceEntryUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Отметка по коду и QR недоступна'**
  String get attendanceEntryUnavailable;

  /// No description provided for @attendanceScanQr.
  ///
  /// In ru, this message translates to:
  /// **'Сканировать QR'**
  String get attendanceScanQr;

  /// No description provided for @attendancePinLabel.
  ///
  /// In ru, this message translates to:
  /// **'Четырёхзначный код'**
  String get attendancePinLabel;

  /// No description provided for @attendanceCheckin.
  ///
  /// In ru, this message translates to:
  /// **'Отметиться'**
  String get attendanceCheckin;

  /// No description provided for @attendanceMarked.
  ///
  /// In ru, this message translates to:
  /// **'Посещение отмечено'**
  String get attendanceMarked;

  /// No description provided for @attendanceNotMarked.
  ///
  /// In ru, this message translates to:
  /// **'Отметка отсутствует'**
  String get attendanceNotMarked;

  /// No description provided for @attendanceCodeNotYet.
  ///
  /// In ru, this message translates to:
  /// **'Ввод кода ещё не открыт'**
  String get attendanceCodeNotYet;

  /// No description provided for @attendanceCodeClosed.
  ///
  /// In ru, this message translates to:
  /// **'Регистрация по коду завершена'**
  String get attendanceCodeClosed;

  /// No description provided for @attendanceCodeOff.
  ///
  /// In ru, this message translates to:
  /// **'Отметка по коду отключена'**
  String get attendanceCodeOff;

  /// No description provided for @attendanceUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Отметка посещаемости недоступна'**
  String get attendanceUnavailable;

  /// No description provided for @attendanceSeconds.
  ///
  /// In ru, this message translates to:
  /// **'До изменения: {seconds} сек.'**
  String attendanceSeconds(int seconds);

  /// No description provided for @attendanceCameraPermission.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к камере. Разрешите доступ в настройках устройства.'**
  String get attendanceCameraPermission;

  /// No description provided for @attendanceInvalidQr.
  ///
  /// In ru, this message translates to:
  /// **'QR-код не относится к этому занятию или получен с недоверенного адреса.'**
  String get attendanceInvalidQr;

  /// No description provided for @attendanceSending.
  ///
  /// In ru, this message translates to:
  /// **'Отправка отметки…'**
  String get attendanceSending;

  /// No description provided for @attendancePresent.
  ///
  /// In ru, this message translates to:
  /// **'Посещение успешно отмечено'**
  String get attendancePresent;

  /// No description provided for @attendanceLate.
  ///
  /// In ru, this message translates to:
  /// **'Отмечено опоздание'**
  String get attendanceLate;

  /// No description provided for @attendanceAlready.
  ///
  /// In ru, this message translates to:
  /// **'Посещение уже было отмечено'**
  String get attendanceAlready;

  /// No description provided for @attendanceAlreadyTeacher.
  ///
  /// In ru, this message translates to:
  /// **'Посещение уже отмечено преподавателем'**
  String get attendanceAlreadyTeacher;

  /// No description provided for @attendanceCorrected.
  ///
  /// In ru, this message translates to:
  /// **'Статус посещения исправлен'**
  String get attendanceCorrected;

  /// No description provided for @attendanceBadRequest.
  ///
  /// In ru, this message translates to:
  /// **'Код или QR недействителен либо окно регистрации закрыто.'**
  String get attendanceBadRequest;

  /// No description provided for @attendanceUnauthorized.
  ///
  /// In ru, this message translates to:
  /// **'Требуется повторный вход в систему.'**
  String get attendanceUnauthorized;

  /// No description provided for @attendanceForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к отметке посещаемости.'**
  String get attendanceForbidden;

  /// No description provided for @attendanceRateLimited.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Повторите позже.'**
  String get attendanceRateLimited;

  /// No description provided for @attendanceServerError.
  ///
  /// In ru, this message translates to:
  /// **'Сервер временно недоступен.'**
  String get attendanceServerError;

  /// No description provided for @attendanceNetworkError.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения с сервером.'**
  String get attendanceNetworkError;

  /// No description provided for @attendanceClose.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть сканер'**
  String get attendanceClose;

  /// No description provided for @scheduleTitle.
  ///
  /// In ru, this message translates to:
  /// **'Расписание'**
  String get scheduleTitle;

  /// No description provided for @scheduleCurrentWeek.
  ///
  /// In ru, this message translates to:
  /// **'Текущая неделя'**
  String get scheduleCurrentWeek;

  /// No description provided for @scheduleDetails.
  ///
  /// In ru, this message translates to:
  /// **'Подробности занятия'**
  String get scheduleDetails;

  /// No description provided for @scheduleLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем расписание…'**
  String get scheduleLoading;

  /// No description provided for @scheduleNoLessons.
  ///
  /// In ru, this message translates to:
  /// **'Занятий нет'**
  String get scheduleNoLessons;

  /// No description provided for @scheduleViewByDay.
  ///
  /// In ru, this message translates to:
  /// **'По дням'**
  String get scheduleViewByDay;

  /// No description provided for @scheduleViewWeekList.
  ///
  /// In ru, this message translates to:
  /// **'Списком'**
  String get scheduleViewWeekList;

  /// No description provided for @scheduleNoLessonsWeek.
  ///
  /// In ru, this message translates to:
  /// **'Занятий за неделю нет'**
  String get scheduleNoLessonsWeek;

  /// No description provided for @scheduleNoLessonsWeekMessage.
  ///
  /// In ru, this message translates to:
  /// **'На выбранной учебной неделе занятий нет.'**
  String get scheduleNoLessonsWeekMessage;

  /// No description provided for @scheduleSemester.
  ///
  /// In ru, this message translates to:
  /// **'Семестр'**
  String get scheduleSemester;

  /// No description provided for @scheduleAcademicWeek.
  ///
  /// In ru, this message translates to:
  /// **'{week}-я учебная неделя'**
  String scheduleAcademicWeek(int week);

  /// No description provided for @scheduleLessonCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} занятие} few{{count} занятия} many{{count} занятий} other{{count} занятия}}'**
  String scheduleLessonCount(int count);

  /// No description provided for @scheduleInvalidWeekTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить пустую неделю'**
  String get scheduleInvalidWeekTitle;

  /// No description provided for @scheduleInvalidWeekMessage.
  ///
  /// In ru, this message translates to:
  /// **'Часть расписания содержит некорректные данные о датах или группах.'**
  String get scheduleInvalidWeekMessage;

  /// No description provided for @studentHomeTab.
  ///
  /// In ru, this message translates to:
  /// **'Главная'**
  String get studentHomeTab;

  /// No description provided for @studentProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get studentProfile;

  /// No description provided for @studentGreeting.
  ///
  /// In ru, this message translates to:
  /// **'Здравствуйте'**
  String get studentGreeting;

  /// No description provided for @studentUpcomingLessons.
  ///
  /// In ru, this message translates to:
  /// **'Ближайшие занятия'**
  String get studentUpcomingLessons;

  /// No description provided for @studentOpenSchedule.
  ///
  /// In ru, this message translates to:
  /// **'Открыть расписание'**
  String get studentOpenSchedule;

  /// No description provided for @studentScheduleUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Расписание временно недоступно'**
  String get studentScheduleUnavailable;

  /// No description provided for @studentNoUpcomingLessons.
  ///
  /// In ru, this message translates to:
  /// **'Ближайших занятий нет'**
  String get studentNoUpcomingLessons;

  /// No description provided for @studentLesson.
  ///
  /// In ru, this message translates to:
  /// **'Занятие'**
  String get studentLesson;

  /// No description provided for @studentUniversityServices.
  ///
  /// In ru, this message translates to:
  /// **'Сервисы университета'**
  String get studentUniversityServices;

  /// No description provided for @studentScheduleServiceSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Занятия и учебные недели'**
  String get studentScheduleServiceSubtitle;

  /// No description provided for @studentMyAttendance.
  ///
  /// In ru, this message translates to:
  /// **'Моя посещаемость'**
  String get studentMyAttendance;

  /// No description provided for @studentAttendanceServiceSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Статистика и история'**
  String get studentAttendanceServiceSubtitle;

  /// No description provided for @studentPersonalInfo.
  ///
  /// In ru, this message translates to:
  /// **'Личная информация'**
  String get studentPersonalInfo;

  /// No description provided for @studentFullName.
  ///
  /// In ru, this message translates to:
  /// **'ФИО'**
  String get studentFullName;

  /// No description provided for @studentGroup.
  ///
  /// In ru, this message translates to:
  /// **'Учебная группа'**
  String get studentGroup;

  /// No description provided for @studentSettings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get studentSettings;

  /// No description provided for @studentSecurity.
  ///
  /// In ru, this message translates to:
  /// **'Безопасность'**
  String get studentSecurity;

  /// No description provided for @studentServerSession.
  ///
  /// In ru, this message translates to:
  /// **'Серверная авторизация'**
  String get studentServerSession;

  /// No description provided for @studentServerSessionDescription.
  ///
  /// In ru, this message translates to:
  /// **'Управление подключёнными устройствами'**
  String get studentServerSessionDescription;

  /// No description provided for @studentLogout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get studentLogout;

  /// No description provided for @studentLogoutConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из студенческого кабинета?'**
  String get studentLogoutConfirm;

  /// No description provided for @profilePhotoChange.
  ///
  /// In ru, this message translates to:
  /// **'Изменить фотографию'**
  String get profilePhotoChange;

  /// No description provided for @profilePhotoChooseGallery.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать из галереи'**
  String get profilePhotoChooseGallery;

  /// No description provided for @profilePhotoTakePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Сделать фотографию'**
  String get profilePhotoTakePhoto;

  /// No description provided for @profilePhotoDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить фотографию'**
  String get profilePhotoDelete;

  /// No description provided for @profilePhotoDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить фотографию профиля?'**
  String get profilePhotoDeleteConfirm;

  /// No description provided for @profilePhotoUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Фотография обновлена'**
  String get profilePhotoUpdated;

  /// No description provided for @profilePhotoDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Фотография удалена'**
  String get profilePhotoDeleted;

  /// No description provided for @profilePhotoUploadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить фотографию'**
  String get profilePhotoUploadFailed;

  /// No description provided for @profilePhotoRejected.
  ///
  /// In ru, this message translates to:
  /// **'Фотография отклонена'**
  String get profilePhotoRejected;

  /// No description provided for @profilePhotoRejectionReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина отклонения'**
  String get profilePhotoRejectionReason;

  /// No description provided for @profilePhotoInvalidFile.
  ///
  /// In ru, this message translates to:
  /// **'Выберите изображение JPEG, PNG или WebP.'**
  String get profilePhotoInvalidFile;

  /// No description provided for @profilePhotoTooLarge.
  ///
  /// In ru, this message translates to:
  /// **'Файл фотографии слишком большой.'**
  String get profilePhotoTooLarge;

  /// No description provided for @profilePhotoNoAccess.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к изменению фотографии.'**
  String get profilePhotoNoAccess;

  /// No description provided for @profilePhotoTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Проверка фотографии заняла слишком много времени. Повторите попытку.'**
  String get profilePhotoTimeout;

  /// No description provided for @profilePhotoReplacementRequired.
  ///
  /// In ru, this message translates to:
  /// **'Необходимо заменить фотографию профиля'**
  String get profilePhotoReplacementRequired;

  /// No description provided for @profileEditData.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать данные'**
  String get profileEditData;

  /// No description provided for @profileUsername.
  ///
  /// In ru, this message translates to:
  /// **'Логин'**
  String get profileUsername;

  /// No description provided for @profilePhone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон'**
  String get profilePhone;

  /// No description provided for @profilePhoneEmptyHint.
  ///
  /// In ru, this message translates to:
  /// **'Оставьте поле пустым, чтобы не менять номер'**
  String get profilePhoneEmptyHint;

  /// No description provided for @profileUsernameTooShort.
  ///
  /// In ru, this message translates to:
  /// **'Логин должен содержать не менее четырёх символов'**
  String get profileUsernameTooShort;

  /// No description provided for @profileUsernameInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Используйте латинские буквы, цифры, точку, подчёркивание или дефис'**
  String get profileUsernameInvalid;

  /// No description provided for @profilePhoneInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите номер в формате +7XXXXXXXXXX'**
  String get profilePhoneInvalid;

  /// No description provided for @profileNoChanges.
  ///
  /// In ru, this message translates to:
  /// **'Изменений нет'**
  String get profileNoChanges;

  /// No description provided for @profileSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get profileSave;

  /// No description provided for @profileDataUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Данные профиля обновлены'**
  String get profileDataUpdated;

  /// No description provided for @profileChangePassword.
  ///
  /// In ru, this message translates to:
  /// **'Изменить пароль'**
  String get profileChangePassword;

  /// No description provided for @profileCurrentPassword.
  ///
  /// In ru, this message translates to:
  /// **'Текущий пароль'**
  String get profileCurrentPassword;

  /// No description provided for @profileNewPassword.
  ///
  /// In ru, this message translates to:
  /// **'Новый пароль'**
  String get profileNewPassword;

  /// No description provided for @profileConfirmPassword.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждение нового пароля'**
  String get profileConfirmPassword;

  /// No description provided for @profileCurrentPasswordRequired.
  ///
  /// In ru, this message translates to:
  /// **'Введите текущий пароль'**
  String get profileCurrentPasswordRequired;

  /// No description provided for @profilePasswordTooShort.
  ///
  /// In ru, this message translates to:
  /// **'Пароль должен содержать не менее шести символов'**
  String get profilePasswordTooShort;

  /// No description provided for @profilePasswordsDoNotMatch.
  ///
  /// In ru, this message translates to:
  /// **'Пароли не совпадают'**
  String get profilePasswordsDoNotMatch;

  /// No description provided for @profilePasswordChanged.
  ///
  /// In ru, this message translates to:
  /// **'Пароль изменён'**
  String get profilePasswordChanged;

  /// No description provided for @profileInvalidCurrentPassword.
  ///
  /// In ru, this message translates to:
  /// **'Неверный текущий пароль'**
  String get profileInvalidCurrentPassword;

  /// No description provided for @profileUsernameTaken.
  ///
  /// In ru, this message translates to:
  /// **'Этот логин уже занят'**
  String get profileUsernameTaken;

  /// No description provided for @profileSessionEnded.
  ///
  /// In ru, this message translates to:
  /// **'Сессия завершена. Войдите снова.'**
  String get profileSessionEnded;

  /// No description provided for @profileUpdateForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к изменению профиля'**
  String get profileUpdateForbidden;

  /// No description provided for @profileUpdateRateLimited.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Повторите позже.'**
  String get profileUpdateRateLimited;

  /// No description provided for @profileUpdateTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не ответил вовремя. Повторите попытку.'**
  String get profileUpdateTimeout;

  /// No description provided for @profileUpdateConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет подключения к серверу UTS'**
  String get profileUpdateConnection;

  /// No description provided for @profileUpdateServer.
  ///
  /// In ru, this message translates to:
  /// **'Сервер временно недоступен'**
  String get profileUpdateServer;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось обновить профиль'**
  String get profileUpdateFailed;

  /// No description provided for @profileUpdateSavedPendingSync.
  ///
  /// In ru, this message translates to:
  /// **'Изменение сохранено, но обновить профиль сейчас не удалось.'**
  String get profileUpdateSavedPendingSync;

  /// No description provided for @profileRetrySync.
  ///
  /// In ru, this message translates to:
  /// **'Повторить обновление'**
  String get profileRetrySync;

  /// No description provided for @scheduleLessonsTab.
  ///
  /// In ru, this message translates to:
  /// **'Занятия'**
  String get scheduleLessonsTab;

  /// No description provided for @attendanceOverall.
  ///
  /// In ru, this message translates to:
  /// **'Общая статистика'**
  String get attendanceOverall;

  /// No description provided for @attendanceRate.
  ///
  /// In ru, this message translates to:
  /// **'Посещаемость'**
  String get attendanceRate;

  /// No description provided for @attendanceRateWithExcused.
  ///
  /// In ru, this message translates to:
  /// **'С уважительными причинами'**
  String get attendanceRateWithExcused;

  /// No description provided for @attendanceMarkedCount.
  ///
  /// In ru, this message translates to:
  /// **'Отметок'**
  String get attendanceMarkedCount;

  /// No description provided for @attendancePresentCount.
  ///
  /// In ru, this message translates to:
  /// **'Присутствовал'**
  String get attendancePresentCount;

  /// No description provided for @attendanceLateCount.
  ///
  /// In ru, this message translates to:
  /// **'Опоздал'**
  String get attendanceLateCount;

  /// No description provided for @attendanceAbsentCount.
  ///
  /// In ru, this message translates to:
  /// **'Отсутствовал'**
  String get attendanceAbsentCount;

  /// No description provided for @attendanceExcusedCount.
  ///
  /// In ru, this message translates to:
  /// **'По уважительной причине'**
  String get attendanceExcusedCount;

  /// No description provided for @attendanceMadeUpCount.
  ///
  /// In ru, this message translates to:
  /// **'Отработано'**
  String get attendanceMadeUpCount;

  /// No description provided for @attendanceBySubject.
  ///
  /// In ru, this message translates to:
  /// **'По дисциплинам'**
  String get attendanceBySubject;

  /// No description provided for @attendanceHistory.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get attendanceHistory;

  /// No description provided for @attendanceNoSubjectStats.
  ///
  /// In ru, this message translates to:
  /// **'Статистики по дисциплинам пока нет'**
  String get attendanceNoSubjectStats;

  /// No description provided for @attendanceNoHistory.
  ///
  /// In ru, this message translates to:
  /// **'История пропусков пуста'**
  String get attendanceNoHistory;

  /// No description provided for @attendanceUnknownSubject.
  ///
  /// In ru, this message translates to:
  /// **'Название дисциплины недоступно'**
  String get attendanceUnknownSubject;

  /// No description provided for @attendanceReferencesPartial.
  ///
  /// In ru, this message translates to:
  /// **'Часть названий дисциплин временно недоступна.'**
  String get attendanceReferencesPartial;

  /// No description provided for @attendanceEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Статистики пока нет'**
  String get attendanceEmptyTitle;

  /// No description provided for @attendanceEmptyMessage.
  ///
  /// In ru, this message translates to:
  /// **'После появления отметок здесь отобразится посещаемость.'**
  String get attendanceEmptyMessage;

  /// No description provided for @attendanceSummaryUnauthorized.
  ///
  /// In ru, this message translates to:
  /// **'Сессия истекла. Войдите снова.'**
  String get attendanceSummaryUnauthorized;

  /// No description provided for @attendanceSummaryForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к статистике посещаемости.'**
  String get attendanceSummaryForbidden;

  /// No description provided for @attendanceSummaryInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Сервер вернул некорректные данные.'**
  String get attendanceSummaryInvalid;

  /// No description provided for @attendanceSummaryNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить статистику. Проверьте подключение.'**
  String get attendanceSummaryNetwork;

  /// No description provided for @attendanceStatusAbsent.
  ///
  /// In ru, this message translates to:
  /// **'Отсутствовал'**
  String get attendanceStatusAbsent;

  /// No description provided for @attendanceStatusLate.
  ///
  /// In ru, this message translates to:
  /// **'Опоздал'**
  String get attendanceStatusLate;

  /// No description provided for @attendanceStatusExcused.
  ///
  /// In ru, this message translates to:
  /// **'Уважительная причина'**
  String get attendanceStatusExcused;

  /// No description provided for @attendanceStatusPresent.
  ///
  /// In ru, this message translates to:
  /// **'Присутствовал'**
  String get attendanceStatusPresent;

  /// No description provided for @attendanceStatusUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Неизвестный статус'**
  String get attendanceStatusUnknown;

  /// No description provided for @attendanceMadeUp.
  ///
  /// In ru, this message translates to:
  /// **'Отработано'**
  String get attendanceMadeUp;

  /// No description provided for @attendanceWeek.
  ///
  /// In ru, this message translates to:
  /// **'{week}-я неделя'**
  String attendanceWeek(int week);

  /// No description provided for @studentUiRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get studentUiRetry;

  /// No description provided for @studentUiCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get studentUiCancel;

  /// No description provided for @studentUiSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get studentUiSave;

  /// No description provided for @studentUiClose.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get studentUiClose;

  /// No description provided for @appExitTitle.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть приложение?'**
  String get appExitTitle;

  /// No description provided for @appExitDescription.
  ///
  /// In ru, this message translates to:
  /// **'Вы уверены, что хотите закрыть приложение?'**
  String get appExitDescription;

  /// No description provided for @studentUiEdit.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get studentUiEdit;

  /// No description provided for @studentUiShow.
  ///
  /// In ru, this message translates to:
  /// **'Показать'**
  String get studentUiShow;

  /// No description provided for @studentUiHide.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть'**
  String get studentUiHide;

  /// No description provided for @studentUiDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get studentUiDelete;

  /// No description provided for @studentUiSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get studentUiSend;

  /// No description provided for @studentUiUnspecified.
  ///
  /// In ru, this message translates to:
  /// **'Не указано'**
  String get studentUiUnspecified;

  /// No description provided for @studentUiNotSpecified.
  ///
  /// In ru, this message translates to:
  /// **'не указано'**
  String get studentUiNotSpecified;

  /// No description provided for @studentUiNotSpecifiedMasculine.
  ///
  /// In ru, this message translates to:
  /// **'не указан'**
  String get studentUiNotSpecifiedMasculine;

  /// No description provided for @studentUiNotFilled.
  ///
  /// In ru, this message translates to:
  /// **'не заполнено'**
  String get studentUiNotFilled;

  /// No description provided for @studentUiNotAssigned.
  ///
  /// In ru, this message translates to:
  /// **'не назначена'**
  String get studentUiNotAssigned;

  /// No description provided for @studentUiPersonalData.
  ///
  /// In ru, this message translates to:
  /// **'Личные данные'**
  String get studentUiPersonalData;

  /// No description provided for @studentUiPersonalSummary.
  ///
  /// In ru, this message translates to:
  /// **'ИИН, дата рождения, гражданство и др.'**
  String get studentUiPersonalSummary;

  /// No description provided for @studentUiContacts.
  ///
  /// In ru, this message translates to:
  /// **'Контакты'**
  String get studentUiContacts;

  /// No description provided for @studentUiContactsSummary.
  ///
  /// In ru, this message translates to:
  /// **'Телефон, почта и доп. контакты'**
  String get studentUiContactsSummary;

  /// No description provided for @studentUiIdentityDocument.
  ///
  /// In ru, this message translates to:
  /// **'Документ, удостоверяющий личность'**
  String get studentUiIdentityDocument;

  /// No description provided for @studentUiIdentitySummary.
  ///
  /// In ru, this message translates to:
  /// **'Номер, серия, кем и когда выдан'**
  String get studentUiIdentitySummary;

  /// No description provided for @studentUiStudy.
  ///
  /// In ru, this message translates to:
  /// **'Учёба'**
  String get studentUiStudy;

  /// No description provided for @studentUiStudySummary.
  ///
  /// In ru, this message translates to:
  /// **'Программа, форма обучения, год поступления'**
  String get studentUiStudySummary;

  /// No description provided for @studentUiEditUsername.
  ///
  /// In ru, this message translates to:
  /// **'Изменить логин'**
  String get studentUiEditUsername;

  /// No description provided for @studentUiUsername.
  ///
  /// In ru, this message translates to:
  /// **'Логин'**
  String get studentUiUsername;

  /// No description provided for @studentUiPhone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон'**
  String get studentUiPhone;

  /// No description provided for @studentUiFullName.
  ///
  /// In ru, this message translates to:
  /// **'ФИО'**
  String get studentUiFullName;

  /// No description provided for @studentUiIin.
  ///
  /// In ru, this message translates to:
  /// **'ИИН'**
  String get studentUiIin;

  /// No description provided for @studentUiNumber.
  ///
  /// In ru, this message translates to:
  /// **'номер'**
  String get studentUiNumber;

  /// No description provided for @studentUiReportError.
  ///
  /// In ru, this message translates to:
  /// **'Сообщить об ошибке'**
  String get studentUiReportError;

  /// No description provided for @studentUiLatinNames.
  ///
  /// In ru, this message translates to:
  /// **'Имя латиницей, как в документе'**
  String get studentUiLatinNames;

  /// No description provided for @studentUiLastName.
  ///
  /// In ru, this message translates to:
  /// **'Фамилия'**
  String get studentUiLastName;

  /// No description provided for @studentUiFirstName.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get studentUiFirstName;

  /// No description provided for @studentUiMiddleName.
  ///
  /// In ru, this message translates to:
  /// **'Отчество'**
  String get studentUiMiddleName;

  /// No description provided for @studentUiLatinNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Латинские буквы, как в документе. Пустое поле уберёт значение.'**
  String get studentUiLatinNameHint;

  /// No description provided for @studentUiLatinHint.
  ///
  /// In ru, this message translates to:
  /// **'Латинские буквы. Пустое поле уберёт значение.'**
  String get studentUiLatinHint;

  /// No description provided for @studentUiPreviousNames.
  ///
  /// In ru, this message translates to:
  /// **'Прежние имя и фамилия'**
  String get studentUiPreviousNames;

  /// No description provided for @studentUiPreviousLastName.
  ///
  /// In ru, this message translates to:
  /// **'Прежняя фамилия'**
  String get studentUiPreviousLastName;

  /// No description provided for @studentUiPreviousFirstName.
  ///
  /// In ru, this message translates to:
  /// **'Прежнее имя'**
  String get studentUiPreviousFirstName;

  /// No description provided for @studentUiPreviousMiddleName.
  ///
  /// In ru, this message translates to:
  /// **'Прежнее отчество'**
  String get studentUiPreviousMiddleName;

  /// No description provided for @studentUiBasic.
  ///
  /// In ru, this message translates to:
  /// **'Основное'**
  String get studentUiBasic;

  /// No description provided for @studentUiBirthDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата рождения'**
  String get studentUiBirthDate;

  /// No description provided for @studentUiSex.
  ///
  /// In ru, this message translates to:
  /// **'Пол'**
  String get studentUiSex;

  /// No description provided for @studentUiNationality.
  ///
  /// In ru, this message translates to:
  /// **'Национальность'**
  String get studentUiNationality;

  /// No description provided for @studentUiCitizenship.
  ///
  /// In ru, this message translates to:
  /// **'Гражданство'**
  String get studentUiCitizenship;

  /// No description provided for @studentUiMaritalStatus.
  ///
  /// In ru, this message translates to:
  /// **'Семейное положение'**
  String get studentUiMaritalStatus;

  /// No description provided for @studentUiArrivalBirthplace.
  ///
  /// In ru, this message translates to:
  /// **'Приезд и место рождения'**
  String get studentUiArrivalBirthplace;

  /// No description provided for @studentUiArrivalFrom.
  ///
  /// In ru, this message translates to:
  /// **'Откуда прибыл(а)'**
  String get studentUiArrivalFrom;

  /// No description provided for @studentUiArrivalCountry.
  ///
  /// In ru, this message translates to:
  /// **'Страна приезда'**
  String get studentUiArrivalCountry;

  /// No description provided for @studentUiArrivalRegion.
  ///
  /// In ru, this message translates to:
  /// **'Регион приезда'**
  String get studentUiArrivalRegion;

  /// No description provided for @studentUiBirthplace.
  ///
  /// In ru, this message translates to:
  /// **'Место рождения'**
  String get studentUiBirthplace;

  /// No description provided for @studentUiBornAbroad.
  ///
  /// In ru, this message translates to:
  /// **'Родился(ась) за рубежом'**
  String get studentUiBornAbroad;

  /// No description provided for @studentUiRegistration.
  ///
  /// In ru, this message translates to:
  /// **'Прописка'**
  String get studentUiRegistration;

  /// No description provided for @studentUiLocality.
  ///
  /// In ru, this message translates to:
  /// **'Населённый пункт'**
  String get studentUiLocality;

  /// No description provided for @studentUiAddress.
  ///
  /// In ru, this message translates to:
  /// **'Адрес'**
  String get studentUiAddress;

  /// No description provided for @studentUiLatinOnly.
  ///
  /// In ru, this message translates to:
  /// **'Только латинские буквы'**
  String get studentUiLatinOnly;

  /// No description provided for @studentUiClearValueHint.
  ///
  /// In ru, this message translates to:
  /// **'Пустое поле уберёт значение.'**
  String get studentUiClearValueHint;

  /// No description provided for @studentUiNoReferenceValues.
  ///
  /// In ru, this message translates to:
  /// **'В справочнике нет значений.'**
  String get studentUiNoReferenceValues;

  /// No description provided for @studentUiReferenceLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить справочник.'**
  String get studentUiReferenceLoadFailed;

  /// No description provided for @studentUiDocumentNumber.
  ///
  /// In ru, this message translates to:
  /// **'Номер документа'**
  String get studentUiDocumentNumber;

  /// No description provided for @studentUiNumberEmptyHint.
  ///
  /// In ru, this message translates to:
  /// **'Пустое поле оставит номер не указанным.'**
  String get studentUiNumberEmptyHint;

  /// No description provided for @studentUiDeleteNumber.
  ///
  /// In ru, this message translates to:
  /// **'Удалить номер'**
  String get studentUiDeleteNumber;

  /// No description provided for @studentUiCardNotLoaded.
  ///
  /// In ru, this message translates to:
  /// **'Анкета ещё не загружена.'**
  String get studentUiCardNotLoaded;

  /// No description provided for @studentUiDocument.
  ///
  /// In ru, this message translates to:
  /// **'Документ'**
  String get studentUiDocument;

  /// No description provided for @studentUiDocumentUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Документ сейчас недоступен: на сервере не настроен ключ данных.'**
  String get studentUiDocumentUnavailable;

  /// No description provided for @studentUiDocumentKind.
  ///
  /// In ru, this message translates to:
  /// **'Вид документа'**
  String get studentUiDocumentKind;

  /// No description provided for @studentUiSeries.
  ///
  /// In ru, this message translates to:
  /// **'Серия'**
  String get studentUiSeries;

  /// No description provided for @studentUiIssueDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата выдачи'**
  String get studentUiIssueDate;

  /// No description provided for @studentUiValidUntil.
  ///
  /// In ru, this message translates to:
  /// **'Действует до'**
  String get studentUiValidUntil;

  /// No description provided for @studentUiIssuer.
  ///
  /// In ru, this message translates to:
  /// **'Кем выдан'**
  String get studentUiIssuer;

  /// No description provided for @studentUiOtherIssuer.
  ///
  /// In ru, this message translates to:
  /// **'Кем выдан, если нет в списке'**
  String get studentUiOtherIssuer;

  /// No description provided for @studentUiPrimaryContacts.
  ///
  /// In ru, this message translates to:
  /// **'Основные контакты'**
  String get studentUiPrimaryContacts;

  /// No description provided for @studentUiEmail.
  ///
  /// In ru, this message translates to:
  /// **'Электронная почта'**
  String get studentUiEmail;

  /// No description provided for @studentUiAdditionalEmail.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительная почта'**
  String get studentUiAdditionalEmail;

  /// No description provided for @studentUiAdditionalPhone.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительный телефон'**
  String get studentUiAdditionalPhone;

  /// No description provided for @studentUiAdditionalPhoneHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, +7XXXXXXXXXX. Пустое поле уберёт номер.'**
  String get studentUiAdditionalPhoneHint;

  /// No description provided for @studentUiHomePhone.
  ///
  /// In ru, this message translates to:
  /// **'Домашний телефон'**
  String get studentUiHomePhone;

  /// No description provided for @studentUiResidence.
  ///
  /// In ru, this message translates to:
  /// **'Место проживания'**
  String get studentUiResidence;

  /// No description provided for @studentUiSocialNetworks.
  ///
  /// In ru, this message translates to:
  /// **'Социальные сети'**
  String get studentUiSocialNetworks;

  /// No description provided for @studentUiSocialHint.
  ///
  /// In ru, this message translates to:
  /// **'Ник или ссылка. Пустое поле уберёт значение.'**
  String get studentUiSocialHint;

  /// No description provided for @studentUiContactPersons.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные контактные лица'**
  String get studentUiContactPersons;

  /// No description provided for @studentUiNoContactPersons.
  ///
  /// In ru, this message translates to:
  /// **'Контактные лица пока не добавлены'**
  String get studentUiNoContactPersons;

  /// No description provided for @studentUiContactLimit.
  ///
  /// In ru, this message translates to:
  /// **'Уже добавлено 8 контактных лиц.'**
  String get studentUiContactLimit;

  /// No description provided for @studentUiAddContactPerson.
  ///
  /// In ru, this message translates to:
  /// **'Добавить контактное лицо'**
  String get studentUiAddContactPerson;

  /// No description provided for @studentUiGrant.
  ///
  /// In ru, this message translates to:
  /// **'Грант'**
  String get studentUiGrant;

  /// No description provided for @studentUiPaid.
  ///
  /// In ru, this message translates to:
  /// **'Платное обучение'**
  String get studentUiPaid;

  /// No description provided for @studentUiProgram.
  ///
  /// In ru, this message translates to:
  /// **'Образовательная программа'**
  String get studentUiProgram;

  /// No description provided for @studentUiProgramCode.
  ///
  /// In ru, this message translates to:
  /// **'Код программы'**
  String get studentUiProgramCode;

  /// No description provided for @studentUiProgramGroup.
  ///
  /// In ru, this message translates to:
  /// **'Группа образовательных программ'**
  String get studentUiProgramGroup;

  /// No description provided for @studentUiDegree.
  ///
  /// In ru, this message translates to:
  /// **'Академическая степень'**
  String get studentUiDegree;

  /// No description provided for @studentUiGroup.
  ///
  /// In ru, this message translates to:
  /// **'Группа'**
  String get studentUiGroup;

  /// No description provided for @studentUiCourseYear.
  ///
  /// In ru, this message translates to:
  /// **'Курс'**
  String get studentUiCourseYear;

  /// No description provided for @studentUiLanguageOfInstruction.
  ///
  /// In ru, this message translates to:
  /// **'Язык обучения'**
  String get studentUiLanguageOfInstruction;

  /// No description provided for @studentUiStudyMode.
  ///
  /// In ru, this message translates to:
  /// **'Форма обучения'**
  String get studentUiStudyMode;

  /// No description provided for @studentUiFunding.
  ///
  /// In ru, this message translates to:
  /// **'Форма оплаты'**
  String get studentUiFunding;

  /// No description provided for @studentUiAdmissionDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата поступления'**
  String get studentUiAdmissionDate;

  /// No description provided for @studentUiAdmissionYear.
  ///
  /// In ru, this message translates to:
  /// **'Учебный год поступления'**
  String get studentUiAdmissionYear;

  /// No description provided for @studentUiDormitory.
  ///
  /// In ru, this message translates to:
  /// **'Общежитие'**
  String get studentUiDormitory;

  /// No description provided for @studentUiEditDormitory.
  ///
  /// In ru, this message translates to:
  /// **'Указать про общежитие'**
  String get studentUiEditDormitory;

  /// No description provided for @studentUiCardLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить анкету.'**
  String get studentUiCardLoadFailed;

  /// No description provided for @studentUiYourNotes.
  ///
  /// In ru, this message translates to:
  /// **'Ваши обращения'**
  String get studentUiYourNotes;

  /// No description provided for @studentUiWaitingReply.
  ///
  /// In ru, this message translates to:
  /// **'Ждёт ответа учебного отдела'**
  String get studentUiWaitingReply;

  /// No description provided for @studentUiClosedNoReply.
  ///
  /// In ru, this message translates to:
  /// **'Закрыто без ответа'**
  String get studentUiClosedNoReply;

  /// No description provided for @studentUiRevealFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось показать значение.'**
  String get studentUiRevealFailed;

  /// No description provided for @studentUiDescribeError.
  ///
  /// In ru, this message translates to:
  /// **'Опишите ошибку: минимум 5 символов.'**
  String get studentUiDescribeError;

  /// No description provided for @studentUiMaxNoteLength.
  ///
  /// In ru, this message translates to:
  /// **'Не больше 1000 символов.'**
  String get studentUiMaxNoteLength;

  /// No description provided for @studentUiNoteSent.
  ///
  /// In ru, this message translates to:
  /// **'Обращение отправлено в учебный отдел.'**
  String get studentUiNoteSent;

  /// No description provided for @studentUiNoteHint.
  ///
  /// In ru, this message translates to:
  /// **'Опишите, какое поле указано неверно. Обращение получит учебный отдел.'**
  String get studentUiNoteHint;

  /// No description provided for @studentUiNoteExample.
  ///
  /// In ru, this message translates to:
  /// **'Например: неверная дата рождения или фамилия'**
  String get studentUiNoteExample;

  /// No description provided for @studentUiDormitoryQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Нужно ли вам место в общежитии?'**
  String get studentUiDormitoryQuestion;

  /// No description provided for @studentUiNeeded.
  ///
  /// In ru, this message translates to:
  /// **'Нуждаюсь'**
  String get studentUiNeeded;

  /// No description provided for @studentUiNotNeeded.
  ///
  /// In ru, this message translates to:
  /// **'Не нуждаюсь'**
  String get studentUiNotNeeded;

  /// No description provided for @studentUiUsernameHint.
  ///
  /// In ru, this message translates to:
  /// **'Минимум 4 символа: латинские буквы, цифры, точка, _ или -'**
  String get studentUiUsernameHint;

  /// No description provided for @studentUiUsernameShort.
  ///
  /// In ru, this message translates to:
  /// **'Минимум 4 символа'**
  String get studentUiUsernameShort;

  /// No description provided for @studentUiUsernameInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Только латиница, цифры и . _ -'**
  String get studentUiUsernameInvalid;

  /// No description provided for @studentUiUsernameTaken.
  ///
  /// In ru, this message translates to:
  /// **'Этот логин уже занят'**
  String get studentUiUsernameTaken;

  /// No description provided for @studentUiTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не ответил вовремя'**
  String get studentUiTimeout;

  /// No description provided for @studentUiConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения с сервером'**
  String get studentUiConnection;

  /// No description provided for @studentUiSaveUsernameFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить логин'**
  String get studentUiSaveUsernameFailed;

  /// No description provided for @studentUiInvalidEmail.
  ///
  /// In ru, this message translates to:
  /// **'Некорректный адрес почты'**
  String get studentUiInvalidEmail;

  /// No description provided for @studentUiContactChanged.
  ///
  /// In ru, this message translates to:
  /// **'Это контактное лицо уже изменено. Откройте список ещё раз.'**
  String get studentUiContactChanged;

  /// No description provided for @studentUiEditPhone.
  ///
  /// In ru, this message translates to:
  /// **'Изменить телефон'**
  String get studentUiEditPhone;

  /// No description provided for @studentUiPhoneFormat.
  ///
  /// In ru, this message translates to:
  /// **'Формат: +7XXXXXXXXXX'**
  String get studentUiPhoneFormat;

  /// No description provided for @studentUiPhoneNumber.
  ///
  /// In ru, this message translates to:
  /// **'Номер телефона'**
  String get studentUiPhoneNumber;

  /// No description provided for @studentUiEnterPhone.
  ///
  /// In ru, this message translates to:
  /// **'Введите номер в формате +7XXXXXXXXXX'**
  String get studentUiEnterPhone;

  /// No description provided for @studentUiInvalidPhone.
  ///
  /// In ru, this message translates to:
  /// **'Некорректный номер телефона'**
  String get studentUiInvalidPhone;

  /// No description provided for @studentUiSavePhoneFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить телефон'**
  String get studentUiSavePhoneFailed;

  /// No description provided for @studentUiEnterFullName.
  ///
  /// In ru, this message translates to:
  /// **'Укажите ФИО'**
  String get studentUiEnterFullName;

  /// No description provided for @studentUiContactPerson.
  ///
  /// In ru, this message translates to:
  /// **'Контактное лицо'**
  String get studentUiContactPerson;

  /// No description provided for @studentUiNewContactPerson.
  ///
  /// In ru, this message translates to:
  /// **'Новое контактное лицо'**
  String get studentUiNewContactPerson;

  /// No description provided for @studentUiContactPersonHint.
  ///
  /// In ru, this message translates to:
  /// **'Кем приходится, ФИО и как связаться. Остальные контакты не меняются.'**
  String get studentUiContactPersonHint;

  /// No description provided for @studentUiRelationship.
  ///
  /// In ru, this message translates to:
  /// **'Кем приходится'**
  String get studentUiRelationship;

  /// No description provided for @studentUiContactMethod.
  ///
  /// In ru, this message translates to:
  /// **'Телефон или другой способ связи'**
  String get studentUiContactMethod;

  /// No description provided for @studentUiOptionalChoiceHint.
  ///
  /// In ru, this message translates to:
  /// **'Можно оставить «Не указано», чтобы убрать значение.'**
  String get studentUiOptionalChoiceHint;

  /// No description provided for @studentUiDateClearHint.
  ///
  /// In ru, this message translates to:
  /// **'Дату можно убрать: поле останется пустым.'**
  String get studentUiDateClearHint;

  /// No description provided for @studentUiChooseDate.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать дату'**
  String get studentUiChooseDate;

  /// No description provided for @studentUiRemoveDate.
  ///
  /// In ru, this message translates to:
  /// **'Убрать дату'**
  String get studentUiRemoveDate;

  /// No description provided for @studentUiIinLength.
  ///
  /// In ru, this message translates to:
  /// **'ИИН — 12 цифр'**
  String get studentUiIinLength;

  /// No description provided for @studentUiIinEmptyHint.
  ///
  /// In ru, this message translates to:
  /// **'12 цифр. Пустое поле оставит ИИН не указанным.'**
  String get studentUiIinEmptyHint;

  /// No description provided for @studentUiDeleteIin.
  ///
  /// In ru, this message translates to:
  /// **'Удалить ИИН'**
  String get studentUiDeleteIin;

  /// No description provided for @studentUiLocal.
  ///
  /// In ru, this message translates to:
  /// **'Местный (из этого города)'**
  String get studentUiLocal;

  /// No description provided for @studentUiCame.
  ///
  /// In ru, this message translates to:
  /// **'Приехал(а) из другого города'**
  String get studentUiCame;

  /// No description provided for @studentUiYesAbroad.
  ///
  /// In ru, this message translates to:
  /// **'Да, за рубежом'**
  String get studentUiYesAbroad;

  /// No description provided for @studentUiNo.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get studentUiNo;

  /// No description provided for @studentUiPersonalUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Личные данные сейчас недоступны: на сервере не настроен ключ данных. Значения не показаны.'**
  String get studentUiPersonalUnavailable;

  /// No description provided for @studentUiPersonalVerified.
  ///
  /// In ru, this message translates to:
  /// **'Учебный отдел утвердил эти данные. Самостоятельно их уже не изменить. Ошибку можно сообщить кнопкой ниже.'**
  String get studentUiPersonalVerified;

  /// No description provided for @studentUiPersonalLocked.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас изменить личные данные нельзя.'**
  String get studentUiPersonalLocked;

  /// No description provided for @studentUiPersonalWaiting.
  ///
  /// In ru, this message translates to:
  /// **'Обязательные поля заполнены. Анкета ждёт утверждения учебным отделом. До проверки каждое поле ещё можно исправить отдельно.'**
  String get studentUiPersonalWaiting;

  /// No description provided for @studentUiPersonalIntro.
  ///
  /// In ru, this message translates to:
  /// **'Эти данные заполняете вы, каждое поле своим окном. Когда будут фамилия и имя латиницей, ИИН, дата рождения, пол, национальность и гражданство, анкета уйдёт на утверждение учебному отделу.'**
  String get studentUiPersonalIntro;

  /// No description provided for @studentUiMale.
  ///
  /// In ru, this message translates to:
  /// **'Мужской'**
  String get studentUiMale;

  /// No description provided for @studentUiFemale.
  ///
  /// In ru, this message translates to:
  /// **'Женский'**
  String get studentUiFemale;

  /// No description provided for @studentUiSingle.
  ///
  /// In ru, this message translates to:
  /// **'Не женат / не замужем'**
  String get studentUiSingle;

  /// No description provided for @studentUiMarried.
  ///
  /// In ru, this message translates to:
  /// **'Женат / замужем'**
  String get studentUiMarried;

  /// No description provided for @studentUiDivorced.
  ///
  /// In ru, this message translates to:
  /// **'Разведён / разведена'**
  String get studentUiDivorced;

  /// No description provided for @studentUiWidowed.
  ///
  /// In ru, this message translates to:
  /// **'Вдовец / вдова'**
  String get studentUiWidowed;

  /// No description provided for @studentUiIdentityCard.
  ///
  /// In ru, this message translates to:
  /// **'Удостоверение личности'**
  String get studentUiIdentityCard;

  /// No description provided for @studentUiPassport.
  ///
  /// In ru, this message translates to:
  /// **'Паспорт'**
  String get studentUiPassport;

  /// No description provided for @studentUiResidencePermit.
  ///
  /// In ru, this message translates to:
  /// **'Вид на жительство'**
  String get studentUiResidencePermit;

  /// No description provided for @studentUiBirthCertificate.
  ///
  /// In ru, this message translates to:
  /// **'Свидетельство о рождении'**
  String get studentUiBirthCertificate;

  /// No description provided for @studentUiOtherDocument.
  ///
  /// In ru, this message translates to:
  /// **'Другой документ'**
  String get studentUiOtherDocument;

  /// No description provided for @studentUiMother.
  ///
  /// In ru, this message translates to:
  /// **'Мама'**
  String get studentUiMother;

  /// No description provided for @studentUiFather.
  ///
  /// In ru, this message translates to:
  /// **'Папа'**
  String get studentUiFather;

  /// No description provided for @studentUiGuardian.
  ///
  /// In ru, this message translates to:
  /// **'Опекун'**
  String get studentUiGuardian;

  /// No description provided for @studentUiSpouse.
  ///
  /// In ru, this message translates to:
  /// **'Супруг(а)'**
  String get studentUiSpouse;

  /// No description provided for @studentUiRelative.
  ///
  /// In ru, this message translates to:
  /// **'Родственник'**
  String get studentUiRelative;

  /// No description provided for @studentUiOther.
  ///
  /// In ru, this message translates to:
  /// **'Другое'**
  String get studentUiOther;

  /// No description provided for @studentUiPlaceProvided.
  ///
  /// In ru, this message translates to:
  /// **'Место предоставлено'**
  String get studentUiPlaceProvided;

  /// No description provided for @studentUiKazakh.
  ///
  /// In ru, this message translates to:
  /// **'Казахский'**
  String get studentUiKazakh;

  /// No description provided for @studentUiRussian.
  ///
  /// In ru, this message translates to:
  /// **'Русский'**
  String get studentUiRussian;

  /// No description provided for @studentUiEnglish.
  ///
  /// In ru, this message translates to:
  /// **'Английский'**
  String get studentUiEnglish;

  /// No description provided for @studentUiEmptyRecord.
  ///
  /// In ru, this message translates to:
  /// **'Не заполнено'**
  String get studentUiEmptyRecord;

  /// No description provided for @studentUiIncompleteRecord.
  ///
  /// In ru, this message translates to:
  /// **'Заполнено частично'**
  String get studentUiIncompleteRecord;

  /// No description provided for @studentUiWaitingRecord.
  ///
  /// In ru, this message translates to:
  /// **'Ждёт утверждения учебным отделом'**
  String get studentUiWaitingRecord;

  /// No description provided for @studentUiVerifiedRecord.
  ///
  /// In ru, this message translates to:
  /// **'Проверено учебным отделом'**
  String get studentUiVerifiedRecord;

  /// No description provided for @studentUiSyllabusModule.
  ///
  /// In ru, this message translates to:
  /// **'УМКД'**
  String get studentUiSyllabusModule;

  /// No description provided for @studentUiSyllabiSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Силлабусы дисциплин'**
  String get studentUiSyllabiSubtitle;

  /// No description provided for @studentUiSyllabiLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить силлабусы'**
  String get studentUiSyllabiLoadFailed;

  /// No description provided for @studentUiNoSyllabi.
  ///
  /// In ru, this message translates to:
  /// **'Силлабусы не найдены'**
  String get studentUiNoSyllabi;

  /// No description provided for @studentUiSubject.
  ///
  /// In ru, this message translates to:
  /// **'Дисциплина'**
  String get studentUiSubject;

  /// No description provided for @studentUiSyllabusNotCreated.
  ///
  /// In ru, this message translates to:
  /// **'Силлабус для этой дисциплины ещё не создан'**
  String get studentUiSyllabusNotCreated;

  /// No description provided for @studentUiChooseEnrollment.
  ///
  /// In ru, this message translates to:
  /// **'Выберите тип зачисления'**
  String get studentUiChooseEnrollment;

  /// No description provided for @studentUiGeneralInfo.
  ///
  /// In ru, this message translates to:
  /// **'Общие сведения'**
  String get studentUiGeneralInfo;

  /// No description provided for @studentUiCurriculumExtract.
  ///
  /// In ru, this message translates to:
  /// **'Выписка из учебного плана'**
  String get studentUiCurriculumExtract;

  /// No description provided for @studentUiTeachers.
  ///
  /// In ru, this message translates to:
  /// **'Преподаватели'**
  String get studentUiTeachers;

  /// No description provided for @studentUiTeacher.
  ///
  /// In ru, this message translates to:
  /// **'Преподаватель'**
  String get studentUiTeacher;

  /// No description provided for @studentUiSyllabusAuthor.
  ///
  /// In ru, this message translates to:
  /// **'Автор силлабуса'**
  String get studentUiSyllabusAuthor;

  /// No description provided for @studentUiLearningOutcomes.
  ///
  /// In ru, this message translates to:
  /// **'Результаты обучения'**
  String get studentUiLearningOutcomes;

  /// No description provided for @studentUiLearningOutcome.
  ///
  /// In ru, this message translates to:
  /// **'Результат обучения'**
  String get studentUiLearningOutcome;

  /// No description provided for @studentUiAssessment.
  ///
  /// In ru, this message translates to:
  /// **'Оценивание'**
  String get studentUiAssessment;

  /// No description provided for @studentUiLiterature.
  ///
  /// In ru, this message translates to:
  /// **'Литература'**
  String get studentUiLiterature;

  /// No description provided for @studentUiExtraInfo.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные сведения'**
  String get studentUiExtraInfo;

  /// No description provided for @studentUiTopicPlan.
  ///
  /// In ru, this message translates to:
  /// **'Тематический план'**
  String get studentUiTopicPlan;

  /// No description provided for @studentUiSyllabusHeading.
  ///
  /// In ru, this message translates to:
  /// **'СИЛЛАБУС'**
  String get studentUiSyllabusHeading;

  /// No description provided for @studentUiCredits.
  ///
  /// In ru, this message translates to:
  /// **'Кредиты'**
  String get studentUiCredits;

  /// No description provided for @studentUiDeliveryFormat.
  ///
  /// In ru, this message translates to:
  /// **'Формат обучения'**
  String get studentUiDeliveryFormat;

  /// No description provided for @studentUiStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get studentUiStatus;

  /// No description provided for @studentUiVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия'**
  String get studentUiVersion;

  /// No description provided for @studentUiPrerequisites.
  ///
  /// In ru, this message translates to:
  /// **'Пререквизиты'**
  String get studentUiPrerequisites;

  /// No description provided for @studentUiPostrequisites.
  ///
  /// In ru, this message translates to:
  /// **'Постреквизиты'**
  String get studentUiPostrequisites;

  /// No description provided for @studentUiCourseAim.
  ///
  /// In ru, this message translates to:
  /// **'Цель и задачи дисциплины'**
  String get studentUiCourseAim;

  /// No description provided for @studentUiCourseDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание дисциплины'**
  String get studentUiCourseDescription;

  /// No description provided for @studentUiCompetencies.
  ///
  /// In ru, this message translates to:
  /// **'Компетенции'**
  String get studentUiCompetencies;

  /// No description provided for @studentUiAssessmentMethods.
  ///
  /// In ru, this message translates to:
  /// **'Методы оценивания'**
  String get studentUiAssessmentMethods;

  /// No description provided for @studentUiResearchTasks.
  ///
  /// In ru, this message translates to:
  /// **'Задания по исследовательским навыкам'**
  String get studentUiResearchTasks;

  /// No description provided for @studentUiTeachingApproaches.
  ///
  /// In ru, this message translates to:
  /// **'Методы и подходы к обучению'**
  String get studentUiTeachingApproaches;

  /// No description provided for @studentUiSpecialNeeds.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка обучающихся с особыми потребностями'**
  String get studentUiSpecialNeeds;

  /// No description provided for @studentUiCoursePolicy.
  ///
  /// In ru, this message translates to:
  /// **'Политика курса'**
  String get studentUiCoursePolicy;

  /// No description provided for @studentUiExtract.
  ///
  /// In ru, this message translates to:
  /// **'Выписка'**
  String get studentUiExtract;

  /// No description provided for @studentUiLectures.
  ///
  /// In ru, this message translates to:
  /// **'Лекции'**
  String get studentUiLectures;

  /// No description provided for @studentUiPractice.
  ///
  /// In ru, this message translates to:
  /// **'Практика'**
  String get studentUiPractice;

  /// No description provided for @studentUiLabs.
  ///
  /// In ru, this message translates to:
  /// **'Лабораторные'**
  String get studentUiLabs;

  /// No description provided for @studentUiLabAbbreviation.
  ///
  /// In ru, this message translates to:
  /// **'Лаб.'**
  String get studentUiLabAbbreviation;

  /// No description provided for @studentUiIndependentWithTeacher.
  ///
  /// In ru, this message translates to:
  /// **'СРОП'**
  String get studentUiIndependentWithTeacher;

  /// No description provided for @studentUiIndependentStudy.
  ///
  /// In ru, this message translates to:
  /// **'СРО'**
  String get studentUiIndependentStudy;

  /// No description provided for @studentUiHourLectures.
  ///
  /// In ru, this message translates to:
  /// **'Лекции'**
  String get studentUiHourLectures;

  /// No description provided for @studentUiHourPractice.
  ///
  /// In ru, this message translates to:
  /// **'Практика'**
  String get studentUiHourPractice;

  /// No description provided for @studentUiHourLabs.
  ///
  /// In ru, this message translates to:
  /// **'Лаб.'**
  String get studentUiHourLabs;

  /// No description provided for @studentUiHourSrop.
  ///
  /// In ru, this message translates to:
  /// **'СРОП'**
  String get studentUiHourSrop;

  /// No description provided for @studentUiHourSro.
  ///
  /// In ru, this message translates to:
  /// **'СРО'**
  String get studentUiHourSro;

  /// No description provided for @studentUiTotalHours.
  ///
  /// In ru, this message translates to:
  /// **'Всего часов'**
  String get studentUiTotalHours;

  /// No description provided for @studentUiMaxPoints.
  ///
  /// In ru, this message translates to:
  /// **'Макс. баллы'**
  String get studentUiMaxPoints;

  /// No description provided for @studentUiPracticalClasses.
  ///
  /// In ru, this message translates to:
  /// **'Практические занятия'**
  String get studentUiPracticalClasses;

  /// No description provided for @studentUiLaboratoryClasses.
  ///
  /// In ru, this message translates to:
  /// **'Лабораторные занятия'**
  String get studentUiLaboratoryClasses;

  /// No description provided for @studentUiIndependentWork.
  ///
  /// In ru, this message translates to:
  /// **'Самостоятельная работа (СРО)'**
  String get studentUiIndependentWork;

  /// No description provided for @studentUiTeacherGuidedWork.
  ///
  /// In ru, this message translates to:
  /// **'Работа с преподавателем (СРОП)'**
  String get studentUiTeacherGuidedWork;

  /// No description provided for @studentUiOtherClasses.
  ///
  /// In ru, this message translates to:
  /// **'Другие занятия'**
  String get studentUiOtherClasses;

  /// No description provided for @studentUiTeachingMethod.
  ///
  /// In ru, this message translates to:
  /// **'Метод обучения'**
  String get studentUiTeachingMethod;

  /// No description provided for @studentUiDeadline.
  ///
  /// In ru, this message translates to:
  /// **'Срок'**
  String get studentUiDeadline;

  /// No description provided for @studentUiSubmissionFormat.
  ///
  /// In ru, this message translates to:
  /// **'Форма сдачи'**
  String get studentUiSubmissionFormat;

  /// No description provided for @studentUiHours.
  ///
  /// In ru, this message translates to:
  /// **'Часы'**
  String get studentUiHours;

  /// No description provided for @studentUiUntitledTopic.
  ///
  /// In ru, this message translates to:
  /// **'Тема без названия'**
  String get studentUiUntitledTopic;

  /// No description provided for @studentUiResource.
  ///
  /// In ru, this message translates to:
  /// **'Ресурс'**
  String get studentUiResource;

  /// No description provided for @studentUiTopicMaterial.
  ///
  /// In ru, this message translates to:
  /// **'Материал к теме'**
  String get studentUiTopicMaterial;

  /// No description provided for @studentUiOpenMaterial.
  ///
  /// In ru, this message translates to:
  /// **'Открыть материал'**
  String get studentUiOpenMaterial;

  /// No description provided for @studentUiLinkFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть ссылку'**
  String get studentUiLinkFailed;

  /// No description provided for @studentUiSyllabusExpired.
  ///
  /// In ru, this message translates to:
  /// **'Сессия истекла. Войдите в приложение заново.'**
  String get studentUiSyllabusExpired;

  /// No description provided for @studentUiSyllabusForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к этому силлабусу.'**
  String get studentUiSyllabusForbidden;

  /// No description provided for @studentUiSyllabusNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Силлабус не найден. Возможно, он был удалён или перемещён.'**
  String get studentUiSyllabusNotFound;

  /// No description provided for @studentUiServerUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сервер временно недоступен. Попробуйте позже.'**
  String get studentUiServerUnavailable;

  /// No description provided for @studentUiRequestRejected.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не смог выполнить запрос.'**
  String get studentUiRequestRejected;

  /// No description provided for @studentUiNoInternet.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения с сервером. Проверьте интернет.'**
  String get studentUiNoInternet;

  /// No description provided for @studentUiRequestTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не ответил вовремя. Повторите попытку.'**
  String get studentUiRequestTimeout;

  /// No description provided for @studentUiRequestCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Запрос был отменён. Повторите попытку.'**
  String get studentUiRequestCancelled;

  /// No description provided for @studentUiInvalidResponse.
  ///
  /// In ru, this message translates to:
  /// **'Сервер вернул некорректные данные.'**
  String get studentUiInvalidResponse;

  /// No description provided for @studentUiSyllabusLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить силлабус.'**
  String get studentUiSyllabusLoadFailed;

  /// No description provided for @studentUiSectionEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В этом разделе пока нет данных'**
  String get studentUiSectionEmpty;

  /// No description provided for @studentUiInPerson.
  ///
  /// In ru, this message translates to:
  /// **'Очно'**
  String get studentUiInPerson;

  /// No description provided for @studentUiRemote.
  ///
  /// In ru, this message translates to:
  /// **'Дистанционно'**
  String get studentUiRemote;

  /// No description provided for @studentUiBlended.
  ///
  /// In ru, this message translates to:
  /// **'Смешанный'**
  String get studentUiBlended;

  /// No description provided for @studentUiDraft.
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get studentUiDraft;

  /// No description provided for @studentUiUnderReview.
  ///
  /// In ru, this message translates to:
  /// **'На проверке'**
  String get studentUiUnderReview;

  /// No description provided for @studentUiApproved.
  ///
  /// In ru, this message translates to:
  /// **'Утверждён'**
  String get studentUiApproved;

  /// No description provided for @studentUiReturned.
  ///
  /// In ru, this message translates to:
  /// **'Возвращён'**
  String get studentUiReturned;

  /// No description provided for @studentUiArchived.
  ///
  /// In ru, this message translates to:
  /// **'В архиве'**
  String get studentUiArchived;

  /// No description provided for @studentUiRequiredReading.
  ///
  /// In ru, this message translates to:
  /// **'Основная литература'**
  String get studentUiRequiredReading;

  /// No description provided for @studentUiFurtherReading.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительная литература'**
  String get studentUiFurtherReading;

  /// No description provided for @studentUiElectronicResource.
  ///
  /// In ru, this message translates to:
  /// **'Электронный ресурс'**
  String get studentUiElectronicResource;

  /// No description provided for @studentUiStudyMaterial.
  ///
  /// In ru, this message translates to:
  /// **'Учебный материал'**
  String get studentUiStudyMaterial;

  /// No description provided for @studentUiLessonMaterial.
  ///
  /// In ru, this message translates to:
  /// **'Материал занятия'**
  String get studentUiLessonMaterial;

  /// No description provided for @studentUiDemoMaterial.
  ///
  /// In ru, this message translates to:
  /// **'ДЕМО МАТЕРИАЛ'**
  String get studentUiDemoMaterial;

  /// No description provided for @studentUiAboutMaterial.
  ///
  /// In ru, this message translates to:
  /// **'О материале'**
  String get studentUiAboutMaterial;

  /// No description provided for @studentUiDemoMaterialDescription.
  ///
  /// In ru, this message translates to:
  /// **'Это пример оформления учебного материала. Здесь появятся конспект, материалы преподавателя и ссылки из силлабуса. Сейчас содержание заполнено демонстрационным текстом.'**
  String get studentUiDemoMaterialDescription;

  /// No description provided for @studentUiLessonGoals.
  ///
  /// In ru, this message translates to:
  /// **'Цели занятия'**
  String get studentUiLessonGoals;

  /// No description provided for @studentUiGoalConcepts.
  ///
  /// In ru, this message translates to:
  /// **'Разобраться в основных понятиях и терминах темы.'**
  String get studentUiGoalConcepts;

  /// No description provided for @studentUiGoalPractice.
  ///
  /// In ru, this message translates to:
  /// **'Увидеть, как теория применяется в учебной и практической работе.'**
  String get studentUiGoalPractice;

  /// No description provided for @studentUiGoalDiscussion.
  ///
  /// In ru, this message translates to:
  /// **'Подготовиться к обсуждению и проверочным вопросам.'**
  String get studentUiGoalDiscussion;

  /// No description provided for @studentUiNotes.
  ///
  /// In ru, this message translates to:
  /// **'Конспект'**
  String get studentUiNotes;

  /// No description provided for @studentUiKeyIdea.
  ///
  /// In ru, this message translates to:
  /// **'Ключевая идея'**
  String get studentUiKeyIdea;

  /// No description provided for @studentUiMaterialGuideTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как работать с материалом'**
  String get studentUiMaterialGuideTitle;

  /// No description provided for @studentUiMaterialGuide.
  ///
  /// In ru, this message translates to:
  /// **'Прочитайте краткий конспект, выпишите незнакомые термины и ответьте на вопросы ниже. На занятии обсудите примеры с преподавателем и уточните спорные моменты.'**
  String get studentUiMaterialGuide;

  /// No description provided for @studentUiFromSyllabus.
  ///
  /// In ru, this message translates to:
  /// **'Из силлабуса'**
  String get studentUiFromSyllabus;

  /// No description provided for @studentUiCheckYourself.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте себя'**
  String get studentUiCheckYourself;

  /// No description provided for @studentUiQuestionConcepts.
  ///
  /// In ru, this message translates to:
  /// **'Какие понятия в этой теме являются основными?'**
  String get studentUiQuestionConcepts;

  /// No description provided for @studentUiQuestionExample.
  ///
  /// In ru, this message translates to:
  /// **'Как объяснить идею темы на собственном примере?'**
  String get studentUiQuestionExample;

  /// No description provided for @studentUiQuestionFurther.
  ///
  /// In ru, this message translates to:
  /// **'Какие вопросы требуют дополнительного изучения?'**
  String get studentUiQuestionFurther;

  /// No description provided for @studentUiAssignment.
  ///
  /// In ru, this message translates to:
  /// **'Задание'**
  String get studentUiAssignment;

  /// No description provided for @studentUiDemoAssignment.
  ///
  /// In ru, this message translates to:
  /// **'Составьте краткий план темы и запишите три главных вывода. Подготовьте один пример для обсуждения на занятии.'**
  String get studentUiDemoAssignment;

  /// No description provided for @studentUiCurriculum.
  ///
  /// In ru, this message translates to:
  /// **'Индивидуальный учебный план'**
  String get studentUiCurriculum;

  /// No description provided for @studentUiCurriculumShort.
  ///
  /// In ru, this message translates to:
  /// **'ИУП'**
  String get studentUiCurriculumShort;

  /// No description provided for @studentUiCurriculumLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить индивидуальный учебный план'**
  String get studentUiCurriculumLoadFailed;

  /// No description provided for @studentUiCurriculumEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В индивидуальном учебном плане нет дисциплин'**
  String get studentUiCurriculumEmpty;

  /// No description provided for @studentUiSemesterEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Дисциплин нет'**
  String get studentUiSemesterEmpty;

  /// No description provided for @studentUiSemesterUnspecified.
  ///
  /// In ru, this message translates to:
  /// **'Семестр не указан'**
  String get studentUiSemesterUnspecified;

  /// No description provided for @studentUiCurrentSemester.
  ///
  /// In ru, this message translates to:
  /// **'Текущий семестр'**
  String get studentUiCurrentSemester;

  /// No description provided for @studentUiSyllabusNotApproved.
  ///
  /// In ru, this message translates to:
  /// **'Силлабус для этой дисциплины ещё не утверждён'**
  String get studentUiSyllabusNotApproved;

  /// No description provided for @studentUiChooseSyllabus.
  ///
  /// In ru, this message translates to:
  /// **'Выберите силлабус'**
  String get studentUiChooseSyllabus;

  /// No description provided for @studentUiOpenCurriculumSyllabus.
  ///
  /// In ru, this message translates to:
  /// **'Открыть силлабус'**
  String get studentUiOpenCurriculumSyllabus;

  /// No description provided for @studentUiNavigation.
  ///
  /// In ru, this message translates to:
  /// **'Основная навигация'**
  String get studentUiNavigation;

  /// No description provided for @studentUiStudentEntry.
  ///
  /// In ru, this message translates to:
  /// **'Вход в личный кабинет'**
  String get studentUiStudentEntry;

  /// No description provided for @studentUiLessonTypeUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Тип не указан'**
  String get studentUiLessonTypeUnknown;

  /// No description provided for @studentUiLecture.
  ///
  /// In ru, this message translates to:
  /// **'Лекция'**
  String get studentUiLecture;

  /// No description provided for @studentUiLaboratory.
  ///
  /// In ru, this message translates to:
  /// **'Лабораторная'**
  String get studentUiLaboratory;

  /// No description provided for @studentUiSeminar.
  ///
  /// In ru, this message translates to:
  /// **'Семинар'**
  String get studentUiSeminar;

  /// No description provided for @studentUiTorchOff.
  ///
  /// In ru, this message translates to:
  /// **'Выключить фонарик'**
  String get studentUiTorchOff;

  /// No description provided for @studentUiTorchOn.
  ///
  /// In ru, this message translates to:
  /// **'Включить фонарик'**
  String get studentUiTorchOn;

  /// No description provided for @studentUiPointCamera.
  ///
  /// In ru, this message translates to:
  /// **'Наведите камеру на QR-код в рамке'**
  String get studentUiPointCamera;

  /// No description provided for @studentUiReferencesPartial.
  ///
  /// In ru, this message translates to:
  /// **'Часть названий временно недоступна'**
  String get studentUiReferencesPartial;

  /// No description provided for @studentUiWeekDatesMissing.
  ///
  /// In ru, this message translates to:
  /// **'Даты недели недоступны'**
  String get studentUiWeekDatesMissing;

  /// No description provided for @studentUiIncompleteGrid.
  ///
  /// In ru, this message translates to:
  /// **'Сервер вернул неполную календарную сетку.'**
  String get studentUiIncompleteGrid;

  /// No description provided for @studentUiEmptyDayUnconfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить пустой день'**
  String get studentUiEmptyDayUnconfirmed;

  /// No description provided for @studentUiInvalidScheduleData.
  ///
  /// In ru, this message translates to:
  /// **'Часть расписания содержит некорректные данные о датах или группах.'**
  String get studentUiInvalidScheduleData;

  /// No description provided for @studentUiDayFree.
  ///
  /// In ru, this message translates to:
  /// **'На выбранный день расписание свободно.'**
  String get studentUiDayFree;

  /// No description provided for @studentUiScheduleForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к расписанию'**
  String get studentUiScheduleForbidden;

  /// No description provided for @studentUiWeekUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Недоступная учебная неделя'**
  String get studentUiWeekUnavailable;

  /// No description provided for @studentUiScheduleLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить расписание'**
  String get studentUiScheduleLoadFailed;

  /// No description provided for @studentUiScheduleHttpForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Сервер отклонил доступ (403).'**
  String get studentUiScheduleHttpForbidden;

  /// No description provided for @studentUiScheduleHttpInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Сервер отклонил параметры запроса (400).'**
  String get studentUiScheduleHttpInvalid;

  /// No description provided for @studentUiCheckConnectionRetry.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте подключение и повторите попытку.'**
  String get studentUiCheckConnectionRetry;

  /// No description provided for @studentUiLessonCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменено'**
  String get studentUiLessonCancelled;

  /// No description provided for @studentUiLessonMoved.
  ///
  /// In ru, this message translates to:
  /// **'Перенесено'**
  String get studentUiLessonMoved;

  /// No description provided for @studentUiSubjectLoading.
  ///
  /// In ru, this message translates to:
  /// **'Название загружается…'**
  String get studentUiSubjectLoading;

  /// No description provided for @studentUiSubjectReferencesUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Справочник дисциплин недоступен'**
  String get studentUiSubjectReferencesUnavailable;

  /// No description provided for @studentUiSubjectNameMissing.
  ///
  /// In ru, this message translates to:
  /// **'Название дисциплины не найдено'**
  String get studentUiSubjectNameMissing;

  /// No description provided for @studentUiRoomUnassigned.
  ///
  /// In ru, this message translates to:
  /// **'Аудитория не назначена'**
  String get studentUiRoomUnassigned;

  /// No description provided for @studentUiRoomLoading.
  ///
  /// In ru, this message translates to:
  /// **'Аудитория загружается…'**
  String get studentUiRoomLoading;

  /// No description provided for @studentUiRoomReferencesUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Справочник аудиторий недоступен'**
  String get studentUiRoomReferencesUnavailable;

  /// No description provided for @studentUiRoomMissing.
  ///
  /// In ru, this message translates to:
  /// **'Номер аудитории не найден'**
  String get studentUiRoomMissing;

  /// No description provided for @studentUiTeacherUnassigned.
  ///
  /// In ru, this message translates to:
  /// **'Преподаватель не назначен'**
  String get studentUiTeacherUnassigned;

  /// No description provided for @studentUiTeacherLoading.
  ///
  /// In ru, this message translates to:
  /// **'Преподаватель загружается…'**
  String get studentUiTeacherLoading;

  /// No description provided for @studentUiTeacherReferencesUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Справочник преподавателей недоступен'**
  String get studentUiTeacherReferencesUnavailable;

  /// No description provided for @studentUiTeacherMissing.
  ///
  /// In ru, this message translates to:
  /// **'Имя преподавателя не найдено'**
  String get studentUiTeacherMissing;

  /// No description provided for @studentUiGroupLoading.
  ///
  /// In ru, this message translates to:
  /// **'Название группы загружается…'**
  String get studentUiGroupLoading;

  /// No description provided for @studentUiGroupReferencesUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Справочник групп недоступен'**
  String get studentUiGroupReferencesUnavailable;

  /// No description provided for @studentUiGroupMissing.
  ///
  /// In ru, this message translates to:
  /// **'Название группы не найдено'**
  String get studentUiGroupMissing;

  /// No description provided for @studentUiStudyGroup.
  ///
  /// In ru, this message translates to:
  /// **'Учебная группа'**
  String get studentUiStudyGroup;

  /// No description provided for @studentUiAllSubgroups.
  ///
  /// In ru, this message translates to:
  /// **' · Все активные подгруппы'**
  String get studentUiAllSubgroups;

  /// No description provided for @studentUiSubgroup.
  ///
  /// In ru, this message translates to:
  /// **' · Подгруппа'**
  String get studentUiSubgroup;

  /// No description provided for @studentUiDateTime.
  ///
  /// In ru, this message translates to:
  /// **'Дата и время'**
  String get studentUiDateTime;

  /// No description provided for @studentUiRoom.
  ///
  /// In ru, this message translates to:
  /// **'Аудитория'**
  String get studentUiRoom;

  /// No description provided for @studentUiStudyGroups.
  ///
  /// In ru, this message translates to:
  /// **'Учебные группы'**
  String get studentUiStudyGroups;

  /// No description provided for @studentUiGroupsUnspecified.
  ///
  /// In ru, this message translates to:
  /// **'Группы не указаны'**
  String get studentUiGroupsUnspecified;

  /// No description provided for @studentUiSyllabusSearching.
  ///
  /// In ru, this message translates to:
  /// **'Ищем силлабус дисциплины…'**
  String get studentUiSyllabusSearching;

  /// No description provided for @studentUiMaterialsLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить УМКД'**
  String get studentUiMaterialsLoadFailed;

  /// No description provided for @studentUiSubjectSyllabusMissing.
  ///
  /// In ru, this message translates to:
  /// **'Для этой дисциплины силлабус не найден'**
  String get studentUiSubjectSyllabusMissing;

  /// No description provided for @studentUiMultipleSyllabi.
  ///
  /// In ru, this message translates to:
  /// **'Несколько вариантов. Выберите тип зачисления'**
  String get studentUiMultipleSyllabi;

  /// No description provided for @studentUiOpenSubjectSyllabus.
  ///
  /// In ru, this message translates to:
  /// **'Открыть силлабус дисциплины'**
  String get studentUiOpenSubjectSyllabus;

  /// No description provided for @studentUiLoginInvalidRequest.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте введённые данные.'**
  String get studentUiLoginInvalidRequest;

  /// No description provided for @studentUiLoginInvalidCredentials.
  ///
  /// In ru, this message translates to:
  /// **'Неверный логин или пароль.'**
  String get studentUiLoginInvalidCredentials;

  /// No description provided for @studentUiLoginForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Недостаточно прав для входа.'**
  String get studentUiLoginForbidden;

  /// No description provided for @studentUiLoginUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сервис авторизации недоступен.'**
  String get studentUiLoginUnavailable;

  /// No description provided for @studentUiLoginRateLimited.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Повторите вход немного позже.'**
  String get studentUiLoginRateLimited;

  /// No description provided for @studentUiLoginServer.
  ///
  /// In ru, this message translates to:
  /// **'Сервер временно недоступен. Повторите позже.'**
  String get studentUiLoginServer;

  /// No description provided for @studentUiLoginTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не ответил вовремя. Проверьте сеть.'**
  String get studentUiLoginTimeout;

  /// No description provided for @studentUiLoginConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет подключения к серверу UTS.'**
  String get studentUiLoginConnection;

  /// No description provided for @studentUiLoginTls.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось установить защищённое соединение.'**
  String get studentUiLoginTls;

  /// No description provided for @studentUiLoginInvalidResponse.
  ///
  /// In ru, this message translates to:
  /// **'Сервер вернул неподдерживаемый ответ.'**
  String get studentUiLoginInvalidResponse;

  /// No description provided for @studentUiLoginStudentOnly.
  ///
  /// In ru, this message translates to:
  /// **'Этот раздел доступен только студенческим учётным записям.'**
  String get studentUiLoginStudentOnly;

  /// No description provided for @studentUiLoginFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось выполнить вход. Повторите попытку.'**
  String get studentUiLoginFailed;

  /// No description provided for @studentUiLoginTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход в UTS'**
  String get studentUiLoginTitle;

  /// No description provided for @studentUiStudentAccount.
  ///
  /// In ru, this message translates to:
  /// **'Студенческий кабинет'**
  String get studentUiStudentAccount;

  /// No description provided for @studentUiLoginDescription.
  ///
  /// In ru, this message translates to:
  /// **'Используйте действующую учётную запись UTS.'**
  String get studentUiLoginDescription;

  /// No description provided for @studentUiEnterUsername.
  ///
  /// In ru, this message translates to:
  /// **'Введите логин'**
  String get studentUiEnterUsername;

  /// No description provided for @studentUiPassword.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get studentUiPassword;

  /// No description provided for @studentUiShowPassword.
  ///
  /// In ru, this message translates to:
  /// **'Показать пароль'**
  String get studentUiShowPassword;

  /// No description provided for @studentUiHidePassword.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть пароль'**
  String get studentUiHidePassword;

  /// No description provided for @studentUiEnterPassword.
  ///
  /// In ru, this message translates to:
  /// **'Введите пароль'**
  String get studentUiEnterPassword;

  /// No description provided for @studentUiSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get studentUiSignIn;

  /// No description provided for @studentUiRetrySessionCheck.
  ///
  /// In ru, this message translates to:
  /// **'Повторить проверку сессии'**
  String get studentUiRetrySessionCheck;

  /// No description provided for @studentUiLatinLastName.
  ///
  /// In ru, this message translates to:
  /// **'фамилия латиницей'**
  String get studentUiLatinLastName;

  /// No description provided for @studentUiLatinFirstName.
  ///
  /// In ru, this message translates to:
  /// **'имя латиницей'**
  String get studentUiLatinFirstName;

  /// No description provided for @studentUiLatinMiddleName.
  ///
  /// In ru, this message translates to:
  /// **'отчество латиницей'**
  String get studentUiLatinMiddleName;

  /// No description provided for @studentUiPreviousLastNameField.
  ///
  /// In ru, this message translates to:
  /// **'прежняя фамилия'**
  String get studentUiPreviousLastNameField;

  /// No description provided for @studentUiPreviousFirstNameField.
  ///
  /// In ru, this message translates to:
  /// **'прежнее имя'**
  String get studentUiPreviousFirstNameField;

  /// No description provided for @studentUiPreviousMiddleNameField.
  ///
  /// In ru, this message translates to:
  /// **'прежнее отчество'**
  String get studentUiPreviousMiddleNameField;

  /// No description provided for @studentUiBirthDateField.
  ///
  /// In ru, this message translates to:
  /// **'дата рождения'**
  String get studentUiBirthDateField;

  /// No description provided for @studentUiSexField.
  ///
  /// In ru, this message translates to:
  /// **'пол'**
  String get studentUiSexField;

  /// No description provided for @studentUiNationalityField.
  ///
  /// In ru, this message translates to:
  /// **'национальность'**
  String get studentUiNationalityField;

  /// No description provided for @studentUiCitizenshipField.
  ///
  /// In ru, this message translates to:
  /// **'гражданство'**
  String get studentUiCitizenshipField;

  /// No description provided for @studentUiMaritalStatusField.
  ///
  /// In ru, this message translates to:
  /// **'семейное положение'**
  String get studentUiMaritalStatusField;

  /// No description provided for @studentUiArrivalCountryField.
  ///
  /// In ru, this message translates to:
  /// **'страна приезда'**
  String get studentUiArrivalCountryField;

  /// No description provided for @studentUiArrivalRegionField.
  ///
  /// In ru, this message translates to:
  /// **'регион приезда'**
  String get studentUiArrivalRegionField;

  /// No description provided for @studentUiBirthplaceField.
  ///
  /// In ru, this message translates to:
  /// **'место рождения'**
  String get studentUiBirthplaceField;

  /// No description provided for @studentUiRegisteredLocality.
  ///
  /// In ru, this message translates to:
  /// **'населённый пункт прописки'**
  String get studentUiRegisteredLocality;

  /// No description provided for @studentUiRegisteredAddress.
  ///
  /// In ru, this message translates to:
  /// **'адрес прописки'**
  String get studentUiRegisteredAddress;

  /// No description provided for @studentUiDocumentKindField.
  ///
  /// In ru, this message translates to:
  /// **'вид документа'**
  String get studentUiDocumentKindField;

  /// No description provided for @studentUiDocumentNumberField.
  ///
  /// In ru, this message translates to:
  /// **'номер документа'**
  String get studentUiDocumentNumberField;

  /// No description provided for @studentUiSeriesField.
  ///
  /// In ru, this message translates to:
  /// **'серия'**
  String get studentUiSeriesField;

  /// No description provided for @studentUiIssueDateField.
  ///
  /// In ru, this message translates to:
  /// **'дата выдачи'**
  String get studentUiIssueDateField;

  /// No description provided for @studentUiValidityField.
  ///
  /// In ru, this message translates to:
  /// **'срок действия'**
  String get studentUiValidityField;

  /// No description provided for @studentUiIssuerField.
  ///
  /// In ru, this message translates to:
  /// **'кем выдан'**
  String get studentUiIssuerField;

  /// No description provided for @studentUiEmailField.
  ///
  /// In ru, this message translates to:
  /// **'электронная почта'**
  String get studentUiEmailField;

  /// No description provided for @studentUiOtherEmailField.
  ///
  /// In ru, this message translates to:
  /// **'доп. почта'**
  String get studentUiOtherEmailField;

  /// No description provided for @studentUiOtherPhoneField.
  ///
  /// In ru, this message translates to:
  /// **'доп. телефон'**
  String get studentUiOtherPhoneField;

  /// No description provided for @studentUiHomePhoneField.
  ///
  /// In ru, this message translates to:
  /// **'домашний телефон'**
  String get studentUiHomePhoneField;

  /// No description provided for @studentUiResidentialLocality.
  ///
  /// In ru, this message translates to:
  /// **'населённый пункт проживания'**
  String get studentUiResidentialLocality;

  /// No description provided for @studentUiResidentialAddress.
  ///
  /// In ru, this message translates to:
  /// **'адрес проживания'**
  String get studentUiResidentialAddress;

  /// No description provided for @studentUiContactPersonsField.
  ///
  /// In ru, this message translates to:
  /// **'контактные лица'**
  String get studentUiContactPersonsField;

  /// No description provided for @studentUiDormitoryField.
  ///
  /// In ru, this message translates to:
  /// **'общежитие'**
  String get studentUiDormitoryField;

  /// No description provided for @studentUiApprovalMissing.
  ///
  /// In ru, this message translates to:
  /// **'{intro} Сейчас не хватает: {fields}.'**
  String studentUiApprovalMissing(String intro, String fields);

  /// No description provided for @studentUiExistingNumber.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас указан {value}. Пустое поле его не меняет.'**
  String studentUiExistingNumber(String value);

  /// No description provided for @studentUiGrantType.
  ///
  /// In ru, this message translates to:
  /// **'Грант: {value}'**
  String studentUiGrantType(String value);

  /// No description provided for @studentUiVerifiedOn.
  ///
  /// In ru, this message translates to:
  /// **'Утверждено {date}'**
  String studentUiVerifiedOn(String date);

  /// No description provided for @studentUiReply.
  ///
  /// In ru, this message translates to:
  /// **'Ответ: {text}'**
  String studentUiReply(String text);

  /// No description provided for @studentUiMaxContacts.
  ///
  /// In ru, this message translates to:
  /// **'Не больше {count} контактных лиц.'**
  String studentUiMaxContacts(int count);

  /// No description provided for @studentUiInvalidIin.
  ///
  /// In ru, this message translates to:
  /// **'Некорректный ИИН. Проверьте введённые цифры.'**
  String get studentUiInvalidIin;

  /// No description provided for @studentUiIinMismatch.
  ///
  /// In ru, this message translates to:
  /// **'ИИН не соответствует дате рождения или полу. Проверьте эти данные.'**
  String get studentUiIinMismatch;

  /// No description provided for @studentUiIinTaken.
  ///
  /// In ru, this message translates to:
  /// **'Этот ИИН уже указан в другой проверенной анкете.'**
  String get studentUiIinTaken;

  /// No description provided for @studentUiCheckFields.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте заполнение полей.'**
  String get studentUiCheckFields;

  /// No description provided for @studentUiTooManyNotes.
  ///
  /// In ru, this message translates to:
  /// **'Уже отправлено три обращения. Дождитесь ответа учебного отдела.'**
  String get studentUiTooManyNotes;

  /// No description provided for @studentUiActionForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Недостаточно прав для этого действия.'**
  String get studentUiActionForbidden;

  /// No description provided for @studentUiSaveFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить. Попробуйте ещё раз.'**
  String get studentUiSaveFailed;

  /// No description provided for @studentUiInvalidFields.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте поля: {fields}.'**
  String studentUiInvalidFields(String fields);

  /// No description provided for @studentUiCreditCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} кредит} few{{count} кредита} many{{count} кредитов} other{{count} кредита}}'**
  String studentUiCreditCount(num count);

  /// No description provided for @studentUiSectionCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} раздел} few{{count} раздела} many{{count} разделов} other{{count} раздела}}'**
  String studentUiSectionCount(int count);

  /// No description provided for @studentUiDisciplineCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} дисциплина} few{{count} дисциплины} many{{count} дисциплин} other{{count} дисциплины}}'**
  String studentUiDisciplineCount(int count);

  /// No description provided for @studentUiSemesterNumber.
  ///
  /// In ru, this message translates to:
  /// **'{number} семестр'**
  String studentUiSemesterNumber(String number);

  /// No description provided for @studentUiCreditValue.
  ///
  /// In ru, this message translates to:
  /// **'Кредиты: {value}'**
  String studentUiCreditValue(String value);

  /// No description provided for @studentUiWeekLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить неделю. Проверьте подключение.'**
  String get studentUiWeekLoadFailed;

  /// No description provided for @studentUiWeekHttpFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить неделю (HTTP {status})'**
  String studentUiWeekHttpFailed(int status);

  /// No description provided for @studentUiSemesterHeader.
  ///
  /// In ru, this message translates to:
  /// **'Семестры: {value}'**
  String studentUiSemesterHeader(String value);

  /// No description provided for @studentUiVersionValue.
  ///
  /// In ru, this message translates to:
  /// **'Версия {value}'**
  String studentUiVersionValue(String value);

  /// No description provided for @studentUiYearNumber.
  ///
  /// In ru, this message translates to:
  /// **'{value} курс'**
  String studentUiYearNumber(String value);

  /// No description provided for @studentUiAssessmentForm.
  ///
  /// In ru, this message translates to:
  /// **'Форма контроля: {value}'**
  String studentUiAssessmentForm(String value);

  /// No description provided for @studentUiWeekRange.
  ///
  /// In ru, this message translates to:
  /// **'Недели {from}–{to}'**
  String studentUiWeekRange(String from, String to);

  /// No description provided for @studentUiWeekNumber.
  ///
  /// In ru, this message translates to:
  /// **'{value}-я неделя'**
  String studentUiWeekNumber(String value);

  /// No description provided for @studentUiHourValue.
  ///
  /// In ru, this message translates to:
  /// **'{value} ч.'**
  String studentUiHourValue(String value);

  /// No description provided for @studentUiSemesterCredits.
  ///
  /// In ru, this message translates to:
  /// **'{semester} · {credits}'**
  String studentUiSemesterCredits(String semester, String credits);

  /// No description provided for @studentUiVariant.
  ///
  /// In ru, this message translates to:
  /// **'Вариант {number}'**
  String studentUiVariant(String number);

  /// No description provided for @studentUiTopicOverview.
  ///
  /// In ru, this message translates to:
  /// **'Тема «{title}» рассматривается через основные определения, примеры и последовательность работы. Сначала изучите понятия, затем сопоставьте подходы и сформулируйте собственный вывод.'**
  String studentUiTopicOverview(String title);

  /// No description provided for @studentUiDeadlineValue.
  ///
  /// In ru, this message translates to:
  /// **'Срок: {value}'**
  String studentUiDeadlineValue(String value);

  /// No description provided for @studentUiSyllabusNumber.
  ///
  /// In ru, this message translates to:
  /// **'Силлабус {number}'**
  String studentUiSyllabusNumber(String number);

  /// No description provided for @studentUiToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get studentUiToday;

  /// No description provided for @studentUiTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get studentUiTomorrow;

  /// No description provided for @studentUiLessonSlot.
  ///
  /// In ru, this message translates to:
  /// **'Пара №{number}'**
  String studentUiLessonSlot(String number);

  /// No description provided for @studentUiCurriculumSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Дисциплины и часы'**
  String get studentUiCurriculumSubtitle;

  /// No description provided for @acTitle.
  ///
  /// In ru, this message translates to:
  /// **'Академический календарь'**
  String get acTitle;

  /// No description provided for @acSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Периоды и важные даты'**
  String get acSubtitle;

  /// No description provided for @acToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get acToday;

  /// No description provided for @acStartsIn.
  ///
  /// In ru, this message translates to:
  /// **'До начала — {days}'**
  String acStartsIn(String days);

  /// No description provided for @acMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get acMonth;

  /// No description provided for @acYear.
  ///
  /// In ru, this message translates to:
  /// **'Год'**
  String get acYear;

  /// No description provided for @acList.
  ///
  /// In ru, this message translates to:
  /// **'Список'**
  String get acList;

  /// No description provided for @acCalendar.
  ///
  /// In ru, this message translates to:
  /// **'Календарь'**
  String get acCalendar;

  /// No description provided for @acNoYears.
  ///
  /// In ru, this message translates to:
  /// **'Учебные годы недоступны'**
  String get acNoYears;

  /// No description provided for @acUnnamedYear.
  ///
  /// In ru, this message translates to:
  /// **'Название года недоступно ({number})'**
  String acUnnamedYear(String number);

  /// No description provided for @acEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Опубликованный календарь пока не содержит периодов'**
  String get acEmpty;

  /// No description provided for @acNoEvents.
  ///
  /// In ru, this message translates to:
  /// **'На эту дату нет периодов и исключений'**
  String get acNoEvents;

  /// No description provided for @acNoCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Текущих и предстоящих периодов нет'**
  String get acNoCurrent;

  /// No description provided for @acCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас'**
  String get acCurrent;

  /// No description provided for @acUpcoming.
  ///
  /// In ru, this message translates to:
  /// **'Предстоящие'**
  String get acUpcoming;

  /// No description provided for @acPast.
  ///
  /// In ru, this message translates to:
  /// **'Завершённые'**
  String get acPast;

  /// No description provided for @acDays.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} день} few{{count} дня} many{{count} дней} other{{count} дня}}'**
  String acDays(int count);

  /// No description provided for @acRemaining.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{До окончания — {count} день} few{До окончания — {count} дня} many{До окончания — {count} дней} other{До окончания — {count} дня}}'**
  String acRemaining(int count);

  /// No description provided for @acWeek.
  ///
  /// In ru, this message translates to:
  /// **'Учебная неделя: {number}'**
  String acWeek(String number);

  /// No description provided for @acSemester.
  ///
  /// In ru, this message translates to:
  /// **'Семестр {number}'**
  String acSemester(String number);

  /// No description provided for @acNoTerm.
  ///
  /// In ru, this message translates to:
  /// **'Без семестра'**
  String get acNoTerm;

  /// No description provided for @acAllTypes.
  ///
  /// In ru, this message translates to:
  /// **'Все типы'**
  String get acAllTypes;

  /// No description provided for @acAllTerms.
  ///
  /// In ru, this message translates to:
  /// **'Все семестры'**
  String get acAllTerms;

  /// No description provided for @acUnknownType.
  ///
  /// In ru, this message translates to:
  /// **'Неизвестный тип ({id})'**
  String acUnknownType(String id);

  /// No description provided for @acInactive.
  ///
  /// In ru, this message translates to:
  /// **'Неактивен'**
  String get acInactive;

  /// No description provided for @acExceptions.
  ///
  /// In ru, this message translates to:
  /// **'Исключения'**
  String get acExceptions;

  /// No description provided for @acException.
  ///
  /// In ru, this message translates to:
  /// **'Исключение в учебном календаре'**
  String get acException;

  /// No description provided for @acVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия {number}'**
  String acVersion(String number);

  /// No description provided for @acTypesError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить справочник типов периодов'**
  String get acTypesError;

  /// No description provided for @acInvalidRequest.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось запросить выбранный учебный год'**
  String get acInvalidRequest;

  /// No description provided for @acUnauthorized.
  ///
  /// In ru, this message translates to:
  /// **'Сессия завершена. Войдите снова'**
  String get acUnauthorized;

  /// No description provided for @acUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Календарь недоступен мобильному приложению'**
  String get acUnavailable;

  /// No description provided for @acUnassigned.
  ///
  /// In ru, this message translates to:
  /// **'На этот учебный год нет назначенного опубликованного календаря'**
  String get acUnassigned;

  /// No description provided for @acGroup.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить учебную группу. Обратитесь в университет'**
  String get acGroup;

  /// No description provided for @acRateLimit.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много запросов. Повторите позже'**
  String get acRateLimit;

  /// No description provided for @acServer.
  ///
  /// In ru, this message translates to:
  /// **'Временная ошибка сервера. Повторите позже'**
  String get acServer;

  /// No description provided for @acOffline.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения с интернетом'**
  String get acOffline;

  /// No description provided for @acTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не ответил вовремя'**
  String get acTimeout;

  /// No description provided for @acMalformed.
  ///
  /// In ru, this message translates to:
  /// **'Сервер вернул некорректные данные календаря'**
  String get acMalformed;

  /// No description provided for @acError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить календарь'**
  String get acError;

  /// No description provided for @acWarningMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Даты периода и семестра различаются'**
  String get acWarningMismatch;

  /// No description provided for @acWarningInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Учебные недели одного из семестров недоступны'**
  String get acWarningInvalid;

  /// No description provided for @acWarningCoverage.
  ///
  /// In ru, this message translates to:
  /// **'Учебные недели покрывают не весь семестр'**
  String get acWarningCoverage;

  /// No description provided for @acPreviousMonth.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущий месяц'**
  String get acPreviousMonth;

  /// No description provided for @acNextMonth.
  ///
  /// In ru, this message translates to:
  /// **'Следующий месяц'**
  String get acNextMonth;

  /// No description provided for @acNoMatches.
  ///
  /// In ru, this message translates to:
  /// **'Нет периодов с выбранными фильтрами'**
  String get acNoMatches;

  /// No description provided for @acLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка календаря'**
  String get acLoading;

  /// No description provided for @acLegend.
  ///
  /// In ru, this message translates to:
  /// **'Типы периодов'**
  String get acLegend;

  /// No description provided for @acTypeFilter.
  ///
  /// In ru, this message translates to:
  /// **'Тип периода'**
  String get acTypeFilter;

  /// No description provided for @acTermFilter.
  ///
  /// In ru, this message translates to:
  /// **'Семестр'**
  String get acTermFilter;

  /// No description provided for @contactsPlacesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Наши корпуса'**
  String get contactsPlacesTitle;

  /// No description provided for @contactsPhonesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Телефоны университета'**
  String get contactsPhonesTitle;

  /// No description provided for @contactsCall.
  ///
  /// In ru, this message translates to:
  /// **'Позвонить'**
  String get contactsCall;

  /// No description provided for @contactsOpenMap.
  ///
  /// In ru, this message translates to:
  /// **'Открыть на карте'**
  String get contactsOpenMap;

  /// No description provided for @contactsOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть приложение'**
  String get contactsOpenFailed;

  /// No description provided for @catalogShowFilters.
  ///
  /// In ru, this message translates to:
  /// **'Показать фильтры'**
  String get catalogShowFilters;

  /// No description provided for @catalogHideFilters.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть фильтры'**
  String get catalogHideFilters;

  /// No description provided for @scheduleSettingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки расписания'**
  String get scheduleSettingsTitle;

  /// No description provided for @schedulePreviousWeek.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущая неделя'**
  String get schedulePreviousWeek;

  /// No description provided for @scheduleNextWeek.
  ///
  /// In ru, this message translates to:
  /// **'Следующая неделя'**
  String get scheduleNextWeek;

  /// No description provided for @admissionDraftHeading.
  ///
  /// In ru, this message translates to:
  /// **'Онлайн заявка'**
  String get admissionDraftHeading;

  /// No description provided for @admissionDraftSessionNotice.
  ///
  /// In ru, this message translates to:
  /// **'Незавершённая анкета доступна, пока приложение открыто. Если полностью закрыть приложение до отправки, анкету нужно будет заполнить заново.'**
  String get admissionDraftSessionNotice;

  /// No description provided for @admissionShowLogin.
  ///
  /// In ru, this message translates to:
  /// **'Показать логин'**
  String get admissionShowLogin;

  /// No description provided for @admissionCopyLogin.
  ///
  /// In ru, this message translates to:
  /// **'Копировать логин'**
  String get admissionCopyLogin;

  /// No description provided for @admissionLocalStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус заявки'**
  String get admissionLocalStatus;

  /// No description provided for @admissionAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Принята'**
  String get admissionAccepted;

  /// No description provided for @admissionAwaitFeedback.
  ///
  /// In ru, this message translates to:
  /// **'Заявка принята. Ожидайте обратной связи из call-центра.'**
  String get admissionAwaitFeedback;

  /// No description provided for @admissionDraftIntro.
  ///
  /// In ru, this message translates to:
  /// **'Выберите образовательную программу и заполните личную карточку.'**
  String get admissionDraftIntro;

  /// No description provided for @admissionPersonalCard.
  ///
  /// In ru, this message translates to:
  /// **'Личная карточка'**
  String get admissionPersonalCard;

  /// No description provided for @admissionPaidContract.
  ///
  /// In ru, this message translates to:
  /// **'Договор на оказание платных услуг'**
  String get admissionPaidContract;

  /// No description provided for @admissionContractUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Договор пока недоступен'**
  String get admissionContractUnavailable;

  /// No description provided for @contractUnpublished.
  ///
  /// In ru, this message translates to:
  /// **'Договор пока не опубликован приёмной комиссией'**
  String get contractUnpublished;

  /// No description provided for @contractInvalidPdf.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать PDF. Загрузите договор повторно.'**
  String get contractInvalidPdf;

  /// No description provided for @contractBytes.
  ///
  /// In ru, this message translates to:
  /// **'{size} байт'**
  String contractBytes(String size);

  /// No description provided for @admissionDocumentDownloadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить файл'**
  String get admissionDocumentDownloadError;

  /// No description provided for @admissionTemplateMissing.
  ///
  /// In ru, this message translates to:
  /// **'Файл отсутствует на сервере'**
  String get admissionTemplateMissing;

  /// No description provided for @admissionSendApplication.
  ///
  /// In ru, this message translates to:
  /// **'Отправить заявку'**
  String get admissionSendApplication;

  /// No description provided for @admissionDraftLocalNotice.
  ///
  /// In ru, this message translates to:
  /// **'Черновик хранится только на этом устройстве. Данные ещё не отправлены в университет.'**
  String get admissionDraftLocalNotice;

  /// No description provided for @admissionDraftProgress.
  ///
  /// In ru, this message translates to:
  /// **'Заполнено: {completed} из 16'**
  String admissionDraftProgress(int completed);

  /// No description provided for @admissionDraftStep.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {step} из {total}'**
  String admissionDraftStep(int step, int total);

  /// No description provided for @admissionDraftSelectProgram.
  ///
  /// In ru, this message translates to:
  /// **'Выберите образовательную программу'**
  String get admissionDraftSelectProgram;

  /// No description provided for @admissionDraftProgramsError.
  ///
  /// In ru, this message translates to:
  /// **'Список программ сейчас недоступен. Личную карточку можно заполнить отдельно.'**
  String get admissionDraftProgramsError;

  /// No description provided for @admissionDraftProgramsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Программы пока не опубликованы'**
  String get admissionDraftProgramsEmpty;

  /// No description provided for @admissionDraftMorePrograms.
  ///
  /// In ru, this message translates to:
  /// **'Загрузить ещё программы'**
  String get admissionDraftMorePrograms;

  /// No description provided for @admissionDraftLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть данные заявки.'**
  String get admissionDraftLoadError;

  /// No description provided for @admissionDraftSaveError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить данные. Попробуйте ещё раз.'**
  String get admissionDraftSaveError;

  /// No description provided for @admissionDraftSaved.
  ///
  /// In ru, this message translates to:
  /// **'Анкета сохранена'**
  String get admissionDraftSaved;

  /// No description provided for @admissionApplicationsHistory.
  ///
  /// In ru, this message translates to:
  /// **'Моя заявка'**
  String get admissionApplicationsHistory;

  /// No description provided for @admissionSaveToHistory.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить в историю'**
  String get admissionSaveToHistory;

  /// No description provided for @admissionApplicationsHistoryEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Сохранённых заявок пока нет.'**
  String get admissionApplicationsHistoryEmpty;

  /// No description provided for @admissionDraftSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить анкету'**
  String get admissionDraftSave;

  /// No description provided for @admissionDraftFinish.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get admissionDraftFinish;

  /// No description provided for @admissionDraftEdit.
  ///
  /// In ru, this message translates to:
  /// **'Заполнить или продолжить'**
  String get admissionDraftEdit;

  /// No description provided for @admissionDraftReady.
  ///
  /// In ru, this message translates to:
  /// **'Карточка заполнена'**
  String get admissionDraftReady;

  /// No description provided for @admissionDraftContractHint.
  ///
  /// In ru, this message translates to:
  /// **'Данные для подготовки договора'**
  String get admissionDraftContractHint;

  /// No description provided for @admissionDraftSubmitHint.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте готовность документов'**
  String get admissionDraftSubmitHint;

  /// No description provided for @admissionDraftContractPending.
  ///
  /// In ru, this message translates to:
  /// **'Официальный бланк договора будет добавлен позже. Сейчас можно подготовить личную карточку и выбрать программу.'**
  String get admissionDraftContractPending;

  /// No description provided for @admissionDraftSendingPending.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте данные перед отправкой заявки в университет.'**
  String get admissionDraftSendingPending;

  /// No description provided for @admissionLegacy.
  ///
  /// In ru, this message translates to:
  /// **'Заявка сохранена только на устройстве. Проверьте анкету, выберите программу и подтвердите отправку.'**
  String get admissionLegacy;

  /// No description provided for @admissionSubmitted.
  ///
  /// In ru, this message translates to:
  /// **'Отправлена'**
  String get admissionSubmitted;

  /// No description provided for @admissionRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонена'**
  String get admissionRejected;

  /// No description provided for @admissionRejectedBody.
  ///
  /// In ru, this message translates to:
  /// **'Заявка отклонена. Заполните анкету заново и отправьте новую заявку.'**
  String get admissionRejectedBody;

  /// No description provided for @admissionRestart.
  ///
  /// In ru, this message translates to:
  /// **'Заполнить заново'**
  String get admissionRestart;

  /// No description provided for @admissionBadFields.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте поля анкеты, программу и ознакомление с договором.'**
  String get admissionBadFields;

  /// No description provided for @admissionMissing.
  ///
  /// In ru, this message translates to:
  /// **'Заявка с этими данными доступа не найдена.'**
  String get admissionMissing;

  /// No description provided for @admissionConflict.
  ///
  /// In ru, this message translates to:
  /// **'В этом году уже есть активная заявка на этот ИИН.'**
  String get admissionConflict;

  /// No description provided for @admissionAlreadyCreatedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заявка уже создана'**
  String get admissionAlreadyCreatedTitle;

  /// No description provided for @admissionAlreadyCreatedBody.
  ///
  /// In ru, this message translates to:
  /// **'Анкета уже создана. Дождитесь ответа по ней.'**
  String get admissionAlreadyCreatedBody;

  /// No description provided for @admissionRate.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много запросов. Повторите позже.'**
  String get admissionRate;

  /// No description provided for @admissionUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Защищённое хранилище временно недоступно.'**
  String get admissionUnavailable;

  /// No description provided for @admissionNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось получить подтверждение сервера. Повторите попытку.'**
  String get admissionNetwork;

  /// No description provided for @admissionPending.
  ///
  /// In ru, this message translates to:
  /// **'Отправка не подтверждена. Повторите тот же запрос.'**
  String get admissionPending;

  /// No description provided for @admissionUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Обновлено'**
  String get admissionUpdated;

  /// No description provided for @admissionDraftChecklistProgram.
  ///
  /// In ru, this message translates to:
  /// **'Образовательная программа выбрана'**
  String get admissionDraftChecklistProgram;

  /// No description provided for @admissionDraftChecklistCard.
  ///
  /// In ru, this message translates to:
  /// **'Личная карточка заполнена'**
  String get admissionDraftChecklistCard;

  /// No description provided for @admissionDraftChecklistContract.
  ///
  /// In ru, this message translates to:
  /// **'Официальный бланк договора'**
  String get admissionDraftChecklistContract;

  /// No description provided for @admissionDraftNotReady.
  ///
  /// In ru, this message translates to:
  /// **'Ещё не готово'**
  String get admissionDraftNotReady;

  /// No description provided for @admissionDraftClear.
  ///
  /// In ru, this message translates to:
  /// **'Очистить данные'**
  String get admissionDraftClear;

  /// No description provided for @admissionDraftClearQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Очистить данные заявки?'**
  String get admissionDraftClearQuestion;

  /// No description provided for @admissionDraftClearBody.
  ///
  /// In ru, this message translates to:
  /// **'Выбранная программа и заполненная личная карточка будут удалены.'**
  String get admissionDraftClearBody;

  /// No description provided for @admissionDraftCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get admissionDraftCancel;

  /// No description provided for @admissionDraftDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get admissionDraftDelete;

  /// No description provided for @admissionDraftClose.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get admissionDraftClose;

  /// No description provided for @admissionDraftDiscardTitle.
  ///
  /// In ru, this message translates to:
  /// **'Изменения не сохранены'**
  String get admissionDraftDiscardTitle;

  /// No description provided for @admissionDraftDiscardBody.
  ///
  /// In ru, this message translates to:
  /// **'Вернитесь к заполнению или закройте карточку без сохранения последних изменений.'**
  String get admissionDraftDiscardBody;

  /// No description provided for @admissionDraftContinueEditing.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить заполнение'**
  String get admissionDraftContinueEditing;

  /// No description provided for @admissionDraftDiscard.
  ///
  /// In ru, this message translates to:
  /// **'Не сохранять'**
  String get admissionDraftDiscard;

  /// No description provided for @admissionDraftPersonalStep.
  ///
  /// In ru, this message translates to:
  /// **'Личные данные'**
  String get admissionDraftPersonalStep;

  /// No description provided for @admissionDraftIdentityStep.
  ///
  /// In ru, this message translates to:
  /// **'Удостоверение личности'**
  String get admissionDraftIdentityStep;

  /// No description provided for @admissionDraftEducationStep.
  ///
  /// In ru, this message translates to:
  /// **'Образование и контакты'**
  String get admissionDraftEducationStep;

  /// No description provided for @admissionDraftParentsStep.
  ///
  /// In ru, this message translates to:
  /// **'Сведения о родителях'**
  String get admissionDraftParentsStep;

  /// No description provided for @admissionDraftSocialStep.
  ///
  /// In ru, this message translates to:
  /// **'Социальный статус'**
  String get admissionDraftSocialStep;

  /// No description provided for @admissionDraftLastName.
  ///
  /// In ru, this message translates to:
  /// **'Фамилия'**
  String get admissionDraftLastName;

  /// No description provided for @admissionDraftFirstName.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get admissionDraftFirstName;

  /// No description provided for @admissionDraftMiddleName.
  ///
  /// In ru, this message translates to:
  /// **'Отчество'**
  String get admissionDraftMiddleName;

  /// No description provided for @admissionDraftNoMiddleName.
  ///
  /// In ru, this message translates to:
  /// **'Нет отчества'**
  String get admissionDraftNoMiddleName;

  /// No description provided for @admissionDraftGender.
  ///
  /// In ru, this message translates to:
  /// **'Пол'**
  String get admissionDraftGender;

  /// No description provided for @admissionDraftMale.
  ///
  /// In ru, this message translates to:
  /// **'Мужской'**
  String get admissionDraftMale;

  /// No description provided for @admissionDraftFemale.
  ///
  /// In ru, this message translates to:
  /// **'Женский'**
  String get admissionDraftFemale;

  /// No description provided for @admissionDraftBirthDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата рождения'**
  String get admissionDraftBirthDate;

  /// No description provided for @admissionDraftNationality.
  ///
  /// In ru, this message translates to:
  /// **'Национальность'**
  String get admissionDraftNationality;

  /// No description provided for @admissionDraftCitizenship.
  ///
  /// In ru, this message translates to:
  /// **'Гражданство'**
  String get admissionDraftCitizenship;

  /// No description provided for @admissionDraftIdentityNumber.
  ///
  /// In ru, this message translates to:
  /// **'Номер удостоверения личности'**
  String get admissionDraftIdentityNumber;

  /// No description provided for @admissionDraftIdentityIssuer.
  ///
  /// In ru, this message translates to:
  /// **'Кем выдано'**
  String get admissionDraftIdentityIssuer;

  /// No description provided for @admissionDraftIdentityDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата выдачи'**
  String get admissionDraftIdentityDate;

  /// No description provided for @admissionDraftIin.
  ///
  /// In ru, this message translates to:
  /// **'ИИН'**
  String get admissionDraftIin;

  /// No description provided for @admissionDraftInstitution.
  ///
  /// In ru, this message translates to:
  /// **'Какое учебное заведение окончили'**
  String get admissionDraftInstitution;

  /// No description provided for @admissionDraftGraduationYear.
  ///
  /// In ru, this message translates to:
  /// **'Год окончания'**
  String get admissionDraftGraduationYear;

  /// No description provided for @admissionDraftStudyLanguage.
  ///
  /// In ru, this message translates to:
  /// **'Язык обучения'**
  String get admissionDraftStudyLanguage;

  /// No description provided for @admissionDraftKazakh.
  ///
  /// In ru, this message translates to:
  /// **'Казахский'**
  String get admissionDraftKazakh;

  /// No description provided for @admissionDraftRussian.
  ///
  /// In ru, this message translates to:
  /// **'Русский'**
  String get admissionDraftRussian;

  /// No description provided for @admissionDraftEnglish.
  ///
  /// In ru, this message translates to:
  /// **'Английский'**
  String get admissionDraftEnglish;

  /// No description provided for @admissionDraftAddress.
  ///
  /// In ru, this message translates to:
  /// **'Адрес прописки'**
  String get admissionDraftAddress;

  /// No description provided for @admissionDraftPhones.
  ///
  /// In ru, this message translates to:
  /// **'Контактные телефоны'**
  String get admissionDraftPhones;

  /// No description provided for @admissionDraftPhonesHint.
  ///
  /// In ru, this message translates to:
  /// **'Несколько номеров укажите через запятую'**
  String get admissionDraftPhonesHint;

  /// No description provided for @admissionDraftFather.
  ///
  /// In ru, this message translates to:
  /// **'Отец'**
  String get admissionDraftFather;

  /// No description provided for @admissionDraftMother.
  ///
  /// In ru, this message translates to:
  /// **'Мать'**
  String get admissionDraftMother;

  /// No description provided for @admissionDraftParentName.
  ///
  /// In ru, this message translates to:
  /// **'ФИО родителя'**
  String get admissionDraftParentName;

  /// No description provided for @admissionDraftParentWork.
  ///
  /// In ru, this message translates to:
  /// **'Место работы'**
  String get admissionDraftParentWork;

  /// No description provided for @admissionDraftParentAddress.
  ///
  /// In ru, this message translates to:
  /// **'Место жительства'**
  String get admissionDraftParentAddress;

  /// No description provided for @admissionDraftParentUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Нет сведений'**
  String get admissionDraftParentUnknown;

  /// No description provided for @admissionDraftSocialHint.
  ///
  /// In ru, this message translates to:
  /// **'Можно выбрать несколько подходящих категорий.'**
  String get admissionDraftSocialHint;

  /// No description provided for @admissionDraftSocialNone.
  ///
  /// In ru, this message translates to:
  /// **'Не отношусь к перечисленным категориям'**
  String get admissionDraftSocialNone;

  /// No description provided for @admissionDraftSocialOrphan.
  ///
  /// In ru, this message translates to:
  /// **'Сирота'**
  String get admissionDraftSocialOrphan;

  /// No description provided for @admissionDraftSocialChildDisability.
  ///
  /// In ru, this message translates to:
  /// **'Инвалидность с детства'**
  String get admissionDraftSocialChildDisability;

  /// No description provided for @admissionDraftSocialGroup1.
  ///
  /// In ru, this message translates to:
  /// **'Инвалидность I группы'**
  String get admissionDraftSocialGroup1;

  /// No description provided for @admissionDraftSocialGroup2.
  ///
  /// In ru, this message translates to:
  /// **'Инвалидность II группы'**
  String get admissionDraftSocialGroup2;

  /// No description provided for @admissionDraftSocialLargeFamily.
  ///
  /// In ru, this message translates to:
  /// **'Из многодетной семьи'**
  String get admissionDraftSocialLargeFamily;

  /// No description provided for @admissionDraftRequired.
  ///
  /// In ru, this message translates to:
  /// **'Заполните это поле'**
  String get admissionDraftRequired;

  /// No description provided for @admissionDraftInvalidIin.
  ///
  /// In ru, this message translates to:
  /// **'Введите 12 цифр ИИН'**
  String get admissionDraftInvalidIin;

  /// No description provided for @admissionDraftInvalidDate.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте дату'**
  String get admissionDraftInvalidDate;

  /// No description provided for @admissionDraftInvalidYear.
  ///
  /// In ru, this message translates to:
  /// **'Укажите корректный год окончания'**
  String get admissionDraftInvalidYear;

  /// No description provided for @admissionDraftInvalidPhone.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте номера телефонов'**
  String get admissionDraftInvalidPhone;

  /// No description provided for @admissionDraftChooseDate.
  ///
  /// In ru, this message translates to:
  /// **'Выберите дату'**
  String get admissionDraftChooseDate;

  /// No description provided for @admissionContractPrompt.
  ///
  /// In ru, this message translates to:
  /// **'Ознакомьтесь с договором'**
  String get admissionContractPrompt;

  /// No description provided for @admissionContractDone.
  ///
  /// In ru, this message translates to:
  /// **'Ознакомлен'**
  String get admissionContractDone;

  /// No description provided for @admissionFieldsLeft.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Осталось {count} поле} few{Осталось {count} поля} many{Осталось {count} полей} other{Осталось {count} поля}}'**
  String admissionFieldsLeft(int count);

  /// No description provided for @admissionFormFilled.
  ///
  /// In ru, this message translates to:
  /// **'Анкета заполнена'**
  String get admissionFormFilled;

  /// No description provided for @admissionStepsLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось {count}'**
  String admissionStepsLeft(int count);

  /// No description provided for @admissionApplicationSent.
  ///
  /// In ru, this message translates to:
  /// **'Заявка отправлена'**
  String get admissionApplicationSent;

  /// No description provided for @notificationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Уведомлений пока нет'**
  String get notificationsEmpty;

  /// No description provided for @notificationsEmptyCategory.
  ///
  /// In ru, this message translates to:
  /// **'В этом разделе нет уведомлений'**
  String get notificationsEmptyCategory;

  /// No description provided for @notificationsYesterday.
  ///
  /// In ru, this message translates to:
  /// **'Вчера'**
  String get notificationsYesterday;

  /// No description provided for @notificationsEmptyUnread.
  ///
  /// In ru, this message translates to:
  /// **'Непрочитанных уведомлений нет'**
  String get notificationsEmptyUnread;

  /// No description provided for @notificationsEmptyConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Нет уведомлений, требующих ознакомления'**
  String get notificationsEmptyConfirm;

  /// No description provided for @notificationsLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить уведомления'**
  String get notificationsLoadError;

  /// No description provided for @notificationsRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get notificationsRetry;

  /// No description provided for @notificationsFilterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get notificationsFilterAll;

  /// No description provided for @notificationsFilterUnread.
  ///
  /// In ru, this message translates to:
  /// **'Непрочитанные'**
  String get notificationsFilterUnread;

  /// No description provided for @notificationsFilterConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Нужно ознакомиться'**
  String get notificationsFilterConfirm;

  /// No description provided for @notificationsAllSections.
  ///
  /// In ru, this message translates to:
  /// **'Все разделы'**
  String get notificationsAllSections;

  /// No description provided for @notificationsSections.
  ///
  /// In ru, this message translates to:
  /// **'Разделы уведомлений'**
  String get notificationsSections;

  /// No description provided for @notificationsClearSection.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить фильтр по разделу'**
  String get notificationsClearSection;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In ru, this message translates to:
  /// **'Прочитать все'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Ознакомлен(а)'**
  String get notificationsConfirm;

  /// No description provided for @notificationsConfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Вы ознакомлены'**
  String get notificationsConfirmed;

  /// No description provided for @notificationsConfirmFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить. Повторите попытку.'**
  String get notificationsConfirmFailed;

  /// No description provided for @notificationsEmergency.
  ///
  /// In ru, this message translates to:
  /// **'Экстренное'**
  String get notificationsEmergency;

  /// No description provided for @notificationsCollapsed.
  ///
  /// In ru, this message translates to:
  /// **'Похожих: {count}'**
  String notificationsCollapsed(int count);

  /// No description provided for @notificationsFrom.
  ///
  /// In ru, this message translates to:
  /// **'От: {sender}'**
  String notificationsFrom(String sender);

  /// No description provided for @notificationsOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get notificationsOpen;

  /// No description provided for @notificationsSettings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки уведомлений'**
  String get notificationsSettings;

  /// No description provided for @notificationsSettingsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Разделы, push, тихие часы'**
  String get notificationsSettingsSubtitle;

  /// No description provided for @notificationsUnreadBadge.
  ///
  /// In ru, this message translates to:
  /// **'Непрочитанных: {count}'**
  String notificationsUnreadBadge(int count);

  /// No description provided for @notificationSettingsSections.
  ///
  /// In ru, this message translates to:
  /// **'Разделы'**
  String get notificationSettingsSections;

  /// No description provided for @notificationSettingsSectionsHint.
  ///
  /// In ru, this message translates to:
  /// **'Отключённый раздел не присылает уведомлений. Важное и то, что касается вашей учётной записи, отключить нельзя.'**
  String get notificationSettingsSectionsHint;

  /// No description provided for @notificationSettingsPush.
  ///
  /// In ru, this message translates to:
  /// **'Push-уведомления'**
  String get notificationSettingsPush;

  /// No description provided for @notificationSettingsPushHint.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления придут на этот телефон, даже когда приложение закрыто.'**
  String get notificationSettingsPushHint;

  /// No description provided for @notificationSettingsThisDevice.
  ///
  /// In ru, this message translates to:
  /// **'На этом устройстве'**
  String get notificationSettingsThisDevice;

  /// No description provided for @notificationSettingsCheck.
  ///
  /// In ru, this message translates to:
  /// **'Проверить'**
  String get notificationSettingsCheck;

  /// No description provided for @notificationSettingsDevices.
  ///
  /// In ru, this message translates to:
  /// **'Подключено устройств: {count}'**
  String notificationSettingsDevices(int count);

  /// No description provided for @notificationSettingsPushInstant.
  ///
  /// In ru, this message translates to:
  /// **'Сразу'**
  String get notificationSettingsPushInstant;

  /// No description provided for @notificationSettingsPushDigest.
  ///
  /// In ru, this message translates to:
  /// **'Вечерней сводкой, в {hour}'**
  String notificationSettingsPushDigest(String hour);

  /// No description provided for @notificationSettingsPushOff.
  ///
  /// In ru, this message translates to:
  /// **'Не присылать push'**
  String get notificationSettingsPushOff;

  /// No description provided for @notificationSettingsQuietHours.
  ///
  /// In ru, this message translates to:
  /// **'Тихие часы'**
  String get notificationSettingsQuietHours;

  /// No description provided for @notificationSettingsQuietHint.
  ///
  /// In ru, this message translates to:
  /// **'В это время push не приходят, а утром придёт одна сводка. Экстренные уведомления приходят всегда.'**
  String get notificationSettingsQuietHint;

  /// No description provided for @notificationSettingsQuietFrom.
  ///
  /// In ru, this message translates to:
  /// **'С'**
  String get notificationSettingsQuietFrom;

  /// No description provided for @notificationSettingsQuietTo.
  ///
  /// In ru, this message translates to:
  /// **'До'**
  String get notificationSettingsQuietTo;

  /// No description provided for @notificationSettingsPermissionDenied.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления запрещены в настройках телефона. Разрешите их для приложения, чтобы получать push.'**
  String get notificationSettingsPermissionDenied;

  /// No description provided for @notificationSettingsUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Push-уведомления на этом устройстве недоступны. Список уведомлений работает как обычно.'**
  String get notificationSettingsUnavailable;

  /// No description provided for @notificationSettingsTestSent.
  ///
  /// In ru, this message translates to:
  /// **'Проверочное уведомление отправлено'**
  String get notificationSettingsTestSent;

  /// No description provided for @notificationSettingsTestFailed.
  ///
  /// In ru, this message translates to:
  /// **'Ни одно устройство не приняло push'**
  String get notificationSettingsTestFailed;

  /// No description provided for @notificationSettingsSaveFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить настройки'**
  String get notificationSettingsSaveFailed;

  /// No description provided for @notificationSettingsLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить настройки'**
  String get notificationSettingsLoadFailed;

  /// No description provided for @notificationCategoryAnnouncements.
  ///
  /// In ru, this message translates to:
  /// **'Объявления'**
  String get notificationCategoryAnnouncements;

  /// No description provided for @notificationCategoryEvents.
  ///
  /// In ru, this message translates to:
  /// **'Мероприятия'**
  String get notificationCategoryEvents;

  /// No description provided for @notificationCategoryClubs.
  ///
  /// In ru, this message translates to:
  /// **'Кружки'**
  String get notificationCategoryClubs;

  /// No description provided for @notificationCategoryTesting.
  ///
  /// In ru, this message translates to:
  /// **'Тесты'**
  String get notificationCategoryTesting;

  /// No description provided for @notificationCategoryTasks.
  ///
  /// In ru, this message translates to:
  /// **'Отработки'**
  String get notificationCategoryTasks;

  /// No description provided for @notificationCategoryVlectures.
  ///
  /// In ru, this message translates to:
  /// **'Видеолекции'**
  String get notificationCategoryVlectures;

  /// No description provided for @notificationCategorySyllabus.
  ///
  /// In ru, this message translates to:
  /// **'Силлабусы'**
  String get notificationCategorySyllabus;

  /// No description provided for @notificationCategoryTimetable.
  ///
  /// In ru, this message translates to:
  /// **'Расписание'**
  String get notificationCategoryTimetable;

  /// No description provided for @notificationCategoryKpi.
  ///
  /// In ru, this message translates to:
  /// **'KPI'**
  String get notificationCategoryKpi;

  /// No description provided for @notificationCategoryAccount.
  ///
  /// In ru, this message translates to:
  /// **'Учётная запись'**
  String get notificationCategoryAccount;

  /// No description provided for @notificationCategoryBanners.
  ///
  /// In ru, this message translates to:
  /// **'Баннеры'**
  String get notificationCategoryBanners;

  /// No description provided for @notificationCategoryStudents.
  ///
  /// In ru, this message translates to:
  /// **'Студенты'**
  String get notificationCategoryStudents;

  /// No description provided for @notificationCategoryActivity.
  ///
  /// In ru, this message translates to:
  /// **'Активность'**
  String get notificationCategoryActivity;

  /// No description provided for @notificationSettingsOpenSettings.
  ///
  /// In ru, this message translates to:
  /// **'Открыть настройки'**
  String get notificationSettingsOpenSettings;

  /// No description provided for @teacherRatingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оценивание преподавателей'**
  String get teacherRatingTitle;

  /// No description provided for @teacherRatingAction.
  ///
  /// In ru, this message translates to:
  /// **'Оценить преподавателя'**
  String get teacherRatingAction;

  /// No description provided for @teacherRatingEdit.
  ///
  /// In ru, this message translates to:
  /// **'Изменить оценку'**
  String get teacherRatingEdit;

  /// No description provided for @teacherRatingNoRound.
  ///
  /// In ru, this message translates to:
  /// **'Нет активного раунда'**
  String get teacherRatingNoRound;

  /// No description provided for @teacherRatingNoAvailablePairs.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступных пар для оценивания'**
  String get teacherRatingNoAvailablePairs;

  /// No description provided for @teacherRatingAllSent.
  ///
  /// In ru, this message translates to:
  /// **'Все доступные оценки отправлены'**
  String get teacherRatingAllSent;

  /// No description provided for @teacherRatingOpensOn.
  ///
  /// In ru, this message translates to:
  /// **'Начало {date}'**
  String teacherRatingOpensOn(String date);

  /// No description provided for @teacherRatingClosesOn.
  ///
  /// In ru, this message translates to:
  /// **'Окончание {date}'**
  String teacherRatingClosesOn(String date);

  /// No description provided for @teacherRatingProgress.
  ///
  /// In ru, this message translates to:
  /// **'Оценено {rated} из {total}'**
  String teacherRatingProgress(String rated, String total);

  /// No description provided for @teacherRatingAttendance.
  ///
  /// In ru, this message translates to:
  /// **'Посещено занятий {attended} из {held}'**
  String teacherRatingAttendance(String attended, String held);

  /// No description provided for @teacherRatingAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get teacherRatingAll;

  /// No description provided for @teacherRatingUnrated.
  ///
  /// In ru, this message translates to:
  /// **'Не оценены'**
  String get teacherRatingUnrated;

  /// No description provided for @teacherRatingRated.
  ///
  /// In ru, this message translates to:
  /// **'Оценены'**
  String get teacherRatingRated;

  /// No description provided for @teacherRatingPending.
  ///
  /// In ru, this message translates to:
  /// **'Оценка не выставлена'**
  String get teacherRatingPending;

  /// No description provided for @teacherRatingUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Оценивание недоступно.'**
  String get teacherRatingUnavailable;

  /// No description provided for @teacherRatingNoPairs.
  ///
  /// In ru, this message translates to:
  /// **'В этом периоде нет преподавателей для оценивания.'**
  String get teacherRatingNoPairs;

  /// No description provided for @teacherRatingNoMatches.
  ///
  /// In ru, this message translates to:
  /// **'Нет результатов для выбранного фильтра.'**
  String get teacherRatingNoMatches;

  /// No description provided for @teacherRatingLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка оценивания'**
  String get teacherRatingLoading;

  /// No description provided for @teacherRatingError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить или сохранить данные оценивания.'**
  String get teacherRatingError;

  /// No description provided for @teacherRatingRoundEnded.
  ///
  /// In ru, this message translates to:
  /// **'Период оценивания завершён или больше недоступен.'**
  String get teacherRatingRoundEnded;

  /// No description provided for @teacherRatingCriteriaChanged.
  ///
  /// In ru, this message translates to:
  /// **'Форма оценивания изменилась. Проверьте критерии и баллы.'**
  String get teacherRatingCriteriaChanged;

  /// No description provided for @teacherRatingSelectionChanged.
  ///
  /// In ru, this message translates to:
  /// **'Данные для оценивания изменились. Проверьте список преподавателей.'**
  String get teacherRatingSelectionChanged;

  /// No description provided for @teacherRatingCommentRequired.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте комментарий к низкой оценке.'**
  String get teacherRatingCommentRequired;

  /// No description provided for @teacherRatingStudentOnly.
  ///
  /// In ru, this message translates to:
  /// **'Оценивание доступно только студентам.'**
  String get teacherRatingStudentOnly;

  /// No description provided for @teacherRatingGateway.
  ///
  /// In ru, this message translates to:
  /// **'Доступ к оцениванию преподавателей в мобильном приложении пока ограничен'**
  String get teacherRatingGateway;

  /// No description provided for @teacherRatingComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get teacherRatingComment;

  /// No description provided for @teacherRatingAllScores.
  ///
  /// In ru, this message translates to:
  /// **'Выберите балл для каждого критерия.'**
  String get teacherRatingAllScores;

  /// No description provided for @teacherRatingSaving.
  ///
  /// In ru, this message translates to:
  /// **'Сохранение…'**
  String get teacherRatingSaving;

  /// No description provided for @teacherRatingSaved.
  ///
  /// In ru, this message translates to:
  /// **'Оценка сохранена.'**
  String get teacherRatingSaved;

  /// No description provided for @teacherRatingScore.
  ///
  /// In ru, this message translates to:
  /// **'{criterion}, балл {score}'**
  String teacherRatingScore(String criterion, int score);

  /// No description provided for @notificationCategorySupport.
  ///
  /// In ru, this message translates to:
  /// **'Служба поддержки'**
  String get notificationCategorySupport;

  /// No description provided for @supportTitle.
  ///
  /// In ru, this message translates to:
  /// **'Служба поддержки'**
  String get supportTitle;

  /// No description provided for @supportHubApplicantSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Частые вопросы и чат с колл-центром'**
  String get supportHubApplicantSubtitle;

  /// No description provided for @supportHubFaqTitle.
  ///
  /// In ru, this message translates to:
  /// **'Частые вопросы'**
  String get supportHubFaqTitle;

  /// No description provided for @supportHubFaqSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Ответы на популярные вопросы'**
  String get supportHubFaqSubtitle;

  /// No description provided for @supportHubChatTitle.
  ///
  /// In ru, this message translates to:
  /// **'Написать в поддержку'**
  String get supportHubChatTitle;

  /// No description provided for @supportHubChatSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Ответит сотрудник колл-центра'**
  String get supportHubChatSubtitle;

  /// No description provided for @supportHubChatSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в аккаунт, чтобы написать в поддержку'**
  String get supportHubChatSignIn;

  /// No description provided for @supportHubChatOff.
  ///
  /// In ru, this message translates to:
  /// **'Чат временно недоступен'**
  String get supportHubChatOff;

  /// No description provided for @supportHubCallTitle.
  ///
  /// In ru, this message translates to:
  /// **'Позвонить в колл-центр'**
  String get supportHubCallTitle;

  /// No description provided for @supportHubHours.
  ///
  /// In ru, this message translates to:
  /// **'Часы работы: {hours}'**
  String supportHubHours(String hours);

  /// No description provided for @supportHubLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные поддержки'**
  String get supportHubLoadFailed;

  /// No description provided for @supportUnreadSemantics.
  ///
  /// In ru, this message translates to:
  /// **'Непрочитанных ответов: {count}'**
  String supportUnreadSemantics(int count);

  /// No description provided for @supportChatEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Напишите нам — сотрудник ответит в рабочее время'**
  String get supportChatEmpty;

  /// No description provided for @supportChatHint.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение…'**
  String get supportChatHint;

  /// No description provided for @supportChatSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get supportChatSend;

  /// No description provided for @supportChatSending.
  ///
  /// In ru, this message translates to:
  /// **'Отправляется…'**
  String get supportChatSending;

  /// No description provided for @supportChatFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не отправлено'**
  String get supportChatFailed;

  /// No description provided for @supportChatSupportLabel.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка'**
  String get supportChatSupportLabel;

  /// No description provided for @supportChatAutoReply.
  ///
  /// In ru, this message translates to:
  /// **'Автоответ'**
  String get supportChatAutoReply;

  /// No description provided for @supportChatClosedNote.
  ///
  /// In ru, this message translates to:
  /// **'Обращение завершено. Новое сообщение начнёт новое обращение.'**
  String get supportChatClosedNote;

  /// No description provided for @supportChatEnd.
  ///
  /// In ru, this message translates to:
  /// **'Завершить обращение'**
  String get supportChatEnd;

  /// No description provided for @supportChatEndConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Завершить обращение? Вы сможете написать снова — начнётся новое.'**
  String get supportChatEndConfirm;

  /// No description provided for @supportChatEndYes.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get supportChatEndYes;

  /// No description provided for @supportCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get supportCancel;

  /// No description provided for @supportChatLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить переписку'**
  String get supportChatLoadFailed;

  /// No description provided for @supportChatOffNote.
  ///
  /// In ru, this message translates to:
  /// **'Чат поддержки сейчас выключен. Позвоните в колл-центр.'**
  String get supportChatOffNote;

  /// No description provided for @supportChatRateLimited.
  ///
  /// In ru, this message translates to:
  /// **'Слишком часто. Подождите немного и повторите.'**
  String get supportChatRateLimited;

  /// No description provided for @supportChatInvalidText.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте сообщение: оно пустое или слишком длинное.'**
  String get supportChatInvalidText;

  /// No description provided for @supportChatSendError.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение не отправлено. Проверьте соединение и повторите.'**
  String get supportChatSendError;

  /// No description provided for @supportChatSessionError.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в аккаунт заново.'**
  String get supportChatSessionError;

  /// No description provided for @supportChatOlder.
  ///
  /// In ru, this message translates to:
  /// **'Показаны последние сообщения'**
  String get supportChatOlder;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In ru, this message translates to:
  /// **'Требуется обновление'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredMessage.
  ///
  /// In ru, this message translates to:
  /// **'Эта версия UTS Mobile больше не поддерживается. Обновите приложение, чтобы продолжить.'**
  String get updateRequiredMessage;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In ru, this message translates to:
  /// **'Доступно обновление'**
  String get updateAvailableTitle;

  /// No description provided for @updateAvailableMessage.
  ///
  /// In ru, this message translates to:
  /// **'Доступна новая версия UTS Mobile. Обновите приложение, чтобы получить последние улучшения.'**
  String get updateAvailableMessage;

  /// No description provided for @updateAction.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get updateAction;

  /// No description provided for @updateLater.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get updateLater;

  /// No description provided for @updateOpenStoreFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть магазин. Откройте магазин приложений и обновите UTS Mobile там.'**
  String get updateOpenStoreFailed;

  /// No description provided for @studentUiStudies.
  ///
  /// In ru, this message translates to:
  /// **'Учёба'**
  String get studentUiStudies;

  /// No description provided for @dashboardShortcutSaveError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить ярлыки'**
  String get dashboardShortcutSaveError;

  /// No description provided for @dashboardShortcutAddTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить на главную'**
  String get dashboardShortcutAddTitle;

  /// No description provided for @dashboardShortcutChoose.
  ///
  /// In ru, this message translates to:
  /// **'Выберите модуль для быстрого доступа'**
  String get dashboardShortcutChoose;

  /// No description provided for @dashboardShortcutAllAdded.
  ///
  /// In ru, this message translates to:
  /// **'Все модули уже добавлены'**
  String get dashboardShortcutAllAdded;

  /// No description provided for @dashboardShortcutAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get dashboardShortcutAdd;

  /// No description provided for @dashboardShortcutRemove.
  ///
  /// In ru, this message translates to:
  /// **'Удалить ярлык'**
  String get dashboardShortcutRemove;

  /// No description provided for @authActivationRequired.
  ///
  /// In ru, this message translates to:
  /// **'Требуется активация аккаунта'**
  String get authActivationRequired;

  /// No description provided for @admissionFaqSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Ответы о поступлении'**
  String get admissionFaqSubtitle;

  /// No description provided for @admissionApply.
  ///
  /// In ru, this message translates to:
  /// **'Подать заявку'**
  String get admissionApply;

  /// No description provided for @admissionFaqUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Раздел пока недоступен'**
  String get admissionFaqUnavailable;

  /// No description provided for @admissionFaqLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить вопросы'**
  String get admissionFaqLoadError;

  /// No description provided for @admissionFaqHero.
  ///
  /// In ru, this message translates to:
  /// **'Всё о поступлении'**
  String get admissionFaqHero;

  /// No description provided for @admissionFaqTopics.
  ///
  /// In ru, this message translates to:
  /// **'Документы, экзамены и условия обучения'**
  String get admissionFaqTopics;

  /// No description provided for @admissionFaqSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по вопросам'**
  String get admissionFaqSearch;

  /// No description provided for @commonClear.
  ///
  /// In ru, this message translates to:
  /// **'Очистить'**
  String get commonClear;

  /// No description provided for @admissionFaqQuestionCount.
  ///
  /// In ru, this message translates to:
  /// **'Вопросов: {count}'**
  String admissionFaqQuestionCount(int count);

  /// No description provided for @admissionFaqEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Вопросов пока нет'**
  String get admissionFaqEmpty;

  /// No description provided for @admissionFaqNoMatches.
  ///
  /// In ru, this message translates to:
  /// **'По вашему запросу ничего не найдено'**
  String get admissionFaqNoMatches;

  /// No description provided for @admissionFaqResetSearch.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить поиск'**
  String get admissionFaqResetSearch;

  /// No description provided for @admissionFaqMoreQuestions.
  ///
  /// In ru, this message translates to:
  /// **'Остались вопросы?'**
  String get admissionFaqMoreQuestions;

  /// No description provided for @admissionFaqContact.
  ///
  /// In ru, this message translates to:
  /// **'Связаться с приёмной комиссией'**
  String get admissionFaqContact;

  /// No description provided for @admissionFaqDisclaimer.
  ///
  /// In ru, this message translates to:
  /// **'Ответы носят справочный характер. Актуальные требования уточняйте в приёмной комиссии.'**
  String get admissionFaqDisclaimer;

  /// No description provided for @admissionDocumentRequirementsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Требования пока не опубликованы'**
  String get admissionDocumentRequirementsEmpty;

  /// No description provided for @admissionDocumentOptional.
  ///
  /// In ru, this message translates to:
  /// **'Необязательно'**
  String get admissionDocumentOptional;

  /// No description provided for @admissionDocumentQuantity.
  ///
  /// In ru, this message translates to:
  /// **'Количество'**
  String get admissionDocumentQuantity;

  /// No description provided for @admissionDocumentOriginal.
  ///
  /// In ru, this message translates to:
  /// **'Оригинал'**
  String get admissionDocumentOriginal;

  /// No description provided for @admissionDocumentCopy.
  ///
  /// In ru, this message translates to:
  /// **'Копия'**
  String get admissionDocumentCopy;

  /// No description provided for @admissionDocumentPreview.
  ///
  /// In ru, this message translates to:
  /// **'Предпросмотр документа'**
  String get admissionDocumentPreview;

  /// No description provided for @admissionDocumentRequirements.
  ///
  /// In ru, this message translates to:
  /// **'Требования к документу'**
  String get admissionDocumentRequirements;

  /// No description provided for @admissionDocumentShareError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть экспорт'**
  String get admissionDocumentShareError;

  /// No description provided for @commonSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get commonSearch;

  /// No description provided for @commonShare.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться'**
  String get commonShare;

  /// No description provided for @admissionDocumentSearch.
  ///
  /// In ru, this message translates to:
  /// **'Найти в документе'**
  String get admissionDocumentSearch;

  /// No description provided for @admissionDocumentNextMatch.
  ///
  /// In ru, this message translates to:
  /// **'Следующее совпадение'**
  String get admissionDocumentNextMatch;

  /// No description provided for @admissionDocumentDisplayError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось показать документ. Можно повторить или экспортировать файл.'**
  String get admissionDocumentDisplayError;

  /// No description provided for @admissionDocumentPreviousPage.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущая страница'**
  String get admissionDocumentPreviousPage;

  /// No description provided for @admissionDocumentNextPage.
  ///
  /// In ru, this message translates to:
  /// **'Следующая страница'**
  String get admissionDocumentNextPage;

  /// No description provided for @admissionDocumentZoomOut.
  ///
  /// In ru, this message translates to:
  /// **'Уменьшить'**
  String get admissionDocumentZoomOut;

  /// No description provided for @admissionDocumentFitWidth.
  ///
  /// In ru, this message translates to:
  /// **'По ширине'**
  String get admissionDocumentFitWidth;

  /// No description provided for @admissionDocumentZoomIn.
  ///
  /// In ru, this message translates to:
  /// **'Увеличить'**
  String get admissionDocumentZoomIn;

  /// No description provided for @admissionCalendarDefaultYear.
  ///
  /// In ru, this message translates to:
  /// **'Выбранный администрацией'**
  String get admissionCalendarDefaultYear;

  /// No description provided for @admissionContractSample.
  ///
  /// In ru, this message translates to:
  /// **'Образец · № 000'**
  String get admissionContractSample;

  /// No description provided for @admissionContractDescription.
  ///
  /// In ru, this message translates to:
  /// **'Университет оказывает образовательные услуги. Срок обучения и условия оплаты будут указаны в итоговом договоре.'**
  String get admissionContractDescription;

  /// No description provided for @admissionContractReviewed.
  ///
  /// In ru, this message translates to:
  /// **'С договором ознакомлен(а)'**
  String get admissionContractReviewed;

  /// No description provided for @admissionActivationHasCode.
  ///
  /// In ru, this message translates to:
  /// **'У меня есть код активации'**
  String get admissionActivationHasCode;

  /// No description provided for @admissionActivationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Активируйте аккаунт'**
  String get admissionActivationTitle;

  /// No description provided for @admissionActivationInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте пароль и данные.'**
  String get admissionActivationInvalid;

  /// No description provided for @admissionActivationUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Активация недоступна. Обратитесь в приёмную комиссию.'**
  String get admissionActivationUnavailable;

  /// No description provided for @admissionActivationSetPassword.
  ///
  /// In ru, this message translates to:
  /// **'Задайте пароль для входа в UTS Mobile.'**
  String get admissionActivationSetPassword;

  /// No description provided for @admissionActivationApplicationNumber.
  ///
  /// In ru, this message translates to:
  /// **'Номер заявки'**
  String get admissionActivationApplicationNumber;

  /// No description provided for @admissionActivationCode.
  ///
  /// In ru, this message translates to:
  /// **'Код активации'**
  String get admissionActivationCode;

  /// No description provided for @admissionActivationPasswordRules.
  ///
  /// In ru, this message translates to:
  /// **'6–128 символов; не default и не пробелы.'**
  String get admissionActivationPasswordRules;

  /// No description provided for @admissionActivationConfirmPassword.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите пароль'**
  String get admissionActivationConfirmPassword;

  /// No description provided for @admissionActivationUncertain.
  ///
  /// In ru, this message translates to:
  /// **'Результат активации неизвестен. Не повторяйте смену пароля. Если логин неизвестен, обратитесь в комиссию за помощью.'**
  String get admissionActivationUncertain;

  /// No description provided for @admissionActivationSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Активировать'**
  String get admissionActivationSubmit;

  /// No description provided for @admissionActivationSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт успешно активирован!'**
  String get admissionActivationSuccess;

  /// No description provided for @admissionActivationLoginInstructions.
  ///
  /// In ru, this message translates to:
  /// **'Используйте этот логин и установленный вами пароль для входа в UTS Mobile и на сайт uts.kuam.kz.'**
  String get admissionActivationLoginInstructions;

  /// No description provided for @admissionSectionComingSoon.
  ///
  /// In ru, this message translates to:
  /// **'{section}: Раздел пока в разработке'**
  String admissionSectionComingSoon(String section);

  /// No description provided for @applicantSignupCredentials.
  ///
  /// In ru, this message translates to:
  /// **'Данные для входа'**
  String get applicantSignupCredentials;

  /// No description provided for @applicantSignupIntro.
  ///
  /// In ru, this message translates to:
  /// **'Почта, телефон и ФИО нужны, чтобы создать учётную запись. Остальную анкету можно заполнить сразу или позже.'**
  String get applicantSignupIntro;

  /// No description provided for @applicantSignupOptional.
  ///
  /// In ru, this message translates to:
  /// **'Можно не указывать'**
  String get applicantSignupOptional;

  /// No description provided for @applicantSignupPhoneInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Укажите номер — не меньше 10 цифр'**
  String get applicantSignupPhoneInvalid;

  /// No description provided for @applicantSignupEmailInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Укажите почту'**
  String get applicantSignupEmailInvalid;

  /// No description provided for @applicantSignupPasswordHelp.
  ///
  /// In ru, this message translates to:
  /// **'Не короче 6 символов. Дальше вход по номеру телефона и этому паролю.'**
  String get applicantSignupPasswordHelp;

  /// No description provided for @applicantSignupAccountCreated.
  ///
  /// In ru, this message translates to:
  /// **'Учётная запись создана'**
  String get applicantSignupAccountCreated;

  /// No description provided for @applicantSignupNextStep.
  ///
  /// In ru, this message translates to:
  /// **'Дальше можно входить по номеру {phone}. Остальные данные анкеты можно заполнить сейчас или вернуться к ним позже.'**
  String applicantSignupNextStep(String phone);

  /// No description provided for @applicantSignupFillNow.
  ///
  /// In ru, this message translates to:
  /// **'Заполнить анкету'**
  String get applicantSignupFillNow;

  /// No description provided for @commonLater.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get commonLater;

  /// No description provided for @applicationPreviewResetZoom.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить масштаб'**
  String get applicationPreviewResetZoom;

  /// No description provided for @applicationPreviewZoomDescription.
  ///
  /// In ru, this message translates to:
  /// **'Масштаб относительно ширины экрана'**
  String get applicationPreviewZoomDescription;

  /// No description provided for @admissionEnrolled.
  ///
  /// In ru, this message translates to:
  /// **'Зачислен'**
  String get admissionEnrolled;

  /// No description provided for @admissionChecklistApplication.
  ///
  /// In ru, this message translates to:
  /// **'Заявление на имя ректора'**
  String get admissionChecklistApplication;

  /// No description provided for @admissionChecklistPhotos.
  ///
  /// In ru, this message translates to:
  /// **'Фотографии 3×4 — 6 штук'**
  String get admissionChecklistPhotos;

  /// No description provided for @admissionChecklistMedical.
  ///
  /// In ru, this message translates to:
  /// **'Медицинская справка № 075-У, включая флюорографию'**
  String get admissionChecklistMedical;

  /// No description provided for @admissionChecklistBachelorEducation.
  ///
  /// In ru, this message translates to:
  /// **'Аттестат или диплом с приложением'**
  String get admissionChecklistBachelorEducation;

  /// No description provided for @admissionChecklistBachelorIdentity.
  ///
  /// In ru, this message translates to:
  /// **'Копия удостоверения личности'**
  String get admissionChecklistBachelorIdentity;

  /// No description provided for @admissionChecklistEnt.
  ///
  /// In ru, this message translates to:
  /// **'Сертификат ЕНТ'**
  String get admissionChecklistEnt;

  /// No description provided for @admissionChecklistDiploma.
  ///
  /// In ru, this message translates to:
  /// **'Диплом с приложениями'**
  String get admissionChecklistDiploma;

  /// No description provided for @admissionChecklistEmployment.
  ///
  /// In ru, this message translates to:
  /// **'Документ о трудовой деятельности'**
  String get admissionChecklistEmployment;

  /// No description provided for @admissionChecklistIdentityCopies.
  ///
  /// In ru, this message translates to:
  /// **'Копия удостоверения личности — 2 штуки'**
  String get admissionChecklistIdentityCopies;

  /// No description provided for @admissionChecklistPublications.
  ///
  /// In ru, this message translates to:
  /// **'Список научных работ'**
  String get admissionChecklistPublications;

  /// No description provided for @admissionChecklistComprehensiveTest.
  ///
  /// In ru, this message translates to:
  /// **'Сертификат комплексного тестирования'**
  String get admissionChecklistComprehensiveTest;

  /// No description provided for @admissionChecklistResearch.
  ///
  /// In ru, this message translates to:
  /// **'Публикации за 3 года, план исследования и эссе'**
  String get admissionChecklistResearch;

  /// No description provided for @admissionChecklistKaztest.
  ///
  /// In ru, this message translates to:
  /// **'Сертификат КАЗТЕСТ'**
  String get admissionChecklistKaztest;

  /// No description provided for @admissionChecklistRequirementDescription.
  ///
  /// In ru, this message translates to:
  /// **'Требование из оригинального опубликованного перечня.'**
  String get admissionChecklistRequirementDescription;

  /// No description provided for @applicationPreviewRecipient.
  ///
  /// In ru, this message translates to:
  /// **'Ректору {university}'**
  String applicationPreviewRecipient(String university);

  /// No description provided for @applicationPreviewApplicant.
  ///
  /// In ru, this message translates to:
  /// **'от {name}'**
  String applicationPreviewApplicant(String name);

  /// No description provided for @applicationPreviewAddress.
  ///
  /// In ru, this message translates to:
  /// **'Адрес: {value}'**
  String applicationPreviewAddress(String value);

  /// No description provided for @applicationPreviewPhone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон: {value}'**
  String applicationPreviewPhone(String value);

  /// No description provided for @applicationPreviewEmail.
  ///
  /// In ru, this message translates to:
  /// **'Email: {value}'**
  String applicationPreviewEmail(String value);

  /// No description provided for @applicationPreviewBody.
  ///
  /// In ru, this message translates to:
  /// **'Прошу рассмотреть мои документы для предварительной проверки при поступлении в {university}.'**
  String applicationPreviewBody(String university);

  /// No description provided for @applicationPreviewEducationLine.
  ///
  /// In ru, this message translates to:
  /// **'Уровень образования: {value}.'**
  String applicationPreviewEducationLine(String value);

  /// No description provided for @applicationPreviewProgramLine.
  ///
  /// In ru, this message translates to:
  /// **'Образовательная программа: {code} — {name}.'**
  String applicationPreviewProgramLine(String code, String name);

  /// No description provided for @applicationPreviewStudyModeLine.
  ///
  /// In ru, this message translates to:
  /// **'Форма обучения: {value}.'**
  String applicationPreviewStudyModeLine(String value);

  /// No description provided for @applicationPreviewFundingLine.
  ///
  /// In ru, this message translates to:
  /// **'Основание обучения: {value}.'**
  String applicationPreviewFundingLine(String value);

  /// No description provided for @applicationPreviewDateLine.
  ///
  /// In ru, this message translates to:
  /// **'Дата: {value}'**
  String applicationPreviewDateLine(String value);

  /// No description provided for @applicationPreviewSignature.
  ///
  /// In ru, this message translates to:
  /// **'Подпись: __________________'**
  String get applicationPreviewSignature;

  /// No description provided for @applicationPreviewDocumentTitle.
  ///
  /// In ru, this message translates to:
  /// **'ЗАЯВЛЕНИЕ'**
  String get applicationPreviewDocumentTitle;

  /// No description provided for @applicationPreviewRecipientShort.
  ///
  /// In ru, this message translates to:
  /// **'Ректору университета'**
  String get applicationPreviewRecipientShort;

  /// No description provided for @applicationPreviewRecipientReference.
  ///
  /// In ru, this message translates to:
  /// **'Официальные сведения — на стр. 2'**
  String get applicationPreviewRecipientReference;

  /// No description provided for @applicationPreviewApplicantShort.
  ///
  /// In ru, this message translates to:
  /// **'от заявителя'**
  String get applicationPreviewApplicantShort;

  /// No description provided for @applicationPreviewApplicantReference.
  ///
  /// In ru, this message translates to:
  /// **'Полные сведения — на стр. 2'**
  String get applicationPreviewApplicantReference;

  /// No description provided for @applicationPreviewDetailsReference.
  ///
  /// In ru, this message translates to:
  /// **'Уровень, образовательная программа, форма и основание обучения указаны на странице 2.'**
  String get applicationPreviewDetailsReference;

  /// No description provided for @applicationPreviewUniversity.
  ///
  /// In ru, this message translates to:
  /// **'Университет'**
  String get applicationPreviewUniversity;

  /// No description provided for @applicationPreviewRector.
  ///
  /// In ru, this message translates to:
  /// **'Ректор'**
  String get applicationPreviewRector;

  /// No description provided for @applicationPreviewName.
  ///
  /// In ru, this message translates to:
  /// **'ФИО заявителя'**
  String get applicationPreviewName;

  /// No description provided for @applicationPreviewProgramCode.
  ///
  /// In ru, this message translates to:
  /// **'Код программы'**
  String get applicationPreviewProgramCode;

  /// No description provided for @applicationPreviewContinuation.
  ///
  /// In ru, this message translates to:
  /// **'ПРОДОЛЖЕНИЕ К ЗАЯВЛЕНИЮ'**
  String get applicationPreviewContinuation;

  /// No description provided for @applicationPreviewContinuationHelp.
  ///
  /// In ru, this message translates to:
  /// **'Данные не сокращены. При особенно длинных значениях эту страницу можно прокручивать внутри листа; будущая серверная генерация должна выполнять постраничную верстку.'**
  String get applicationPreviewContinuationHelp;

  /// No description provided for @applicationDemoProgramCode.
  ///
  /// In ru, this message translates to:
  /// **'Код программы уточняется (демо)'**
  String get applicationDemoProgramCode;

  /// No description provided for @housingFitHigh.
  ///
  /// In ru, this message translates to:
  /// **'Отлично подходит'**
  String get housingFitHigh;

  /// No description provided for @housingFitMedium.
  ///
  /// In ru, this message translates to:
  /// **'Подходит'**
  String get housingFitMedium;

  /// No description provided for @housingFitLow.
  ///
  /// In ru, this message translates to:
  /// **'Слабо подходит'**
  String get housingFitLow;

  /// No description provided for @housingFitEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Пустая комната'**
  String get housingFitEmpty;

  /// No description provided for @housingFitScore.
  ///
  /// In ru, this message translates to:
  /// **'{score}%'**
  String housingFitScore(int score);

  /// No description provided for @housingFitWhyEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Пока никто не живёт'**
  String get housingFitWhyEmpty;

  /// No description provided for @housingFitWhyDepartment.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} человек с вашей кафедры} few{{count} человека с вашей кафедры} many{{count} человек с вашей кафедры} other{{count} человека с вашей кафедры}}'**
  String housingFitWhyDepartment(int count);

  /// No description provided for @housingFitWhyFaculty.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} человек с вашего факультета} few{{count} человека с вашего факультета} many{{count} человек с вашего факультета} other{{count} человека с вашего факультета}}'**
  String housingFitWhyFaculty(int count);

  /// No description provided for @housingFitWhyOther.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} человек с других факультетов} few{{count} человека с других факультетов} many{{count} человек с других факультетов} other{{count} человека с других факультетов}}'**
  String housingFitWhyOther(int count);

  /// No description provided for @housingFitCourseAll.
  ///
  /// In ru, this message translates to:
  /// **'курс близкий'**
  String get housingFitCourseAll;

  /// No description provided for @housingFitCourseNone.
  ///
  /// In ru, this message translates to:
  /// **'курсы сильно отличаются'**
  String get housingFitCourseNone;

  /// No description provided for @housingFitCourseSome.
  ///
  /// In ru, this message translates to:
  /// **'курс близкий у {near} из {total}'**
  String housingFitCourseSome(int near, int total);

  /// No description provided for @housingFitRecommended.
  ///
  /// In ru, this message translates to:
  /// **'Рекомендуем'**
  String get housingFitRecommended;

  /// No description provided for @housingFitRecommendedHint.
  ///
  /// In ru, this message translates to:
  /// **'Лучше всего подходят вам по соседям'**
  String get housingFitRecommendedHint;

  /// No description provided for @housingFitNote.
  ///
  /// In ru, this message translates to:
  /// **'Оценка — только подсказка: выбрать можно любую комнату.'**
  String get housingFitNote;

  /// No description provided for @housingRoomSexMismatch.
  ///
  /// In ru, this message translates to:
  /// **'В этой комнате живут студенты другого пола. Выберите другую комнату.'**
  String get housingRoomSexMismatch;

  /// No description provided for @housingChooseAnotherRoom.
  ///
  /// In ru, this message translates to:
  /// **'К списку комнат'**
  String get housingChooseAnotherRoom;

  /// No description provided for @studyGroupClasses.
  ///
  /// In ru, this message translates to:
  /// **'Занятия и оценки'**
  String get studyGroupClasses;

  /// No description provided for @studyGroupMaterials.
  ///
  /// In ru, this message translates to:
  /// **'Материалы и план'**
  String get studyGroupMaterials;

  /// No description provided for @studyGroupServices.
  ///
  /// In ru, this message translates to:
  /// **'Документы и сервисы'**
  String get studyGroupServices;

  /// No description provided for @gradesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Успеваемость'**
  String get gradesTitle;

  /// No description provided for @gradesGroupBlocked.
  ///
  /// In ru, this message translates to:
  /// **'Нет допуска'**
  String get gradesGroupBlocked;

  /// No description provided for @gradesGroupOpen.
  ///
  /// In ru, this message translates to:
  /// **'Без итоговой оценки'**
  String get gradesGroupOpen;

  /// No description provided for @gradesGroupClosed.
  ///
  /// In ru, this message translates to:
  /// **'Завершены'**
  String get gradesGroupClosed;

  /// No description provided for @gradesJournalTitle.
  ///
  /// In ru, this message translates to:
  /// **'Журнал успеваемости'**
  String get gradesJournalTitle;

  /// No description provided for @gradesMinimum.
  ///
  /// In ru, this message translates to:
  /// **'Порог допуска к экзамену: {minimum}'**
  String gradesMinimum(String minimum);

  /// No description provided for @gradesRk1.
  ///
  /// In ru, this message translates to:
  /// **'РК1'**
  String get gradesRk1;

  /// No description provided for @gradesRk2.
  ///
  /// In ru, this message translates to:
  /// **'РК2'**
  String get gradesRk2;

  /// No description provided for @gradesOutsideRk.
  ///
  /// In ru, this message translates to:
  /// **'Вне РК'**
  String get gradesOutsideRk;

  /// No description provided for @gradesRating.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг'**
  String get gradesRating;

  /// No description provided for @gradesExam.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен'**
  String get gradesExam;

  /// No description provided for @gradesFinal.
  ///
  /// In ru, this message translates to:
  /// **'Итог'**
  String get gradesFinal;

  /// No description provided for @gradesUntil.
  ///
  /// In ru, this message translates to:
  /// **'до {date}'**
  String gradesUntil(String date);

  /// No description provided for @gradesAdmitted.
  ///
  /// In ru, this message translates to:
  /// **'Допущен'**
  String get gradesAdmitted;

  /// No description provided for @gradesNotAdmitted.
  ///
  /// In ru, this message translates to:
  /// **'Не допущен'**
  String get gradesNotAdmitted;

  /// No description provided for @gradesUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Данные сейчас недоступны'**
  String get gradesUnavailable;

  /// No description provided for @gradesExamOral.
  ///
  /// In ru, this message translates to:
  /// **'устно'**
  String get gradesExamOral;

  /// No description provided for @gradesExamTest.
  ///
  /// In ru, this message translates to:
  /// **'тест'**
  String get gradesExamTest;

  /// No description provided for @gradesExamMixed.
  ///
  /// In ru, this message translates to:
  /// **'смешанный'**
  String get gradesExamMixed;

  /// No description provided for @gradesExamLine.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен {details}'**
  String gradesExamLine(String details);

  /// No description provided for @gradesKindFilter.
  ///
  /// In ru, this message translates to:
  /// **'Вид'**
  String get gradesKindFilter;

  /// No description provided for @gradesAnyKind.
  ///
  /// In ru, this message translates to:
  /// **'Все виды'**
  String get gradesAnyKind;

  /// No description provided for @gradesFilterMarks.
  ///
  /// In ru, this message translates to:
  /// **'С оценкой'**
  String get gradesFilterMarks;

  /// No description provided for @gradesFilterMissed.
  ///
  /// In ru, this message translates to:
  /// **'Пропуски'**
  String get gradesFilterMissed;

  /// No description provided for @gradesFilterUnmarked.
  ///
  /// In ru, this message translates to:
  /// **'Без оценки'**
  String get gradesFilterUnmarked;

  /// No description provided for @gradesNoMark.
  ///
  /// In ru, this message translates to:
  /// **'нет оценки'**
  String get gradesNoMark;

  /// No description provided for @gradesNeedRating.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг {rating}, нужно {minimum}'**
  String gradesNeedRating(String rating, String minimum);

  /// No description provided for @gradesNoMarksFor.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинга нет без оценки за {control}'**
  String gradesNoMarksFor(String control);

  /// No description provided for @gradesMark.
  ///
  /// In ru, this message translates to:
  /// **'Оценка'**
  String get gradesMark;

  /// No description provided for @gradesMakeup.
  ///
  /// In ru, this message translates to:
  /// **'Отработка'**
  String get gradesMakeup;

  /// No description provided for @gradesCounts.
  ///
  /// In ru, this message translates to:
  /// **'Идёт в РК'**
  String get gradesCounts;

  /// No description provided for @gradesMissed.
  ///
  /// In ru, this message translates to:
  /// **'Пропуски: {missed}, отработано: {madeUp}'**
  String gradesMissed(String missed, String madeUp);

  /// No description provided for @gradesNoSubjects.
  ///
  /// In ru, this message translates to:
  /// **'Дисциплин нет'**
  String get gradesNoSubjects;

  /// No description provided for @gradesDemo.
  ///
  /// In ru, this message translates to:
  /// **'Демо-данные'**
  String get gradesDemo;

  /// No description provided for @gradesAttendanceUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Пропуски сейчас не видны'**
  String get gradesAttendanceUnavailable;

  /// No description provided for @gradesMakeupsUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Отработки сейчас не видны'**
  String get gradesMakeupsUnavailable;

  /// No description provided for @gradesQuietClasses.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Ещё {count} занятие без оценки} few{Ещё {count} занятия без оценок} many{Ещё {count} занятий без оценок} other{Ещё {count} занятия без оценок}}'**
  String gradesQuietClasses(int count);

  /// No description provided for @gradesHideQuiet.
  ///
  /// In ru, this message translates to:
  /// **'Свернуть'**
  String get gradesHideQuiet;

  /// No description provided for @gradesNoClasses.
  ///
  /// In ru, this message translates to:
  /// **'Оценок пока нет'**
  String get gradesNoClasses;

  /// No description provided for @gradesAllKinds.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get gradesAllKinds;

  /// No description provided for @gradesKindLecture.
  ///
  /// In ru, this message translates to:
  /// **'Лекция'**
  String get gradesKindLecture;

  /// No description provided for @gradesKindPractice.
  ///
  /// In ru, this message translates to:
  /// **'Практика'**
  String get gradesKindPractice;

  /// No description provided for @gradesKindLab.
  ///
  /// In ru, this message translates to:
  /// **'Лабораторная'**
  String get gradesKindLab;

  /// No description provided for @gradesKindSrsp.
  ///
  /// In ru, this message translates to:
  /// **'СРСП'**
  String get gradesKindSrsp;

  /// No description provided for @gradesKindSrs.
  ///
  /// In ru, this message translates to:
  /// **'СРС'**
  String get gradesKindSrs;

  /// No description provided for @gradesKindUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Занятие'**
  String get gradesKindUnknown;

  /// No description provided for @gradesPresenceAbsent.
  ///
  /// In ru, this message translates to:
  /// **'н'**
  String get gradesPresenceAbsent;

  /// No description provided for @gradesPresenceExcused.
  ///
  /// In ru, this message translates to:
  /// **'ув'**
  String get gradesPresenceExcused;

  /// No description provided for @gradesPresenceLate.
  ///
  /// In ru, this message translates to:
  /// **'оп'**
  String get gradesPresenceLate;

  /// No description provided for @gradesMadeUp.
  ///
  /// In ru, this message translates to:
  /// **'отработано'**
  String get gradesMadeUp;

  /// No description provided for @gradesCountsZero.
  ///
  /// In ru, this message translates to:
  /// **'0 баллов'**
  String get gradesCountsZero;

  /// No description provided for @gradesErrorNotStudent.
  ///
  /// In ru, this message translates to:
  /// **'Раздел только для студентов'**
  String get gradesErrorNotStudent;

  /// No description provided for @gradesErrorNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get gradesErrorNotFound;

  /// No description provided for @gradesErrorTemporary.
  ///
  /// In ru, this message translates to:
  /// **'Оценки временно недоступны'**
  String get gradesErrorTemporary;

  /// No description provided for @gradesErrorNotForApp.
  ///
  /// In ru, this message translates to:
  /// **'Раздел пока недоступен'**
  String get gradesErrorNotForApp;

  /// No description provided for @gradesErrorGeneric.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить оценки'**
  String get gradesErrorGeneric;

  /// No description provided for @gradesBackToSubjects.
  ///
  /// In ru, this message translates to:
  /// **'К списку дисциплин'**
  String get gradesBackToSubjects;

  /// No description provided for @documentsTabServices.
  ///
  /// In ru, this message translates to:
  /// **'Услуги'**
  String get documentsTabServices;

  /// No description provided for @documentsTabMine.
  ///
  /// In ru, this message translates to:
  /// **'Мои документы'**
  String get documentsTabMine;

  /// No description provided for @documentsGroupNew.
  ///
  /// In ru, this message translates to:
  /// **'Новое для вас'**
  String get documentsGroupNew;

  /// No description provided for @documentsGroupCertificates.
  ///
  /// In ru, this message translates to:
  /// **'Справки'**
  String get documentsGroupCertificates;

  /// No description provided for @documentsGroupApplications.
  ///
  /// In ru, this message translates to:
  /// **'Заявления'**
  String get documentsGroupApplications;

  /// No description provided for @documentsGroupUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Пока недоступны'**
  String get documentsGroupUnavailable;

  /// No description provided for @documentsUntil.
  ///
  /// In ru, this message translates to:
  /// **'до {moment}'**
  String documentsUntil(String moment);

  /// No description provided for @documentsOpensOn.
  ///
  /// In ru, this message translates to:
  /// **'Откроется {day}'**
  String documentsOpensOn(String day);

  /// No description provided for @documentsBlockedUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас недоступно'**
  String get documentsBlockedUnknown;

  /// No description provided for @documentsPartial.
  ///
  /// In ru, this message translates to:
  /// **'Апелляции и пересдачи сейчас могут не показываться'**
  String get documentsPartial;

  /// No description provided for @documentsSearch.
  ///
  /// In ru, this message translates to:
  /// **'Найти услугу'**
  String get documentsSearch;

  /// No description provided for @documentsNoServices.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас заказать нечего'**
  String get documentsNoServices;

  /// No description provided for @documentsNoMatches.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get documentsNoMatches;

  /// No description provided for @documentsNone.
  ///
  /// In ru, this message translates to:
  /// **'Документов пока нет'**
  String get documentsNone;

  /// No description provided for @documentsOpenServices.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать услугу'**
  String get documentsOpenServices;

  /// No description provided for @documentsSectionWaiting.
  ///
  /// In ru, this message translates to:
  /// **'Ждут вашей подписи'**
  String get documentsSectionWaiting;

  /// No description provided for @documentsSectionActive.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get documentsSectionActive;

  /// No description provided for @documentsSectionDone.
  ///
  /// In ru, this message translates to:
  /// **'Готовые'**
  String get documentsSectionDone;

  /// No description provided for @documentsSectionClosed.
  ///
  /// In ru, this message translates to:
  /// **'Отозванные и отказы'**
  String get documentsSectionClosed;

  /// No description provided for @documentsMore.
  ///
  /// In ru, this message translates to:
  /// **'Показать ещё'**
  String get documentsMore;

  /// No description provided for @documentsStatusWaiting.
  ///
  /// In ru, this message translates to:
  /// **'Ждёт вашей подписи'**
  String get documentsStatusWaiting;

  /// No description provided for @documentsStatusPreparing.
  ///
  /// In ru, this message translates to:
  /// **'Готовится'**
  String get documentsStatusPreparing;

  /// No description provided for @documentsStatusReady.
  ///
  /// In ru, this message translates to:
  /// **'Готова'**
  String get documentsStatusReady;

  /// No description provided for @documentsStatusReview.
  ///
  /// In ru, this message translates to:
  /// **'На рассмотрении'**
  String get documentsStatusReview;

  /// No description provided for @documentsStatusSigned.
  ///
  /// In ru, this message translates to:
  /// **'Подписан'**
  String get documentsStatusSigned;

  /// No description provided for @documentsStatusRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отказано'**
  String get documentsStatusRejected;

  /// No description provided for @documentsStatusWithdrawn.
  ///
  /// In ru, this message translates to:
  /// **'Отозвано'**
  String get documentsStatusWithdrawn;

  /// No description provided for @documentsStatusCertificateWithdrawn.
  ///
  /// In ru, this message translates to:
  /// **'Отозвана'**
  String get documentsStatusCertificateWithdrawn;

  /// No description provided for @documentsStatusInWork.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get documentsStatusInWork;

  /// No description provided for @documentsValidUntil.
  ///
  /// In ru, this message translates to:
  /// **'Действует до {day}'**
  String documentsValidUntil(String day);

  /// No description provided for @documentsValidDays.
  ///
  /// In ru, this message translates to:
  /// **'{days, plural, one{Действует {days} день} few{Действует {days} дня} many{Действует {days} дней} other{Действует {days} дня}}'**
  String documentsValidDays(int days);

  /// No description provided for @documentsClosedReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина: {reason}'**
  String documentsClosedReason(String reason);

  /// No description provided for @documentsWhoSigns.
  ///
  /// In ru, this message translates to:
  /// **'Кто подпишет'**
  String get documentsWhoSigns;

  /// No description provided for @documentsYouSign.
  ///
  /// In ru, this message translates to:
  /// **'Вы, своей ЭЦП'**
  String get documentsYouSign;

  /// No description provided for @documentsYou.
  ///
  /// In ru, this message translates to:
  /// **'Вы'**
  String get documentsYou;

  /// No description provided for @documentsSignerMissing.
  ///
  /// In ru, this message translates to:
  /// **'Не назначен'**
  String get documentsSignerMissing;

  /// No description provided for @documentsProfileData.
  ///
  /// In ru, this message translates to:
  /// **'Данные из профиля'**
  String get documentsProfileData;

  /// No description provided for @documentsPreview.
  ///
  /// In ru, this message translates to:
  /// **'Посмотреть PDF'**
  String get documentsPreview;

  /// No description provided for @documentsOrder.
  ///
  /// In ru, this message translates to:
  /// **'Заказать'**
  String get documentsOrder;

  /// No description provided for @documentsContinueToSign.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить к подписи'**
  String get documentsContinueToSign;

  /// No description provided for @documentsRequired.
  ///
  /// In ru, this message translates to:
  /// **'Заполните поле'**
  String get documentsRequired;

  /// No description provided for @documentsReasonLabel.
  ///
  /// In ru, this message translates to:
  /// **'Причина'**
  String get documentsReasonLabel;

  /// No description provided for @documentsReasonLength.
  ///
  /// In ru, this message translates to:
  /// **'От {min} до {max} символов'**
  String documentsReasonLength(String min, String max);

  /// No description provided for @documentsAppealWarning.
  ///
  /// In ru, this message translates to:
  /// **'По апелляции оценку могут и понизить.'**
  String get documentsAppealWarning;

  /// No description provided for @documentsSubmitUncertain.
  ///
  /// In ru, this message translates to:
  /// **'Ответ не пришёл. Проверьте «Мои документы», прежде чем отправлять ещё раз.'**
  String get documentsSubmitUncertain;

  /// No description provided for @documentsOrdered.
  ///
  /// In ru, this message translates to:
  /// **'Справка заказана. Придёт уведомление, когда будет готова.'**
  String get documentsOrdered;

  /// No description provided for @documentsNotSentYet.
  ///
  /// In ru, this message translates to:
  /// **'Заявление уйдёт дальше после вашей подписи.'**
  String get documentsNotSentYet;

  /// No description provided for @documentsSign.
  ///
  /// In ru, this message translates to:
  /// **'Подписать ЭЦП'**
  String get documentsSign;

  /// No description provided for @documentsSignResume.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить подписание'**
  String get documentsSignResume;

  /// No description provided for @documentsSignOff.
  ///
  /// In ru, this message translates to:
  /// **'Подпись ЭЦП сейчас выключена'**
  String get documentsSignOff;

  /// No description provided for @documentsResubmit.
  ///
  /// In ru, this message translates to:
  /// **'Подать заново'**
  String get documentsResubmit;

  /// No description provided for @documentsResubmitUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас эту услугу заказать нельзя'**
  String get documentsResubmitUnavailable;

  /// No description provided for @documentsSigners.
  ///
  /// In ru, this message translates to:
  /// **'Подписи'**
  String get documentsSigners;

  /// No description provided for @documentsSignedAt.
  ///
  /// In ru, this message translates to:
  /// **'Подписано {moment}'**
  String documentsSignedAt(String moment);

  /// No description provided for @documentsSignerTurn.
  ///
  /// In ru, this message translates to:
  /// **'Подписывает сейчас'**
  String get documentsSignerTurn;

  /// No description provided for @documentsSignerNext.
  ///
  /// In ru, this message translates to:
  /// **'В очереди'**
  String get documentsSignerNext;

  /// No description provided for @documentsSignerNone.
  ///
  /// In ru, this message translates to:
  /// **'Не подписано'**
  String get documentsSignerNone;

  /// No description provided for @documentsEcpNameDiffers.
  ///
  /// In ru, this message translates to:
  /// **'Имя в ЭЦП не совпадает с подписантом'**
  String get documentsEcpNameDiffers;

  /// No description provided for @documentsCode.
  ///
  /// In ru, this message translates to:
  /// **'Код документа'**
  String get documentsCode;

  /// No description provided for @documentsCopyCode.
  ///
  /// In ru, this message translates to:
  /// **'Скопировать код'**
  String get documentsCopyCode;

  /// No description provided for @documentsCodeCopied.
  ///
  /// In ru, this message translates to:
  /// **'Код скопирован'**
  String get documentsCodeCopied;

  /// No description provided for @documentsOpenPdf.
  ///
  /// In ru, this message translates to:
  /// **'Открыть PDF'**
  String get documentsOpenPdf;

  /// No description provided for @documentsActions.
  ///
  /// In ru, this message translates to:
  /// **'Действия'**
  String get documentsActions;

  /// No description provided for @documentsWithdraw.
  ///
  /// In ru, this message translates to:
  /// **'Отозвать'**
  String get documentsWithdraw;

  /// No description provided for @documentsWithdrawTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отозвать документ?'**
  String get documentsWithdrawTitle;

  /// No description provided for @documentsWithdrawReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина (необязательно)'**
  String get documentsWithdrawReason;

  /// No description provided for @documentsReject.
  ///
  /// In ru, this message translates to:
  /// **'Отказать'**
  String get documentsReject;

  /// No description provided for @documentsRejectTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отказаться подписывать?'**
  String get documentsRejectTitle;

  /// No description provided for @documentsEcpTitle.
  ///
  /// In ru, this message translates to:
  /// **'Моя ЭЦП'**
  String get documentsEcpTitle;

  /// No description provided for @documentsEcpNone.
  ///
  /// In ru, this message translates to:
  /// **'ЭЦП не привязана'**
  String get documentsEcpNone;

  /// No description provided for @documentsEcpPending.
  ///
  /// In ru, this message translates to:
  /// **'Ждёт проверки сотрудником'**
  String get documentsEcpPending;

  /// No description provided for @documentsEcpRejected.
  ///
  /// In ru, this message translates to:
  /// **'Привязка отклонена'**
  String get documentsEcpRejected;

  /// No description provided for @documentsEcpMismatch.
  ///
  /// In ru, this message translates to:
  /// **'ЭЦП не совпала с профилем'**
  String get documentsEcpMismatch;

  /// No description provided for @documentsEcpConfirmed.
  ///
  /// In ru, this message translates to:
  /// **'ЭЦП привязана'**
  String get documentsEcpConfirmed;

  /// No description provided for @documentsEcpUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Состояние неизвестно'**
  String get documentsEcpUnknown;

  /// No description provided for @documentsEcpBind.
  ///
  /// In ru, this message translates to:
  /// **'Привязать ЭЦП'**
  String get documentsEcpBind;

  /// No description provided for @documentsEcpRebind.
  ///
  /// In ru, this message translates to:
  /// **'Привязать заново'**
  String get documentsEcpRebind;

  /// No description provided for @documentsEcpOwner.
  ///
  /// In ru, this message translates to:
  /// **'Владелец'**
  String get documentsEcpOwner;

  /// No description provided for @documentsEcpBoundAt.
  ///
  /// In ru, this message translates to:
  /// **'Привязана'**
  String get documentsEcpBoundAt;

  /// No description provided for @documentsEcpNeeded.
  ///
  /// In ru, this message translates to:
  /// **'Без привязки подписать документ нельзя.'**
  String get documentsEcpNeeded;

  /// No description provided for @documentsSigningTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подпись ЭЦП'**
  String get documentsSigningTitle;

  /// No description provided for @documentsBindingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Привязка ЭЦП'**
  String get documentsBindingTitle;

  /// No description provided for @documentsSigningReal.
  ///
  /// In ru, this message translates to:
  /// **'Подпись настоящая, отменить её нельзя.'**
  String get documentsSigningReal;

  /// No description provided for @documentsSigningSees.
  ///
  /// In ru, this message translates to:
  /// **'PDF, ваши ФИО и ИИН увидит сервис SIGEX.'**
  String get documentsSigningSees;

  /// No description provided for @documentsBindingSees.
  ///
  /// In ru, this message translates to:
  /// **'Ваши ФИО и ИИН увидит сервис SIGEX.'**
  String get documentsBindingSees;

  /// No description provided for @documentsSigningConsent.
  ///
  /// In ru, this message translates to:
  /// **'Мне это понятно, согласие даю'**
  String get documentsSigningConsent;

  /// No description provided for @documentsSigningOwner.
  ///
  /// In ru, this message translates to:
  /// **'Подпись на имя: {name}'**
  String documentsSigningOwner(String name);

  /// No description provided for @documentsOpenEgov.
  ///
  /// In ru, this message translates to:
  /// **'Открыть eGov mobile'**
  String get documentsOpenEgov;

  /// No description provided for @documentsOpenEgovBusiness.
  ///
  /// In ru, this message translates to:
  /// **'Открыть eGov Business'**
  String get documentsOpenEgovBusiness;

  /// No description provided for @documentsSigningWaiting.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите в eGov mobile'**
  String get documentsSigningWaiting;

  /// No description provided for @documentsSigningScanned.
  ///
  /// In ru, this message translates to:
  /// **'Открыто в eGov mobile'**
  String get documentsSigningScanned;

  /// No description provided for @documentsSigningLater.
  ///
  /// In ru, this message translates to:
  /// **'Результат сохранится, даже если закрыть приложение.'**
  String get documentsSigningLater;

  /// No description provided for @documentsSigningOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Приложение не открылось. Отсканируйте QR другим телефоном.'**
  String get documentsSigningOpenFailed;

  /// No description provided for @documentsSigningLinkFailed.
  ///
  /// In ru, this message translates to:
  /// **'Приложение не открылось. Проверьте, что оно установлено.'**
  String get documentsSigningLinkFailed;

  /// No description provided for @documentsSigningQr.
  ///
  /// In ru, this message translates to:
  /// **'QR для другого телефона'**
  String get documentsSigningQr;

  /// No description provided for @documentsSigningOffline.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи. Проверим снова сами.'**
  String get documentsSigningOffline;

  /// No description provided for @documentsSigningSigned.
  ///
  /// In ru, this message translates to:
  /// **'Документ подписан'**
  String get documentsSigningSigned;

  /// No description provided for @documentsBindingSigned.
  ///
  /// In ru, this message translates to:
  /// **'ЭЦП отправлена'**
  String get documentsBindingSigned;

  /// No description provided for @documentsSigningCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменено в eGov mobile'**
  String get documentsSigningCancelled;

  /// No description provided for @documentsSigningExpired.
  ///
  /// In ru, this message translates to:
  /// **'Время вышло'**
  String get documentsSigningExpired;

  /// No description provided for @documentsSigningFailed.
  ///
  /// In ru, this message translates to:
  /// **'Подпись не принята'**
  String get documentsSigningFailed;

  /// No description provided for @documentsSigningAgain.
  ///
  /// In ru, this message translates to:
  /// **'Начать заново'**
  String get documentsSigningAgain;

  /// No description provided for @documentsSigningBusy.
  ///
  /// In ru, this message translates to:
  /// **'Сначала завершите начатую подпись'**
  String get documentsSigningBusy;

  /// No description provided for @documentsSigningContinue.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get documentsSigningContinue;

  /// No description provided for @documentsSigningUnfinished.
  ///
  /// In ru, this message translates to:
  /// **'Подпись не завершена'**
  String get documentsSigningUnfinished;

  /// No description provided for @documentsBindingUnfinished.
  ///
  /// In ru, this message translates to:
  /// **'Привязка ЭЦП не завершена'**
  String get documentsBindingUnfinished;

  /// No description provided for @documentsErrorForm.
  ///
  /// In ru, this message translates to:
  /// **'Отправить нельзя'**
  String get documentsErrorForm;

  /// No description provided for @documentsErrorEcpNotBound.
  ///
  /// In ru, this message translates to:
  /// **'ЭЦП не привязана или ждёт проверки'**
  String get documentsErrorEcpNotBound;

  /// No description provided for @documentsErrorEcpRejected.
  ///
  /// In ru, this message translates to:
  /// **'Подпись другой ЭЦП, она не засчитана'**
  String get documentsErrorEcpRejected;

  /// No description provided for @documentsErrorCardNotReady.
  ///
  /// In ru, this message translates to:
  /// **'Подписали ещё не все'**
  String get documentsErrorCardNotReady;

  /// No description provided for @documentsErrorAlreadySigned.
  ///
  /// In ru, this message translates to:
  /// **'Вы уже подписали этот документ'**
  String get documentsErrorAlreadySigned;

  /// No description provided for @documentsErrorNotYourTurn.
  ///
  /// In ru, this message translates to:
  /// **'Сначала подписывают другие'**
  String get documentsErrorNotYourTurn;

  /// No description provided for @documentsErrorClosed.
  ///
  /// In ru, this message translates to:
  /// **'Документ уже закрыт'**
  String get documentsErrorClosed;

  /// No description provided for @documentsErrorComplete.
  ///
  /// In ru, this message translates to:
  /// **'Документ подписан всеми, отозвать нельзя'**
  String get documentsErrorComplete;

  /// No description provided for @documentsErrorChanged.
  ///
  /// In ru, this message translates to:
  /// **'Файл повреждён. Сообщите в университет.'**
  String get documentsErrorChanged;

  /// No description provided for @documentsErrorFileMissing.
  ///
  /// In ru, this message translates to:
  /// **'Файла нет. Сообщите в университет.'**
  String get documentsErrorFileMissing;

  /// No description provided for @documentsErrorReason.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте длину причины'**
  String get documentsErrorReason;

  /// No description provided for @documentsErrorRequestClosed.
  ///
  /// In ru, this message translates to:
  /// **'Срок подачи прошёл или оценки ещё нет'**
  String get documentsErrorRequestClosed;

  /// No description provided for @documentsErrorRequestExists.
  ///
  /// In ru, this message translates to:
  /// **'Такое заявление уже подано'**
  String get documentsErrorRequestExists;

  /// No description provided for @documentsErrorRequestPending.
  ///
  /// In ru, this message translates to:
  /// **'Другое заявление по этому экзамену ещё рассматривают'**
  String get documentsErrorRequestPending;

  /// No description provided for @documentsErrorRequestTooMany.
  ///
  /// In ru, this message translates to:
  /// **'Сначала подпишите или отзовите начатые заявления'**
  String get documentsErrorRequestTooMany;

  /// No description provided for @documentsErrorTemplate.
  ///
  /// In ru, this message translates to:
  /// **'Заявление не опубликовано. Обратитесь в учебный отдел.'**
  String get documentsErrorTemplate;

  /// No description provided for @documentsErrorRateLimited.
  ///
  /// In ru, this message translates to:
  /// **'Слишком часто. Подождите минуту.'**
  String get documentsErrorRateLimited;

  /// No description provided for @documentsErrorNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Не найдено'**
  String get documentsErrorNotFound;

  /// No description provided for @documentsErrorForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа'**
  String get documentsErrorForbidden;

  /// No description provided for @documentsErrorTemporary.
  ///
  /// In ru, this message translates to:
  /// **'Документы временно недоступны'**
  String get documentsErrorTemporary;

  /// No description provided for @documentsErrorGeneric.
  ///
  /// In ru, this message translates to:
  /// **'Не получилось. Попробуйте ещё раз.'**
  String get documentsErrorGeneric;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'kk', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'kk':
      return AppLocalizationsKk();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
