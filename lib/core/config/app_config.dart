class AppConfig {
  static const productionOrigin = 'https://uts.kuam.kz';
  static const stagingOrigin = 'https://staging-mobile.uts.kuam.kz';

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
    defaultValue: apiBaseUrl,
  );

  static Uri? attendanceAppLinkOrigin({
    String apiUrl = apiBaseUrl,
    String qrUrl = qrOrigin,
  }) {
    if (apiUrl.codeUnits.any((unit) => unit > 0x7f) ||
        qrUrl.codeUnits.any((unit) => unit > 0x7f)) {
      return null;
    }
    final api = apiUrl.toLowerCase();
    final qr = qrUrl.toLowerCase();
    for (final origin in const [productionOrigin, stagingOrigin]) {
      // Match the raw origin so URI normalization cannot hide an extra path.
      final spellings = [origin, '$origin/', '$origin:443', '$origin:443/'];
      if (spellings.contains(api) && spellings.contains(qr)) {
        return Uri.parse(origin);
      }
    }
    return null;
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
