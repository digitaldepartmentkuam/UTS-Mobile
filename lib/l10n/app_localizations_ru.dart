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
  String get calendarTypeDocuments => 'Приём документов';

  @override
  String get calendarTypeExam => 'Вступительные испытания';

  @override
  String get calendarTypeConsultation => 'Консультация';

  @override
  String get calendarTypeResults => 'Публикация результатов';

  @override
  String get calendarTypeOther => 'Другое мероприятие';
}
