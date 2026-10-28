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
