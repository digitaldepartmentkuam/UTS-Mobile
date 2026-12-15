import 'app_lock_settings.dart';

abstract interface class AppLockRepository {
  Future<bool> hasProtection();

  /// Called only after server authentication. A password login starts a new
  /// local session; restoration keeps its persistent opaque binding.
  Future<String> bindSession({
    required bool passwordLogin,
    bool protectionExpected = false,
  });
  Future<AppLockSettings> load(String account);
  Future<AppLockSettings> skipSetup(String account);
  Future<AppLockSettings> savePin(String account, String pin);
  Future<PinCheckResult> verify(String account, String pin);
  Future<AppLockSettings> setBiometric(String account, bool enabled);
  Future<AppLockSettings> disable(String account);
  Future<void> clear(String account);
}
