import 'package:flutter/services.dart';

import '../platform/web_support.dart';

class MobileDeviceInfo {
  const MobileDeviceInfo({
    required this.clientType,
    required this.deviceModel,
    required this.osVersion,
    required this.appVersion,
  });
  final String clientType;
  final String deviceModel;
  final String osVersion;
  final String appVersion;
}

abstract interface class MobileDeviceInfoService {
  Future<MobileDeviceInfo> read();
}

class PlatformMobileDeviceInfoService implements MobileDeviceInfoService {
  static const _channel = MethodChannel('uts.mobile/device_info');

  /// Client type the browser build reports at sign-in. See [read].
  static const webClientType = String.fromEnvironment(
    'WEB_CLIENT_TYPE',
    defaultValue: 'webapp',
  );

  /// Build version reported by the browser build; pass `--dart-define=APP_VERSION=1.0.0+1`.
  static const webAppVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0+1',
  );

  @override
  Future<MobileDeviceInfo> read() async {
    // The native channel does not exist in a browser. The default `webapp` is deliberately not `web`
    // (the gateway treats `web` as the cookie session of the university site).
    // The sign-in API currently accepts only `Android` or `iOS`: a STAGING-ONLY build may pass
    // `--dart-define=WEB_CLIENT_TYPE=Android` to get past it. Never do that for production; the
    // right fix is a `Web` client type on the backend.
    if (isWebApp) {
      return const MobileDeviceInfo(
        clientType: webClientType,
        deviceModel: 'browser',
        osVersion: 'web',
        appVersion: webAppVersion,
      );
    }
    final value = await _channel.invokeMapMethod<String, dynamic>('read');
    if (value == null) {
      throw const FormatException('Device information unavailable.');
    }
    return MobileDeviceInfo(
      clientType: value['clientType']?.toString() ?? '',
      deviceModel: value['deviceModel']?.toString() ?? '',
      osVersion: value['osVersion']?.toString() ?? '',
      appVersion: value['appVersion']?.toString() ?? '',
    );
  }
}
