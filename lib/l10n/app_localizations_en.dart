// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'UTS Mobile';

  @override
  String get applicant => 'Applicant';

  @override
  String get student => 'Student';

  @override
  String get tuitionTitle => 'Tuition fees';

  @override
  String get academicYear => 'Academic year';

  @override
  String get perYear => 'per year';

  @override
  String get demoData => 'Demo data';

  @override
  String get demoWarning => 'Prices are for testing purposes only.';

  @override
  String get tuitionUnavailable => 'Tuition fees are not published yet';

  @override
  String get retry => 'Retry';

  @override
  String get admissionBannerLabel => 'UNIVERSITY ADMISSIONS';

  @override
  String get admissionBannerTitle => 'Your journey starts here';

  @override
  String get admissionBannerDescription =>
      'Everything future students need in one app.';

  @override
  String get admissionSection => 'Admissions';

  @override
  String get programsTitle => 'Educational programs';

  @override
  String get programsSubtitle => 'Programs and fields of study';

  @override
  String get tuitionSubtitle => 'Tuition information';

  @override
  String get calendarTitle => 'Admission calendar';

  @override
  String get calendarSubtitle => 'Important dates';

  @override
  String get documentsTitle => 'Documents';

  @override
  String get documentsSubtitle => 'Required admission documents';

  @override
  String get dormitoryTitle => 'Dormitory';

  @override
  String get dormitorySubtitle => 'Accommodation and housing';

  @override
  String get contactsTitle => 'Contacts';

  @override
  String get contactsSubtitle => 'Admissions office';

  @override
  String get admissionInfo =>
      'Admission information will be updated when official university data becomes available.';

  @override
  String get tuitionSearch => 'Search educational programs';

  @override
  String get tuitionDemoWarning =>
      'Demo prices. These are not official tuition fees.';

  @override
  String get tuitionDataSource => 'Data source';

  @override
  String get tuitionApiUnavailable => 'Tuition API is not connected yet';

  @override
  String get tuitionNoResults => 'No programs found';

  @override
  String get tuitionYear => 'Academic year';
}
