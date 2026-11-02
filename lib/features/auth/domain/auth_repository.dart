import 'auth_user.dart';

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

abstract interface class AuthRepository {
  Future<bool> hasSession();
  Future<AuthUser> login(String username, String password);
  Future<AuthUser> getCurrentUser();
  Future<void> updateProfile(AuthProfileUpdate update);
  Future<void> logout();
  Future<void> clearLocalSession();
}
