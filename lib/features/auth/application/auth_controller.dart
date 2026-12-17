import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/auth/domain/auth_failure.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';

import 'user_session_cache.dart';
import '../../app_lock/application/app_lock_controller.dart';
export '../../../../core/providers/api_providers.dart'
    show authRepositoryProvider;

enum AuthStatus {
  checkingSession,
  sessionUnavailable,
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
  storageFailure,
  unconfirmedSession,
  loginUncertain,
  sessionExpired,
  notStudent,
  clientInvalid,
  passwordChangeRequired,
  activationRequired,
  mobileSignInUnavailable,
  recoveryRequired,
  accountNotFound,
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
  const AuthProfileUpdateResult.success()
    : issue = null,
      syncPending = false,
      retryAt = null;
  const AuthProfileUpdateResult.savedPendingSync()
    : issue = null,
      syncPending = true,
      retryAt = null;
  const AuthProfileUpdateResult.failure(this.issue, {this.retryAt})
    : syncPending = false;

  final AuthProfileUpdateIssue? issue;
  final bool syncPending;
  final DateTime? retryAt;
  bool get isSuccess => issue == null && !syncPending;
  bool get isSaved => issue == null;
}

/// Состояние проверки, входа, синхронизации профиля или активной сессии.
///
/// [authenticated] публикуется только после подтверждения полного mobile
/// profile через `/api/auth/me`.
class AuthState {
  const AuthState(
    this.status, {
    this.user,
    this.message,
    this.retryAt,
    this.fromPasswordLogin = false,
  });

  const AuthState.checking() : this(AuthStatus.checkingSession);
  const AuthState.sessionUnavailable(AuthMessage message, {DateTime? retryAt})
    : this(AuthStatus.sessionUnavailable, message: message, retryAt: retryAt);
  const AuthState.unauthenticated({AuthMessage? message})
    : this(AuthStatus.unauthenticated, message: message);
  const AuthState.loggingIn() : this(AuthStatus.loggingIn);
  const AuthState.syncingProfile() : this(AuthStatus.syncingProfile);
  const AuthState.profileSyncFailed(AuthMessage message, {DateTime? retryAt})
    : this(AuthStatus.profileSyncFailed, message: message, retryAt: retryAt);
  const AuthState.authenticated(AuthUser user, {bool fromPasswordLogin = false})
    : this(
        AuthStatus.authenticated,
        user: user,
        fromPasswordLogin: fromPasswordLogin,
      );
  const AuthState.error(AuthMessage message, {DateTime? retryAt})
    : this(AuthStatus.error, message: message, retryAt: retryAt);

