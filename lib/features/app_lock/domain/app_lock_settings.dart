/// Local protection is independent of the server session.
class AppLockSettings {
  const AppLockSettings({
    this.setupHandled = false,
    this.pinEnabled = false,
    this.biometricEnabled = false,
    this.failedAttempts = 0,
    this.cooldown,
  });

  final bool setupHandled;
  final bool pinEnabled;
  final bool biometricEnabled;
  final int failedAttempts;
  final PinCooldown? cooldown;
}

class PinCooldown {
  PinCooldown(Duration duration, Duration Function() elapsed)
    : _elapsed = elapsed,
      _deadline = elapsed() + duration;

  final Duration Function() _elapsed;
  final Duration _deadline;

  Duration get remaining {
    final duration = _deadline - _elapsed();
    return duration.isNegative ? Duration.zero : duration;
  }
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
