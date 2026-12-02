import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/auth/data/api_auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';

import 'user_session_cache.dart';

enum AuthStatus {
  checkingSession,
  unauthenticated,
  loggingIn,
  syncingProfile,
  profileSyncFailed,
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

enum AuthProfileUpdateIssue {
  invalidCurrentPassword,
  usernameTaken,
  invalidPhone,
  passwordTooShort,
  sessionEnded,
  forbidden,
  rateLimited,
  timeout,
  connection,
  server,
  unknown,
}

class AuthProfileUpdateResult {
  const AuthProfileUpdateResult.success() : issue = null, syncPending = false;
  const AuthProfileUpdateResult.savedPendingSync()
    : issue = null,
      syncPending = true;
  const AuthProfileUpdateResult.failure(this.issue) : syncPending = false;

  final AuthProfileUpdateIssue? issue;
  final bool syncPending;
  bool get isSuccess => issue == null && !syncPending;
  bool get isSaved => issue == null;
}

/// Состояние проверки, входа, синхронизации профиля или активной сессии.
///
/// [authenticated] публикуется только после подтверждения полного student
/// profile через `/api/auth/me`.
class AuthState {
  const AuthState(this.status, {this.user, this.message});

  const AuthState.checking() : this(AuthStatus.checkingSession);
  const AuthState.unauthenticated() : this(AuthStatus.unauthenticated);
  const AuthState.loggingIn() : this(AuthStatus.loggingIn);
  const AuthState.syncingProfile() : this(AuthStatus.syncingProfile);
  const AuthState.profileSyncFailed(AuthMessage message)
    : this(AuthStatus.profileSyncFailed, message: message);
  const AuthState.authenticated(AuthUser user)
    : this(AuthStatus.authenticated, user: user);
  const AuthState.error(AuthMessage message)
    : this(AuthStatus.error, message: message);

  final AuthStatus status;
  final AuthUser? user;
  final AuthMessage? message;
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(deviceIdentityProvider),
    ref.watch(mobileDeviceInfoProvider),
    ref.watch(apiHandlerProvider),
  );
});

final authStateProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Управляет авторизацией и переходами состояния пользовательской сессии.
///
/// Контроллер не хранит пароль и делегирует token/generation fencing сетевой
/// инфраструктуре. Временная ошибка синхронизации профиля сохраняет сессию и
/// допускает повтор только GET `/api/auth/me`.
class AuthController extends Notifier<AuthState> {
  bool _updatingProfile = false;
  int? _syncingLoginProfileGeneration;
  Future<void>? _endingSession;

  @override
  AuthState build() {
    final subscription = ref
        .watch(sessionCoordinatorProvider)
        .expiredSessions
        .listen((event) {
          unawaited(
            _endSession(
              event.generation,
              notifyServer: false,
            ).catchError((_) {}),
          );
        });
    ref.onDispose(subscription.cancel);
    return const AuthState.checking();
  }

