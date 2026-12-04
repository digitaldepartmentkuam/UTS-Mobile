/// Local protection is independent of the server session.
class AppLockSettings {
  const AppLockSettings({
    this.setupHandled = false,
    this.pinEnabled = false,
    this.biometricEnabled = false,
    this.failedAttempts = 0,
    this.blockedUntil,
  });

  final bool setupHandled;
  final bool pinEnabled;
  final bool biometricEnabled;
  final int failedAttempts;
  final DateTime? blockedUntil;

  bool isBlocked(DateTime now) => blockedUntil?.isAfter(now) ?? false;
}

enum PinCheck { accepted, rejected, blocked }

class PinCheckResult {
  const PinCheckResult(this.result, this.settings);
  final PinCheck result;
  final AppLockSettings settings;
}

enum BiometricResult { success, canceled, unavailable, lockedOut, error }

abstract interface class BiometricService {
  Future<bool> isAvailable();
  Future<BiometricResult> authenticate(String localizedReason);
  Future<void> cancel();
}