  final AuthStatus status;
  final AuthUser? user;
  final AuthMessage? message;
  final DateTime? retryAt;
  final bool fromPasswordLogin;
}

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
  int? _endingGeneration;
  int _operation = 0;
  int _profileOperation = 0;
  int _profileReadRevision = 0;
  AuthRepository? _pendingLocalCleanup;
  DateTime? _profileRetryAt;
  Future<void>? _sessionCheck;
  int? _checkingGeneration;

  DateTime? _retryAtFor(AuthFailure failure) => failure.retryAfter == null
      ? null
      : DateTime.now().toUtc().add(Duration(seconds: failure.retryAfter!));

  bool _isCurrent(int generation, int operation) =>
      ref.mounted &&
      operation == _operation &&
      ref.read(sessionCoordinatorProvider).isCurrent(generation);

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
              expired: true,
            ).catchError((_) {}),
          );
        });
    ref.onDispose(subscription.cancel);
    return const AuthState.checking();
  }

  Future<void> checkSession() => _startSessionCheck();

  Future<void> _startSessionCheck({bool preserveAuthenticated = false}) {
    final generation = ref.read(sessionCoordinatorProvider).generation;
    final current = _sessionCheck;
    if (current != null && _checkingGeneration == generation) return current;
    if (state.status == AuthStatus.sessionUnavailable &&
        state.retryAt?.isAfter(DateTime.now().toUtc()) == true) {
      return Future<void>.value();
    }
    _checkingGeneration = generation;
    late final Future<void> check;
    check =
        _checkSession(
          generation,
          preserveAuthenticated: preserveAuthenticated,
        ).whenComplete(() {
          if (identical(_sessionCheck, check)) _sessionCheck = null;
        });
    return _sessionCheck = check;
  }

  Future<void> recoverAfterMaintenance() async {
    if (state.status == AuthStatus.sessionUnavailable) {
      await checkSession();
    } else if (state.status == AuthStatus.authenticated) {
      // The root gate covers the existing routes while the normal restore
      // flow confirms the session. Keeping the status avoids remounting them.
      await _startSessionCheck(preserveAuthenticated: true);
    }
  }

  Future<void> _checkSession(
    int generation, {
    required bool preserveAuthenticated,
  }) async {
    final operation = ++_operation;
    if (!preserveAuthenticated || state.status != AuthStatus.authenticated) {
      state = const AuthState.checking();
    }
    final repository = ref.read(authRepositoryProvider);
    try {
      final cleanup = _pendingLocalCleanup;
      if (cleanup != null) {
        await ref.read(appLockControllerProvider.notifier).endSession();
        await cleanup.clearLocalSession();
        if (!_isCurrent(generation, operation)) return;
        _pendingLocalCleanup = null;
        state = const AuthState.unauthenticated();
        return;
      }
      final user = await repository.restoreSession();
      if (!_isCurrent(generation, operation)) return;
      if (user == null) {
        state = const AuthState.unauthenticated();
        return;
      }
      if (state.user?.isApplicant == true && user.isStudent) {
        await _endSession(generation, notifyServer: false, expired: true);
        return;
      }
      if (!user.hasMobileAccess) {
        await _discardNonStudentSession(generation);
        return;
      }
      state = AuthState.authenticated(
        user,
        fromPasswordLogin: state.fromPasswordLogin,
      );
    } on AuthFailure catch (failure) {
      if (!_isCurrent(generation, operation)) return;
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false, expired: true);
      } else {
        state = AuthState.sessionUnavailable(
          _messageFor(failure.type),
          retryAt: _retryAtFor(failure),
        );
      }
    } catch (_) {
      if (!_isCurrent(generation, operation)) return;
      state = _pendingLocalCleanup == null
          ? const AuthState.sessionUnavailable(AuthMessage.unknown)
          : const AuthState.error(AuthMessage.storageFailure);
    }
  }

  Future<AuthUser?> login(String username, String password) async {
    if (state.retryAt?.isAfter(DateTime.now().toUtc()) == true) return null;
    final currentGeneration = ref.read(sessionCoordinatorProvider).generation;
    if (state.status == AuthStatus.loggingIn ||
        _syncingLoginProfileGeneration == currentGeneration) {
      return null;
    }
    state = const AuthState.loggingIn();
    final operation = ++_operation;
    _profileRetryAt = null;
    _profileOperation++;
    _updatingProfile = false;
    ref.read(sessionCoordinatorProvider).advance(currentGeneration);
    ref.invalidate(apiClientProvider);
    final repository = ref.read(authRepositoryProvider);
    final generation = ref.read(sessionCoordinatorProvider).generation;
    try {
      final loginUser = await repository.login(username, password);
      if (!_isCurrent(generation, operation)) return null;
      if (!loginUser.hasMobileAccess) {
        await _discardNonStudentSession(generation);
        return null;
      }
      if (!_isCurrent(generation, operation)) {
        return null;
      }
      _pendingLocalCleanup = null;
      invalidateUserSessionCache(ref);
      state = AuthState.authenticated(loginUser, fromPasswordLogin: true);
      return loginUser;
    } on AuthLoginProfileSyncFailure catch (error) {
      if (!_isCurrent(generation, operation)) {
        return null;
      }

      final failure = error.failure;

      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false, expired: true);
      } else {
        state = AuthState.profileSyncFailed(
          _messageFor(failure.type),
          retryAt: _retryAtFor(failure),
        );
      }

      return null;
    } on AuthFailure catch (failure) {
      if (!_isCurrent(generation, operation)) {
        return null;
      }
      state = AuthState.error(
        _messageFor(failure.type),
        retryAt: _retryAtFor(failure),
      );
      return null;
    } catch (_) {
      if (!_isCurrent(generation, operation)) return null;
      state = const AuthState.error(AuthMessage.unknown);
      return null;
    }
  }

  Future<AuthUser?> retryLoginProfileSync() async {
    if (state.retryAt?.isAfter(DateTime.now().toUtc()) == true) return null;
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
    final operation = _operation;
    _syncingLoginProfileGeneration = generation;
    try {
      final user = await repository.getCurrentUser();
      if (!_isCurrent(generation, operation)) {
        return null;
      }
      if (!user.hasMobileAccess) {
        await _discardNonStudentSession(generation);
        return null;
      }
      invalidateUserSessionCache(ref);
      state = AuthState.authenticated(user, fromPasswordLogin: true);
      return user;
    } on AuthFailure catch (failure) {
      if (!_isCurrent(generation, operation)) {
        return null;
      }
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false, expired: true);
      } else {
        state = AuthState.profileSyncFailed(
          _messageFor(failure.type),
          retryAt: _retryAtFor(failure),
        );
      }
      return null;
    } catch (_) {
      if (_isCurrent(generation, operation)) {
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

  Future<void> endLocalSession(int generation) =>
      _endSession(generation, notifyServer: false);

  Future<AuthUser?> refreshCurrentUser() async {
    if (state.status != AuthStatus.authenticated) return null;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    final operation = _operation;
    final revision = ++_profileReadRevision;
    try {
      final user = await ref.read(authRepositoryProvider).getCurrentUser();
      if (!_isCurrent(generation, operation) ||
          revision != _profileReadRevision) {
        return null;
      }
      if (!user.hasMobileAccess) return null;
      if (state.user?.isApplicant == true && user.isStudent) {
        await _endSession(generation, notifyServer: false, expired: true);
        return null;
      }
      state = AuthState.authenticated(user);
      return user;
    } on AuthFailure catch (failure) {
      if (!_isCurrent(generation, operation) ||
          revision != _profileReadRevision) {
        return null;
      }
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false, expired: true);
      }
      return null;
    }
  }

  Future<AuthProfileUpdateResult> updateProfile(
    AuthProfileUpdate update,
  ) async {
    if (_profileRetryAt?.isAfter(DateTime.now().toUtc()) == true) {
      return AuthProfileUpdateResult.failure(
        AuthProfileUpdateIssue.rateLimited,
        retryAt: _profileRetryAt,
      );
    }
    if (_updatingProfile || update.isEmpty) {
      return const AuthProfileUpdateResult.failure(
        AuthProfileUpdateIssue.unknown,
      );
    }
    _updatingProfile = true;
    _profileReadRevision++;
    final profileOperation = ++_profileOperation;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    final operation = _operation;
    final repository = ref.read(authRepositoryProvider);
    try {
      await repository.updateProfile(update);
      if (!_isCurrent(generation, operation)) {
        if (profileOperation == _profileOperation) _updatingProfile = false;
        return const AuthProfileUpdateResult.failure(
          AuthProfileUpdateIssue.unknown,
        );
      }
    } on AuthFailure catch (failure) {
      if (profileOperation == _profileOperation) _updatingProfile = false;
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false, expired: true);
        return const AuthProfileUpdateResult.failure(
          AuthProfileUpdateIssue.sessionEnded,
        );
      }
      if (!_isCurrent(generation, operation)) {
        return const AuthProfileUpdateResult.failure(
          AuthProfileUpdateIssue.unknown,
        );
      }
      _profileRetryAt = _retryAtFor(failure);
      return AuthProfileUpdateResult.failure(
        _profileIssueFor(failure),
        retryAt: _profileRetryAt,
      );
    } catch (_) {
      if (profileOperation == _profileOperation) _updatingProfile = false;
      return const AuthProfileUpdateResult.failure(
        AuthProfileUpdateIssue.unknown,
      );
    }

    try {
      if (update.newPassword?.isNotEmpty == true) {
        await _endSession(generation, notifyServer: false);
        return const AuthProfileUpdateResult.success();
      }
      return await _syncUpdatedProfile(generation, repository);
    } finally {
      if (profileOperation == _profileOperation) _updatingProfile = false;
    }
  }

  Future<AuthProfileUpdateResult> retryProfileSync() async {
    if (_updatingProfile || state.status != AuthStatus.authenticated) {
      return const AuthProfileUpdateResult.failure(
        AuthProfileUpdateIssue.unknown,
      );
    }
    _updatingProfile = true;
    final profileOperation = ++_profileOperation;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    try {
      return await _syncUpdatedProfile(
        generation,
        ref.read(authRepositoryProvider),
      );
    } finally {
      if (profileOperation == _profileOperation) _updatingProfile = false;
    }
  }

  Future<AuthProfileUpdateResult> _syncUpdatedProfile(
    int generation,
    AuthRepository repository,
  ) async {
    final operation = _operation;
    final revision = ++_profileReadRevision;
    try {
      final refreshed = await repository.getCurrentUser();
      if ((!_isCurrent(generation, operation) ||
          revision != _profileReadRevision)) {
        return const AuthProfileUpdateResult.savedPendingSync();
      }
      if (!refreshed.hasMobileAccess) {
        return const AuthProfileUpdateResult.savedPendingSync();
      }
      state = AuthState.authenticated(refreshed);
      return const AuthProfileUpdateResult.success();
    } on AuthFailure catch (failure) {
      if (!_isCurrent(generation, operation) ||
          revision != _profileReadRevision) {
        return const AuthProfileUpdateResult.savedPendingSync();
      }
      if (failure.type == AuthFailureType.sessionExpired) {
        await _endSession(generation, notifyServer: false, expired: true);
        return const AuthProfileUpdateResult.failure(
          AuthProfileUpdateIssue.sessionEnded,
        );
      }
      return const AuthProfileUpdateResult.savedPendingSync();
    } catch (_) {
      return const AuthProfileUpdateResult.savedPendingSync();
    }
  }

  AuthProfileUpdateIssue _profileIssueFor(AuthFailure failure) {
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

  Future<void> _discardNonStudentSession(int generation) async {
    final operation = _operation;
    if (!_isCurrent(generation, operation)) return;
    try {
      await _endSession(generation, notifyServer: true);
    } catch (_) {
      // The session end already published the cleanup error and retained retry.
      return;
    }
    if (!ref.mounted || operation + 1 != _operation) return;
    state = const AuthState.error(AuthMessage.notStudent);
  }

  Future<void> _endSession(
    int generation, {
    required bool notifyServer,
    bool expired = false,
  }) {
    final active = _endingSession;
    if (active != null && _endingGeneration == generation) return active;
    if (!ref.read(sessionCoordinatorProvider).isCurrent(generation)) {
      return Future<void>.value();
    }

    late final Future<void> operation;
    _endingGeneration = generation;
    final requestOperation = ++_operation;
    final repository = ref.read(authRepositoryProvider);
    operation =
        _performSessionEnd(
          notifyServer,
          repository,
          requestOperation,
          expired,
        ).whenComplete(() {
          if (identical(_endingSession, operation)) _endingSession = null;
        });
    _endingSession = operation;
    return operation;
  }

  Future<void> _performSessionEnd(
    bool notifyServer,
    AuthRepository repository,
    int operation,
    bool expired,
  ) async {
    Object? cleanupError;
    StackTrace? cleanupStack;
    // Fence local checks synchronously, then clear separately from TokenStore.
    // Failure cannot keep the server session alive or expose protected routes.
    final lockCleanup = ref
        .read(appLockControllerProvider.notifier)
        .endSession()
        .then<void>(
          (_) {},
          onError: (Object error, StackTrace stack) {
            cleanupError = error;
            cleanupStack = stack;
          },
        );
    try {
      if (notifyServer) {
        // Stop pushes to this phone while the session is still valid (best effort, never blocks logout).
        await ref.read(pushControllerProvider.notifier).prepareForLogout();
        await repository.logout();
      } else {
        // Session revocation is separate from admissions consent. Preserve FCM
        // delivery of enrollment updates while the user signs in again.
        unawaited(
          ref
              .read(pushControllerProvider.notifier)
              .suspendForSessionEnd()
              .catchError((_) {}),
        );
        await repository.clearLocalSession();
      }
    } catch (_) {
      try {
        await repository.clearLocalSession();
      } catch (error, stack) {
        cleanupError = error;
        cleanupStack = stack;
      }
    }
    await lockCleanup;
    if (!ref.mounted || operation != _operation) return;
    // Local cleanup advances the generation. The login screen needs a new
    // client when it checks whether a session exists.
    ref.invalidate(apiClientProvider);
    invalidateUserSessionCache(ref);
    if (cleanupError != null) {
      _pendingLocalCleanup = repository;
      state = const AuthState.error(AuthMessage.storageFailure);
      if (!expired) Error.throwWithStackTrace(cleanupError!, cleanupStack!);
      return;
    }
    _pendingLocalCleanup = null;
    state = AuthState.unauthenticated(
      message: expired ? AuthMessage.sessionExpired : null,
    );
  }

  AuthMessage _messageFor(AuthFailureType type) => switch (type) {
    AuthFailureType.invalidRequest => AuthMessage.invalidRequest,
    AuthFailureType.invalidCredentials => AuthMessage.invalidCredentials,
    AuthFailureType.sessionExpired => AuthMessage.sessionExpired,
    AuthFailureType.forbidden => AuthMessage.forbidden,
    AuthFailureType.routeUnavailable => AuthMessage.routeUnavailable,
    AuthFailureType.rateLimited => AuthMessage.rateLimited,
    AuthFailureType.server => AuthMessage.server,
    AuthFailureType.timeout => AuthMessage.timeout,
    AuthFailureType.connection => AuthMessage.connection,
    AuthFailureType.tls => AuthMessage.tls,
    AuthFailureType.invalidResponse => AuthMessage.invalidResponse,
    AuthFailureType.storageFailure => AuthMessage.storageFailure,
    AuthFailureType.unconfirmedSession => AuthMessage.unconfirmedSession,
    AuthFailureType.loginUncertain => AuthMessage.loginUncertain,
    AuthFailureType.clientInvalid => AuthMessage.clientInvalid,
    AuthFailureType.passwordChangeRequired =>
      AuthMessage.passwordChangeRequired,
    AuthFailureType.activationRequired => AuthMessage.activationRequired,
    AuthFailureType.mobileSignInUnavailable =>
      AuthMessage.mobileSignInUnavailable,
    AuthFailureType.refreshSuperseded => AuthMessage.recoveryRequired,
    AuthFailureType.passwordWrong => AuthMessage.invalidCredentials,
    AuthFailureType.recoveryRequired => AuthMessage.recoveryRequired,
    AuthFailureType.accountNotFound => AuthMessage.accountNotFound,
    AuthFailureType.badSessionId => AuthMessage.invalidRequest,
    AuthFailureType.sessionNotFound => AuthMessage.routeUnavailable,
    AuthFailureType.unknown => AuthMessage.unknown,
  };
}
