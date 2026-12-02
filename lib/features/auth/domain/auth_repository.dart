import 'auth_user.dart';
import 'mobile_session.dart';

/// Разрешённые изменения профиля, отправляемые только для заданных полей.
class AuthProfileUpdate {
  const AuthProfileUpdate({
    this.username,
    this.phoneNumber,
    this.currentPassword,
    this.newPassword,
  });

  final String? username;
  final String? phoneNumber;
  final String? currentPassword;
  final String? newPassword;

  Map<String, String> toJson() {
    final result = <String, String>{};
    if (username case final value?) result['username'] = value;
    if (phoneNumber case final value?) result['phoneNumber'] = value;
    if (currentPassword case final value?) result['currentPassword'] = value;
    if (newPassword case final value?) result['newPassword'] = value;
    return result;
  }
}

/// Контракт серверной авторизации и профиля текущего пользователя.
///
/// Реализация обязана сохранять различие между login 401 и protected 401 и не
/// должна обходить session policies существующего ApiClient.
abstract interface class AuthRepository {
  Future<AuthUser?> restoreSession();
  Future<AuthUser> login(String username, String password);
  Future<AuthUser> getCurrentUser();
  Future<void> updateProfile(AuthProfileUpdate update);
  Future<void> logout();
  Future<void> clearLocalSession();
  Future<List<MobileSession>> getMobileSessions();
  Future<void> revokeMobileSession(String sessionIdEnc);
  Future<void> logoutAll(String currentPassword);
  Future<void> logoutOthers(String currentPassword);
}
