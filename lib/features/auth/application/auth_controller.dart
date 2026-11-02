import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/auth/data/api_auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';

enum AuthStatus {
  checkingSession,
  unauthenticated,
  loggingIn,
  authenticated,
  error,
}

enum AuthMessage {
  invalidRequest,
  invalidCredentials,
  forbidden,
  routeUnavailable,
  rateLimited,
  server,
  timeout,
  connection,
  tls,
  invalidResponse,
  notStudent,
  unknown,
}

class AuthState {
  const AuthState(this.status, {this.user, this.message});

  const AuthState.checking() : this(AuthStatus.checkingSession);
  const AuthState.unauthenticated() : this(AuthStatus.unauthenticated);
  const AuthState.loggingIn() : this(AuthStatus.loggingIn);
  const AuthState.authenticated(AuthUser user)
    : this(AuthStatus.authenticated, user: user);
  const AuthState.error(AuthMessage message)
    : this(AuthStatus.error, message: message);

  final AuthStatus status;
  final AuthUser? user;
  final AuthMessage? message;
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(ref.watch(apiClientProvider));
});

final authStateProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState.checking();

  Future<void> checkSession() async {
    state = const AuthState.checking();
    final repository = ref.read(authRepositoryProvider);
    try {
      if (!await repository.hasSession()) {
        state = const AuthState.unauthenticated();
        return;
      }
      final user = await repository.getCurrentUser();
      if (!user.isStudent) {
        await _discardNonStudentSession(repository);
        return;
      }
      state = AuthState.authenticated(user);
    } on AuthFailure catch (failure) {
      if (failure.type == AuthFailureType.invalidCredentials) {
        await repository.clearLocalSession();
        state = const AuthState.unauthenticated();
      } else {
        state = AuthState.error(_messageFor(failure.type));
      }
    } catch (_) {
      state = const AuthState.error(AuthMessage.unknown);
    }
  }

  Future<AuthUser?> login(String username, String password) async {
    if (state.status == AuthStatus.loggingIn) return null;
    state = const AuthState.loggingIn();
    final repository = ref.read(authRepositoryProvider);
    try {
      final user = await repository.login(username, password);
      if (!user.isStudent) {
        await _discardNonStudentSession(repository);
        return null;
      }
      state = AuthState.authenticated(user);
      return user;
    } on AuthFailure catch (failure) {
      await repository.clearLocalSession();
      state = AuthState.error(_messageFor(failure.type));
      return null;
    } catch (_) {
      await repository.clearLocalSession();
      state = const AuthState.error(AuthMessage.unknown);
      return null;
    }
  }

  Future<void> logout() async {
    final repository = ref.read(authRepositoryProvider);
    try {
      await repository.logout();
    } catch (_) {
      await repository.clearLocalSession();
    } finally {
      state = const AuthState.unauthenticated();
    }
  }

  Future<AuthUser?> refreshCurrentUser() async {
    if (state.status != AuthStatus.authenticated) return null;
    try {
      final user = await ref.read(authRepositoryProvider).getCurrentUser();
      if (!user.isStudent) return null;
      state = AuthState.authenticated(user);
      return user;
    } catch (_) {
      return null;
    }
  }

  Future<void> _discardNonStudentSession(AuthRepository repository) async {
    try {
      await repository.logout();
    } catch (_) {
      await repository.clearLocalSession();
    }
    state = const AuthState.error(AuthMessage.notStudent);
  }

  AuthMessage _messageFor(AuthFailureType type) => switch (type) {
    AuthFailureType.invalidRequest => AuthMessage.invalidRequest,
    AuthFailureType.invalidCredentials => AuthMessage.invalidCredentials,
    AuthFailureType.forbidden => AuthMessage.forbidden,
    AuthFailureType.routeUnavailable => AuthMessage.routeUnavailable,
    AuthFailureType.rateLimited => AuthMessage.rateLimited,
    AuthFailureType.server => AuthMessage.server,
    AuthFailureType.timeout => AuthMessage.timeout,
    AuthFailureType.connection => AuthMessage.connection,
    AuthFailureType.tls => AuthMessage.tls,
    AuthFailureType.invalidResponse => AuthMessage.invalidResponse,
    AuthFailureType.unknown => AuthMessage.unknown,
  };
}
