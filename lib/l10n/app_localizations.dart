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
  /// **'UTS Mobile'**
  String get appTitle;

  /// No description provided for @applicant.
  ///
  /// In ru, this message translates to:
  /// **'Абитуриент'**
  String get applicant;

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

  /// No description provided for @admissionInfo.
  ///
  /// In ru, this message translates to:
  /// **'Информация о поступлении обновляется после получения официальных данных университета.'**
  String get admissionInfo;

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
  /// **'Доступ подтверждается защищённой серверной сессией'**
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
  /// **'Уважительно'**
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
