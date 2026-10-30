import 'auth_user.dart';

abstract interface class AuthRepository {
  Future<bool> hasSession();
  Future<AuthUser> login(String username, String password);
  Future<AuthUser> getCurrentUser();
  Future<void> logout();
  Future<void> clearLocalSession();
}
