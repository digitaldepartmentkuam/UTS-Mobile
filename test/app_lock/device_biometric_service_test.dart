import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_application_1/features/app_lock/data/device_biometric_service.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';

class _PlatformAuth implements LocalAuthentication {
  LocalAuthExceptionCode? error;
  bool enrolled = true;
  bool supported = true;
  bool result = true;
  Invocation? request;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #canCheckBiometrics) {
      return Future.value(supported);
    }
    if (invocation.memberName == #getAvailableBiometrics) {
      return Future.value(enrolled ? [BiometricType.face] : <BiometricType>[]);
    }
    if (invocation.memberName == #authenticate) {
      request = invocation;
      if (error != null) {
        return Future<bool>.error(LocalAuthException(code: error!));
      }
      return Future.value(result);
    }
    if (invocation.memberName == #stopAuthentication) return Future.value(true);
    return super.noSuchMethod(invocation);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _PlatformAuth plugin;
  late DeviceBiometricService service;
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    plugin = _PlatformAuth();
    service = DeviceBiometricService(authentication: plugin);
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });
  test(
    'requires enrolled biometrics and forbids silent device passcode fallback',
    () async {
      expect(await service.isAvailable(), true);
      expect(
        await service.authenticate('localized reason'),
        BiometricResult.success,
      );
      expect(plugin.request!.namedArguments[#biometricOnly], true);
      expect(
        plugin.request!.namedArguments[#persistAcrossBackgrounding],
        false,
      );
      plugin.enrolled = false;
      expect(await service.isAvailable(), false);
      plugin.enrolled = true;
      plugin.supported = false;
      expect(await service.isAvailable(), false);
      await service.cancel();
    },
  );
  for (final code in [
    LocalAuthExceptionCode.userCanceled,
    LocalAuthExceptionCode.systemCanceled,
    LocalAuthExceptionCode.userRequestedFallback,
    LocalAuthExceptionCode.timeout,
  ]) {
    test('$code maps to app PIN fallback', () async {
      plugin.error = code;
      expect(await service.authenticate('reason'), BiometricResult.canceled);
    });
  }
  for (final code in [
    LocalAuthExceptionCode.temporaryLockout,
    LocalAuthExceptionCode.biometricLockout,
  ]) {
    test('$code never switches to device PIN', () async {
      plugin.error = code;
      expect(await service.authenticate('reason'), BiometricResult.lockedOut);
    });
  }
  test('missing equipment, enrollment and unexpected platform errors do not grant access', () async {
    for (final code in [
      LocalAuthExceptionCode.noBiometricHardware,
      LocalAuthExceptionCode.noBiometricsEnrolled,
      LocalAuthExceptionCode.noCredentialsSet,
    ]) {
      plugin.error = code;
      expect(await service.authenticate('reason'), BiometricResult.unavailable);
    }
    plugin.error = LocalAuthExceptionCode.deviceError;
    expect(await service.authenticate('reason'), BiometricResult.error);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    plugin.error = null;
    expect(await service.authenticate('reason'), BiometricResult.success);
  });
  test(
    'desktop does not use Windows Hello, which cannot enforce biometricOnly',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(await service.isAvailable(), false);
      expect(await service.authenticate('reason'), BiometricResult.unavailable);
      expect(plugin.request, isNull);
    },
  );
}
