import 'package:flutter/services.dart';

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

  @override
  Future<MobileDeviceInfo> read() async {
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
