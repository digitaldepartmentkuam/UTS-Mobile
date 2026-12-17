import 'package:flutter/foundation.dart';

class AppEndpoints {
  const AppEndpoints._(this.api);

  final Uri api;

  Uri get notificationsRealtime => api
      .resolve('/hubs/notifications')
      .replace(scheme: api.scheme == 'https' ? 'wss' : 'ws');
}

class AppConfig {
  static const productionOrigin = 'https://uts.kuam.kz';
  static const stagingOrigin = 'https://staging-mobile.uts.kuam.kz';

  static const _trustedOrigins = [productionOrigin, stagingOrigin];

  static const _debugOrigins = [
    'http://127.0.0.1:5000',
    'http://10.0.2.2:5000',
    'http://localhost:5000',
    'http://localhost:5173',
  ];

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

  static final AppEndpoints endpoints =
      resolveEndpoints(apiUrl: apiBaseUrl, qrUrl: qrOrigin) ??
      (throw StateError('Invalid API environment'));

  static AppEndpoints? resolveEndpoints({
    String apiUrl = apiBaseUrl,
    String? qrUrl,
    bool debug = kDebugMode,
  }) {
    final api = _allowedOrigin(apiUrl, debug: debug);
    final qr = _allowedOrigin(qrUrl ?? apiUrl, debug: debug);
    return api != null && qr == api ? AppEndpoints._(api) : null;
  }

  static Uri? _allowedOrigin(String url, {required bool debug}) {
    if (url.codeUnits.any((unit) => unit <= 0x20 || unit >= 0x7f)) return null;
    final raw = url.toLowerCase();
    // Match the original spelling before URI normalization can hide a path,
    // user info or another non-origin part.
    for (final origin in _trustedOrigins) {
      if (raw == origin ||
          raw == '$origin/' ||
          raw == '$origin:443' ||
          raw == '$origin:443/') {
        return Uri.parse(origin);
      }
    }
    if (debug) {
      for (final origin in _debugOrigins) {
        if (raw == origin || raw == '$origin/') return Uri.parse(origin);
      }
    }
    return null;
  }

  static Uri? attendanceQrScanOrigin({
    String apiUrl = apiBaseUrl,
    String qrUrl = qrOrigin,
  }) => resolveEndpoints(apiUrl: apiUrl, qrUrl: qrUrl)?.api;

  static Uri? attendanceAppLinkOrigin({
    String apiUrl = apiBaseUrl,
    String qrUrl = qrOrigin,
  }) => resolveEndpoints(apiUrl: apiUrl, qrUrl: qrUrl, debug: false)?.api;

  static const admissionsUniversityName = String.fromEnvironment(
    'ADMISSIONS_UNIVERSITY_NAME',
    defaultValue: 'Официальное наименование университета уточняется (демо)',
  );

  static const admissionsRectorName = String.fromEnvironment(
    'ADMISSIONS_RECTOR_NAME',
    defaultValue: 'ФИО ректора уточняется (демо)',
  );
}