  Future<void> checkSession() async {
    state = const AuthState.checking();
    final generation = ref.read(sessionCoordinatorProvider).generation;
    final repository = ref.read(authRepositoryProvider);
    try {
      final user = await repository.restoreSession();
      if (user == null) {
        state = const AuthState.unauthenticated();
        return;
      }
      if (!user.isStudent) {
        await _discardNonStudentSession(repository);
        return;
      }
      state = AuthState.authenticated(user);
    } on AuthFailure catch (failure) {
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false);
      } else {
        state = AuthState.error(_messageFor(failure.type));
      }
    } catch (_) {
      state = const AuthState.error(AuthMessage.unknown);
    }
  }

  Future<AuthUser?> login(String username, String password) async {
    final currentGeneration = ref.read(sessionCoordinatorProvider).generation;
    if (state.status == AuthStatus.loggingIn ||
        _syncingLoginProfileGeneration == currentGeneration) {
      return null;
    }
    state = const AuthState.loggingIn();
    ref.invalidate(apiClientProvider);
    final repository = ref.read(authRepositoryProvider);
    final generation = ref.read(sessionCoordinatorProvider).generation;
    try {
      final loginUser = await repository.login(username, password);
      if (!loginUser.isStudent) {
        await _discardNonStudentSession(repository);
        return null;
      }
      if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        return null;
      }
      state = AuthState.authenticated(loginUser);
      return loginUser;
    } on AuthLoginProfileSyncFailure catch (error) {
      if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        return null;
      }

      final failure = error.failure;

      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false);
      } else {
        state = AuthState.profileSyncFailed(_messageFor(failure.type));
      }

      return null;
    } on AuthFailure catch (failure) {
      if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        return null;
      }
      await repository.clearLocalSession();
      invalidateUserSessionCache(ref);
      state = AuthState.error(_messageFor(failure.type));
      return null;
    } catch (_) {
      await repository.clearLocalSession();
      invalidateUserSessionCache(ref);
      state = const AuthState.error(AuthMessage.unknown);
      return null;
    }
  }

  Future<AuthUser?> retryLoginProfileSync() async {
    if (_syncingLoginProfileGeneration ==
            ref.read(sessionCoordinatorProvider).generation ||
        state.status != AuthStatus.profileSyncFailed) {
      return null;
    }
    final generation = ref.read(sessionCoordinatorProvider).generation;
    state = const AuthState.syncingProfile();
    return _syncLoginProfile(generation, ref.read(authRepositoryProvider));
  }

  Future<AuthUser?> _syncLoginProfile(
    int generation,
    AuthRepository repository,
  ) async {
    if (_syncingLoginProfileGeneration == generation) return null;
    _syncingLoginProfileGeneration = generation;
    try {
      final user = await repository.getCurrentUser();
      if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        return null;
      }
      if (!user.isStudent) {
        await _discardNonStudentSession(repository);
        return null;
      }
      invalidateUserSessionCache(ref);
      state = AuthState.authenticated(user);
      return user;
    } on AuthFailure catch (failure) {
      if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        return null;
      }
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false);
      } else {
        state = AuthState.profileSyncFailed(_messageFor(failure.type));
      }
      return null;
    } catch (_) {
      if (ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        state = const AuthState.profileSyncFailed(AuthMessage.unknown);
      }
      return null;
    } finally {
      if (_syncingLoginProfileGeneration == generation) {
        _syncingLoginProfileGeneration = null;
      }
    }
  }

  Future<void> logout() async {
    final generation = ref.read(sessionCoordinatorProvider).generation;
    await _endSession(generation, notifyServer: true);
  }

  Future<AuthUser?> refreshCurrentUser() async {
    if (state.status != AuthStatus.authenticated) return null;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    try {
      final user = await ref.read(authRepositoryProvider).getCurrentUser();
      if (!user.isStudent) return null;
      final merged = _preservePermissions(user);
      state = AuthState.authenticated(merged);
      return merged;
    } on AuthFailure catch (failure) {
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false);
      }
      return null;
    }
  }

  Future<AuthProfileUpdateResult> updateProfile(
    AuthProfileUpdate update,
  ) async {
    if (_updatingProfile || update.toJson().isEmpty) {
      return const AuthProfileUpdateResult.failure(
        AuthProfileUpdateIssue.unknown,
      );
    }
    _updatingProfile = true;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    final repository = ref.read(authRepositoryProvider);
    try {
      await repository.updateProfile(update);
    } on AuthFailure catch (failure) {
      _updatingProfile = false;
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false);
        return const AuthProfileUpdateResult.failure(
          AuthProfileUpdateIssue.sessionEnded,
        );
      }
      return AuthProfileUpdateResult.failure(_profileIssueFor(failure));
    } catch (_) {
      _updatingProfile = false;
      return const AuthProfileUpdateResult.failure(
        AuthProfileUpdateIssue.unknown,
      );
    }

    try {
      return await _syncUpdatedProfile(generation, repository);
    } finally {
      _updatingProfile = false;
    }
  }

  Future<AuthProfileUpdateResult> retryProfileSync() async {
    if (_updatingProfile || state.status != AuthStatus.authenticated) {
      return const AuthProfileUpdateResult.failure(
        AuthProfileUpdateIssue.unknown,
      );
    }
    _updatingProfile = true;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    try {
      return await _syncUpdatedProfile(
        generation,
        ref.read(authRepositoryProvider),
      );
    } finally {
      _updatingProfile = false;
    }
  }

  Future<AuthProfileUpdateResult> _syncUpdatedProfile(
    int generation,
    AuthRepository repository,
  ) async {
    try {
      final refreshed = await repository.getCurrentUser();
      if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
        return const AuthProfileUpdateResult.savedPendingSync();
      }
      if (!refreshed.isStudent) {
        return const AuthProfileUpdateResult.savedPendingSync();
      }
      state = AuthState.authenticated(_preservePermissions(refreshed));
      return const AuthProfileUpdateResult.success();
    } on AuthFailure catch (failure) {
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false);
        return const AuthProfileUpdateResult.failure(
          AuthProfileUpdateIssue.sessionEnded,
        );
      }
      return const AuthProfileUpdateResult.savedPendingSync();
    } catch (_) {
      return const AuthProfileUpdateResult.savedPendingSync();
    }
  }

  AuthUser _preservePermissions(AuthUser refreshed) {
    final existing = state.user?.permissions ?? const <String>[];
    return refreshed.permissions.isEmpty && existing.isNotEmpty
        ? refreshed.copyWith(permissions: existing)
        : refreshed;
  }

  AuthProfileUpdateIssue _profileIssueFor(AuthFailure failure) {
    final message = failure.message?.toLowerCase() ?? '';
    if (message.contains('old password is incorrect') ||
        message.contains('current password is required')) {
      return AuthProfileUpdateIssue.invalidCurrentPassword;
    }
    if (message.contains('already taken')) {
      return AuthProfileUpdateIssue.usernameTaken;
    }
    if (message.contains('phone') || message.contains('номер')) {
      return AuthProfileUpdateIssue.invalidPhone;
    }
    if (message.contains('at least') || message.contains('password')) {
      return AuthProfileUpdateIssue.passwordTooShort;
    }
    return switch (failure.type) {
      AuthFailureType.forbidden => AuthProfileUpdateIssue.forbidden,
      AuthFailureType.rateLimited => AuthProfileUpdateIssue.rateLimited,
      AuthFailureType.timeout => AuthProfileUpdateIssue.timeout,
      AuthFailureType.connection ||
      AuthFailureType.tls => AuthProfileUpdateIssue.connection,
      AuthFailureType.server => AuthProfileUpdateIssue.server,
      _ => AuthProfileUpdateIssue.unknown,
    };
  }

  Future<void> _discardNonStudentSession(AuthRepository repository) async {
    try {
      await repository.logout();
    } catch (_) {
      await repository.clearLocalSession();
    }
    invalidateUserSessionCache(ref);
    state = const AuthState.error(AuthMessage.notStudent);
  }

  Future<void> _endSession(int generation, {required bool notifyServer}) {
    final active = _endingSession;
    if (active != null) return active;
    if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
      return Future<void>.value();
    }

    late final Future<void> operation;
    operation = _performSessionEnd(notifyServer).whenComplete(() {
      if (identical(_endingSession, operation)) _endingSession = null;
    });
    _endingSession = operation;
    return operation;
  }

  Future<void> _performSessionEnd(bool notifyServer) async {
    final repository = ref.read(authRepositoryProvider);
    try {
      if (notifyServer) {
        await repository.logout();
      } else {
        await repository.clearLocalSession();
      }
    } catch (_) {
      await repository.clearLocalSession();
    }
    state = const AuthState.unauthenticated();
    invalidateUserSessionCache(ref);
  }

  AuthMessage _messageFor(AuthFailureType type) => switch (type) {
    AuthFailureType.invalidRequest => AuthMessage.invalidRequest,
    AuthFailureType.invalidCredentials => AuthMessage.invalidCredentials,
    AuthFailureType.sessionExpired => AuthMessage.unknown,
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
