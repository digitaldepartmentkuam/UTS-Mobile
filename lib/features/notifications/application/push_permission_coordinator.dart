import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_storage_keys.dart';
import '../domain/push_gateway.dart';

/// Installation-scoped OS permission. Independent of auth and FCM registration.
class PushPermissionCoordinator {
  PushPermissionCoordinator(this._gateway);
  final PushGateway _gateway;
  Future<PushPermission>? _inFlight;

  Future<PushPermission> requestOnce() => _run(explicit: false);
  Future<PushPermission> requestFromUser() => _run(explicit: true);

  Future<PushPermission> _run({required bool explicit}) {
    final pending = _inFlight;
    if (pending != null) return pending;
    late final Future<PushPermission> operation;
    operation = _request(explicit: explicit).whenComplete(() {
      if (identical(_inFlight, operation)) _inFlight = null;
    });
    return _inFlight = operation;
  }

  Future<PushPermission> _request({required bool explicit}) async {
    try {
      if (!await _gateway.initialize()) return PushPermission.notDetermined;
      final permission = await _gateway.permission();
      final prefs = await SharedPreferences.getInstance();
      if (permission == PushPermission.granted) {
        if (prefs.getBool(AppStorageKeys.pushPermissionRequested) != true) {
          await prefs.setBool(AppStorageKeys.pushPermissionRequested, true);
        }
        return permission;
      }
      // iOS denial is final until the user changes it in system settings.
      // Android 13+ may report denied even BEFORE its first native prompt.
      if (permission == PushPermission.denied &&
          _gateway.platform != 'android') {
        return permission;
      }
      if (!explicit &&
          (prefs.getBool(AppStorageKeys.pushPermissionRequested) == true ||
              prefs.getBool(AppStorageKeys.pushEnabled) == false)) {
        return permission;
      }
      // Reserve before opening native UI, including uncertain/throwing requests.
      if (!await prefs.setBool(AppStorageKeys.pushPermissionRequested, true)) {
        return permission;
      }
      return await _gateway.requestPermission();
    } catch (_) {
      // Firebase/storage/native permission failures must never block startup.
      return PushPermission.notDetermined;
    }
  }
}
