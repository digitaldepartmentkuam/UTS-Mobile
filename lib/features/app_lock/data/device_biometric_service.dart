import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import '../domain/app_lock_settings.dart';

class DeviceBiometricService implements BiometricService {
  DeviceBiometricService({LocalAuthentication? authentication})
    : _auth = authentication ?? LocalAuthentication();
  final LocalAuthentication _auth;

  bool get _mobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<bool> isAvailable() async {
    if (!_mobile) return false;
    try {
      return await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<BiometricResult> authenticate(String localizedReason) async {
    if (!_mobile) return BiometricResult.unavailable;
    try {
      return await _auth.authenticate(
            localizedReason: localizedReason,
            biometricOnly: true,
            persistAcrossBackgrounding: false,
          )
          ? BiometricResult.success
          : BiometricResult.canceled;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.userRequestedFallback ||
        LocalAuthExceptionCode.timeout => BiometricResult.canceled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => BiometricResult.lockedOut,
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
          BiometricResult.unavailable,
        _ => BiometricResult.error,
      };
    } catch (_) {
      return BiometricResult.error;
    }
  }

  @override
  Future<void> cancel() async {
    if (!_mobile) return;
    try {
      await _auth.stopAuthentication();
    } catch (_) {
      /* No access granted. */
    }
  }
}
