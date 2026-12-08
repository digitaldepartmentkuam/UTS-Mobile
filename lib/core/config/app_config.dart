class AppConfig {
  /// Verified deployment repeat window; zero disables ambiguous-token replay.
  static const refreshRepeatSeconds = int.fromEnvironment(
    'MOBILE_REFRESH_REPEAT_WINDOW_SECONDS',
    defaultValue: 0,
  );
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://uts.kuam.kz',
  );

  static const qrOrigin = String.fromEnvironment(
    'QR_ORIGIN',
    defaultValue: 'https://uts.kuam.kz',
  );

  static const admissionsUniversityName = String.fromEnvironment(
    'ADMISSIONS_UNIVERSITY_NAME',
    defaultValue: 'Официальное наименование университета уточняется (демо)',
  );

  static const admissionsRectorName = String.fromEnvironment(
    'ADMISSIONS_RECTOR_NAME',
    defaultValue: 'ФИО ректора уточняется (демо)',
  );
}
