class AppConfig {
  static const productionOrigin = 'https://uts.kuam.kz';
  static const stagingOrigin = 'https://staging-mobile.uts.kuam.kz';

  static const _trustedOrigins = [productionOrigin, stagingOrigin];

  static final _trustedHosts = Set<String>.unmodifiable(
    _trustedOrigins.map((origin) => Uri.parse(origin).host),
  );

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

  /// Include a gateway path, if configured, so paths on one host are distinct.
  static String? apiEnvironmentId(String url) {
    if (url.codeUnits.any(
      (unit) => unit <= 0x20 || unit >= 0x7f || unit == 92,
    )) {
      return null;
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        uri.authority.contains('@') ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return uri
        .replace(path: uri.path.replaceFirst(RegExp(r'/+$'), ''))
        .toString();
  }

  static Uri? attendanceQrScanOrigin({
    String apiUrl = apiBaseUrl,
    String qrUrl = qrOrigin,
  }) {
    final api = apiEnvironmentId(apiUrl);
    final qr = apiEnvironmentId(qrUrl);

    if (api == null || qr == null) return null;

    final apiUri = Uri.parse(api);
    final qrUri = Uri.parse(qr);

    if (_trustedHosts.contains(apiUri.host) ||
        _trustedHosts.contains(qrUri.host)) {
      return attendanceAppLinkOrigin(apiUrl: apiUrl, qrUrl: qrUrl);
    }

    // Local gateways still support QR,
    // with the same origin as the API.
    return apiUri.origin == qrUri.origin && qrUri.path.isEmpty ? qrUri : null;
  }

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
    for (final origin in _trustedOrigins) {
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
