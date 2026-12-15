import 'dart:async';

import 'package:flutter_application_1/features/app_lock/domain/app_lock_repository.dart';
import 'package:flutter_application_1/features/app_lock/domain/app_lock_settings.dart';
import 'package:flutter_application_1/features/app_lock/data/secure_app_lock_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';

class MemoryLockStorage implements AppLockStorage {
  MemoryLockStorage([this.value]);
  String? value;
  bool failRead = false;
  bool nullRead = false;
  bool failWrite = false;
  bool failDelete = false;
  int writes = 0;
  int? failAtWrite;
  @override
  Future<String?> read() async {
    if (failRead) throw StateError('read');
    if (nullRead) return null;
    return value;
  }

  @override
  Future<void> write(String value) async {
    writes++;
    if (failWrite || failAtWrite == writes) throw StateError('write');
    this.value = value;
  }

  @override
  Future<void> delete() async {
    if (failDelete) throw StateError('delete');
    value = null;
  }
}

class FakeLockRepository implements AppLockRepository {
  FakeLockRepository({
    this.settings = const AppLockSettings(),
    this.owner = 'A',
  });
  AppLockSettings settings;
  String owner;
  String pin = '1234';
  bool fail = false;
  int checks = 0;
  int clears = 0;
  Completer<PinCheckResult>? pendingCheck;
  Completer<AppLockSettings>? pendingLoad;
  Completer<String>? pendingBinding;
  int bindings = 0;
  @override
  Future<String> bindSession({
    required bool passwordLogin,
    bool protectionExpected = false,
  }) async {
    bindings++;
    if (fail) throw StateError('storage');
    if (pendingBinding != null) return pendingBinding!.future;
    if (passwordLogin) {
      owner = 'local-session-$bindings';
      settings = const AppLockSettings();
    }
    return owner;
  }

  @override
  Future<bool> hasProtection() async {
    if (fail) throw StateError('storage');
    return settings.pinEnabled;
  }

  @override
  Future<AppLockSettings> load(String account) async {
    if (fail) throw StateError('storage');
    if (pendingLoad != null) return pendingLoad!.future;
    return account == owner ? settings : const AppLockSettings();
  }

  @override
  Future<AppLockSettings> skipSetup(String account) async {
    if (fail) throw StateError('storage');
    owner = account;
    return settings = const AppLockSettings(setupHandled: true);
  }

  @override
  Future<AppLockSettings> savePin(String account, String pin) async {
    if (fail) throw StateError('storage');
    owner = account;
    this.pin = pin;
    return settings = const AppLockSettings(
      setupHandled: true,
      pinEnabled: true,
    );
  }

  @override
  Future<PinCheckResult> verify(String account, String pin) async {
    checks++;
    if (fail) throw StateError('storage');
    if (pendingCheck != null) return pendingCheck!.future;
    return PinCheckResult(
      account == owner && pin == this.pin
          ? PinCheck.accepted
          : PinCheck.rejected,
      settings,
    );
  }

  @override
  Future<AppLockSettings> setBiometric(String account, bool enabled) async {
    if (fail) throw StateError('storage');
    if (!settings.pinEnabled) throw StateError('missing PIN');
    return settings = AppLockSettings(
      setupHandled: true,
      pinEnabled: true,
      biometricEnabled: enabled,
    );
  }

  @override
  Future<AppLockSettings> disable(String account) => skipSetup(account);
  @override
  Future<void> clear(String account) async {
    clears++;
    if (fail) throw StateError('storage');
    settings = const AppLockSettings();
  }
}

class FakeBiometrics implements BiometricService {
  bool available = true;
  BiometricResult result = BiometricResult.success;
  Completer<BiometricResult>? pending;
  int calls = 0;
  int cancellations = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<BiometricResult> authenticate(String localizedReason) async {
    calls++;
    return pending?.future ?? result;
  }

  @override
  Future<void> cancel() async {
    cancellations++;
  }
}

class LockAuthRepository implements AuthRepository {
  bool session = true;
  int restores = 0;
  int logouts = 0;
  int clears = 0;
  bool failClear = false;
  AuthUser user = const AuthUser(
    userType: 'STUDENT',
    username: 'editable-login',
  );
  @override
  Future<AuthUser?> restoreSession() async {
    restores++;
    return session ? user : null;
  }

  @override
  Future<AuthUser> getCurrentUser() async => user;
  @override
  Future<AuthUser> login(String username, String password) async {
    session = true;
    return user;
  }

  @override
  Future<void> logout() async {
    logouts++;
    await clearLocalSession();
  }

  @override
  Future<void> clearLocalSession() async {
    clears++;
    if (failClear) throw StateError('token cleanup');
    session = false;
  }

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class LockScheduleRepository implements ScheduleRepository {
  String id = 'A';
  Completer<StudentProfile>? pending;
  @override
  Future<StudentProfile> getStudent() async =>
      pending?.future ??
      StudentProfile(
        idEnc: id,
        fullName: 'Student',
        groupIdEnc: 'group',
        groupName: 'Group',
        subgroupIdsEnc: {},
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
