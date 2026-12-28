import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_lock_settings.dart';
import 'app_lock_providers.dart';

enum AppLockStage { loading, setup, locked, unlocked, failure }

enum AppLockIssue {
  wrongPin,
  storage,
  biometricCanceled,
  biometricUnavailable,
  biometricLocked,
  biometricError,
}

class AppLockState {
  const AppLockState({
    this.stage = AppLockStage.loading,
    this.settings = const AppLockSettings(),
    this.busy = false,
    this.biometricAvailable = false,
    this.issue,
  });
  final AppLockStage stage;
  final AppLockSettings settings;
  final bool busy;
  final bool biometricAvailable;
  final AppLockIssue? issue;
}

final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

/// Process/container-scoped unlock. There is deliberately no lifecycle resume
/// listener. An operation epoch prevents late PIN/biometric results after logout.
class AppLockController extends Notifier<AppLockState> {
  String? _account;
  String? _pendingClearAccount;
  bool _cleanupPending = false;
  int? _session;
  int _epoch = 0;
  bool _autoBiometricStarted = false;
  bool _changeAuthorized = false;
  bool _passwordLogin = false;
  bool _protectionExpected = false;

  @override
  AppLockState build() {
    final biometrics = ref.read(biometricServiceProvider);
    ref.onDispose(() {
      _epoch++;
      unawaited(biometrics.cancel());
    });
    return const AppLockState();
  }

  bool _current(int epoch) => ref.mounted && _epoch == epoch;

  void _diagnose(String phase, Object error) {
    if (kDebugMode) {
      // Deliberately omit messages, details, stack arguments and record contents.
      debugPrint('[app_lock] phase=$phase error=${error.runtimeType}');
    }
  }

  Future<T> _diagnosed<T>(String phase, Future<T> Function() operation) async {
    try {
      return await operation();
    } catch (error) {
      _diagnose(phase, error);
      rethrow;
    }
  }

  Future<bool> inspectStartup() async {
    // A read failure must still allow secure cleanup through server logout.
    _pendingClearAccount = '*';
    final protected = await _diagnosed(
      'startup-read',
      () => ref.read(appLockRepositoryProvider).hasProtection(),
    );
    if (protected) _protectionExpected = true;
    if (!protected) _pendingClearAccount = null;
    return protected;
  }

  Future<String?> bindSession({required bool passwordLogin}) async {
    final epoch = _epoch;
    // Logout must also clear a binding whose storage operation is in flight,
    // before attach() has learned the owner. Repository serialization orders it.
    _pendingClearAccount ??= '*';
    final account = await _diagnosed(
      'session-binding',
      () => ref
          .read(appLockRepositoryProvider)
          .bindSession(
            passwordLogin: passwordLogin,
            protectionExpected: _protectionExpected,
          ),
    );
    if (!_current(epoch)) return null;
    if (passwordLogin) _protectionExpected = false;
    return account;
  }

  void _publish({
    AppLockStage? stage,
    AppLockSettings? settings,
    bool busy = false,
    bool? biometricAvailable,
    AppLockIssue? issue,
  }) {
    state = AppLockState(
      stage: stage ?? state.stage,
      settings: settings ?? state.settings,
      busy: busy,
      biometricAvailable: biometricAvailable ?? state.biometricAvailable,
      issue: issue,
    );
  }

  Future<void> attach(
    String account,
    int session, {
    required bool passwordLogin,
  }) async {
    if (_account == account && _session == session) return;
    final epoch = ++_epoch;
    _account = account;
    _session = session;
    _passwordLogin = passwordLogin;
    _autoBiometricStarted = false;
    _changeAuthorized = false;
    state = const AppLockState();
    await _load(epoch);
  }

  Future<void> retry() async {
    if (state.busy || _account == null) return;
    final epoch = ++_epoch;
    _publish(stage: AppLockStage.loading, busy: true);
    await _load(epoch);
  }

  Future<void> _load(int epoch) async {
    try {
      if (_cleanupPending && _pendingClearAccount != null) {
        await ref.read(appLockRepositoryProvider).clear(_pendingClearAccount!);
        if (!_current(epoch)) return;
        _pendingClearAccount = null;
        _cleanupPending = false;
      }
      final settings = await ref
          .read(appLockRepositoryProvider)
          .load(_account!);
      if (!_current(epoch)) return;
      if (_protectionExpected && !settings.pinEnabled) {
        throw StateError('Previously enabled protection is unavailable');
      }
      _protectionExpected = settings.pinEnabled;
      final available = await ref.read(biometricServiceProvider).isAvailable();
      if (!_current(epoch)) return;
      _publish(
        settings: settings,
        biometricAvailable: available,
        stage: settings.pinEnabled
            ? AppLockStage.locked
            : _passwordLogin && !settings.setupHandled
            ? AppLockStage.setup
            : AppLockStage.unlocked,
      );
    } catch (error) {
      _diagnose('load', error);
      if (_current(epoch)) {
        _publish(stage: AppLockStage.failure, issue: AppLockIssue.storage);
      }
    }
  }

  Future<bool> _mutate(
    Future<AppLockSettings> Function(String) action, {
    AppLockStage? stage,
  }) async {
    if (state.busy || _account == null) return false;
    final epoch = _epoch;
    final account = _account!;
    _publish(busy: true);
    try {
      final settings = await action(account);
      if (!_current(epoch)) return false;
      _protectionExpected = settings.pinEnabled;
      _publish(settings: settings, stage: stage);
      return true;
    } catch (error) {
      _diagnose('write', error);
      if (_current(epoch)) {
        _publish(stage: AppLockStage.failure, issue: AppLockIssue.storage);
      }
      return false;
    }
  }

