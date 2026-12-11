import 'package:flutter_application_1/core/platform/web_support.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => debugSetWebApp(null));

  test('browser build reports the webapp client without the native channel', () async {
    debugSetWebApp(true);
    final info = await PlatformMobileDeviceInfoService().read();
    // `web` is the university site cookie session on the gateway; the app must never send it.
    expect(info.clientType, 'webapp');
    expect(info.clientType, isNot('web'));
    expect(info.deviceModel, 'browser');
    expect(info.appVersion, matches(RegExp(r'^\d+\.\d+\.\d+\+\d+$')));
  });

  test('mobile build still reads the native channel', () async {
    debugSetWebApp(false);
    TestWidgetsFlutterBinding.ensureInitialized();
    await expectLater(
      PlatformMobileDeviceInfoService().read(),
      throwsA(isA<Exception>()),
    );
  });
}
