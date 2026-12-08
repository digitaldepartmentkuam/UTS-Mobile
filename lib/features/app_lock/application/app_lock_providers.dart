import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/device_biometric_service.dart';
import '../data/secure_app_lock_repository.dart';
import '../domain/app_lock_repository.dart';
import '../domain/app_lock_settings.dart';

final appLockRepositoryProvider = Provider<AppLockRepository>(
  (ref) => SecureAppLockRepository(),
);
final biometricServiceProvider = Provider<BiometricService>(
  (ref) => DeviceBiometricService(),
);