  Future<bool> skipSetup() {
    if (state.stage != AppLockStage.setup) return Future.value(false);
    return _mutate(
      ref.read(appLockRepositoryProvider).skipSetup,
      stage: AppLockStage.unlocked,
    );
  }

  Future<bool> savePin(String pin) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin) ||
        state.settings.pinEnabled && !_changeAuthorized ||
        !{AppLockStage.setup, AppLockStage.unlocked}.contains(state.stage)) {
      return Future.value(false);
    }
    _changeAuthorized = false;
    // During first setup keep the gate closed until the optional biometric step.
    return _mutate(
      (account) => ref.read(appLockRepositoryProvider).savePin(account, pin),
    );
  }

  void finishSetup() {
    if (state.stage == AppLockStage.setup &&
        state.settings.pinEnabled &&
        !state.busy) {
      _publish(stage: AppLockStage.unlocked);
    }
  }

  void revokeChangeAuthorization() {
    _changeAuthorized = false;
  }

  Future<bool> checkPin(
    String pin, {
    bool authorizeChange = false,
    bool disable = false,
  }) async {
    if (state.busy ||
        _account == null ||
        !state.settings.pinEnabled ||
        !{AppLockStage.locked, AppLockStage.unlocked}.contains(state.stage)) {
      return false;
    }
    final epoch = _epoch;
    final account = _account!;
    final repository = ref.read(appLockRepositoryProvider);
    _publish(busy: true);
    try {
      final result = await repository.verify(account, pin);
      if (!_current(epoch)) return false;
      if (result.result != PinCheck.accepted) {
        _publish(settings: result.settings, issue: AppLockIssue.wrongPin);
        return false;
      }
      var settings = result.settings;
      if (disable) {
        // Remain busy throughout both writes; no second command can interleave.
        settings = await repository.disable(account);
        if (!_current(epoch)) return false;
      }
      _changeAuthorized = authorizeChange;
      _protectionExpected = settings.pinEnabled;
      _publish(settings: settings, stage: AppLockStage.unlocked);
      return true;
    } catch (error) {
      _diagnose('verify', error);
      if (_current(epoch)) {
        _publish(stage: AppLockStage.failure, issue: AppLockIssue.storage);
      }
      return false;
    }
  }

  Future<bool> biometric(
    String reason, {
    bool automatic = false,
    bool enable = false,
  }) async {
    if (state.busy ||
        _account == null ||
        !state.settings.pinEnabled ||
        !enable && !state.settings.biometricEnabled ||
        enable && state.stage == AppLockStage.locked) {
      return false;
    }
    if (automatic) {
      if (_autoBiometricStarted) return false;
      _autoBiometricStarted = true;
    }
    final epoch = _epoch;
    final account = _account!;
    final service = ref.read(biometricServiceProvider);
    final repository = ref.read(appLockRepositoryProvider);
    _publish(busy: true);
    try {
      final result = await service.authenticate(reason);
      if (!_current(epoch)) return false;
      if (result != BiometricResult.success) {
        _publish(
          issue: switch (result) {
            BiometricResult.canceled => AppLockIssue.biometricCanceled,
            BiometricResult.unavailable => AppLockIssue.biometricUnavailable,
            BiometricResult.lockedOut => AppLockIssue.biometricLocked,
            _ => AppLockIssue.biometricError,
          },
        );
        return false;
      }
      final settings = await repository.setBiometric(account, true);
      if (!_current(epoch)) return false;
      _publish(
        settings: settings,
        stage: enable ? state.stage : AppLockStage.unlocked,
      );
      return true;
    } catch (error) {
      _diagnose('biometric-write', error);
      if (_current(epoch)) {
        _publish(stage: AppLockStage.failure, issue: AppLockIssue.storage);
      }
      return false;
    }
  }

  /// The user can add or remove a fingerprint in the system settings while the
  /// app is open. This only updates what is offered; it never locks or unlocks.
  Future<void> refreshBiometricAvailability() async {
    if (state.stage == AppLockStage.loading) return;
    final epoch = _epoch;
    final available = await ref.read(biometricServiceProvider).isAvailable();
    if (!_current(epoch) || available == state.biometricAvailable) return;
    _publish(
      busy: state.busy,
      biometricAvailable: available,
      issue: state.issue,
    );
  }

  Future<bool> disableBiometric() {
    if (state.stage != AppLockStage.unlocked) return Future.value(false);
    return _mutate(
      (account) =>
          ref.read(appLockRepositoryProvider).setBiometric(account, false),
    );
  }

  /// Called before awaiting server logout, revocation or password-change cleanup.
  /// The repository itself serializes deletion after any pending secure write.
  Future<void> endSession() {
    final account = _account ?? _pendingClearAccount;
    ++_epoch;
    _account = null;
    _protectionExpected = false;
    _session = null;
    _changeAuthorized = false;
    _autoBiometricStarted = false;
    state = const AppLockState();
    if (account == null) return Future.value();
    final service = ref.read(biometricServiceProvider);
    unawaited(service.cancel());
    _pendingClearAccount = account;
    _cleanupPending = true;
    return ref.read(appLockRepositoryProvider).clear(account).then((_) {
      if (_pendingClearAccount == account) {
        _pendingClearAccount = null;
        _cleanupPending = false;
      }
    });
  }
}
