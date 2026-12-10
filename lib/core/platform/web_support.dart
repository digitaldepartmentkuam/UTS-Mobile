import 'package:flutter/foundation.dart';

/// Whether the app runs as the browser (web) build.
///
/// Mobile-only features (attendance check-in, document files, biometrics, push) must check this
/// and show a "use the mobile app" notice instead of failing. Tests can override the value.
bool get isWebApp => _debugOverride ?? kIsWeb;

bool? _debugOverride;

@visibleForTesting
void debugSetWebApp(bool? value) => _debugOverride = value;
