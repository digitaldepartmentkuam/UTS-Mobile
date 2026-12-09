class AppConfig {
  static const productionOrigin = 'https://uts.kuam.kz';

  /// Verified deployment repeat window; zero disables ambiguous-token replay.
  static const refreshRepeatSeconds = int.fromEnvironment(
    'MOBILE_REFRESH_REPEAT_WINDOW_SECONDS',
    defaultValue: 0,
  );
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: productionOrigin,
  );

  static const qrOrigin = String.fromEnvironment(
    'QR_ORIGIN',
    defaultValue: productionOrigin,
  );

  static Uri? attendanceAppLinkOrigin({
    String apiUrl = apiBaseUrl,
    String qrUrl = qrOrigin,
  }) {
    final production = Uri.parse(productionOrigin);
    bool matches(String url) {
      final uri = Uri.tryParse(url);
      return uri != null && (uri.path.isEmpty || uri.path == '/') && uri.replace(path: '') == production;
    }

    return matches(apiUrl) && matches(qrUrl) ? production : null;
  }

  static const admissionsUniversityName = String.fromEnvironment(
    'ADMISSIONS_UNIVERSITY_NAME',
    defaultValue: 'Официальное наименование университета уточняется (демо)',
  );

  static const admissionsRectorName = String.fromEnvironment(
    'ADMISSIONS_RECTOR_NAME',
    defaultValue: 'ФИО ректора уточняется (демо)',
  );
}
