import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/constants/app_storage_keys.dart';
import '../core/network/token_store.dart';
import '../features/admissions/account/data/api_applicant_account_repository.dart';
import '../features/admissions/application/data/secure_admissions_draft_repository.dart';
import '../features/admissions/documents/data/document_template_store.dart';
import '../features/app_lock/data/secure_app_lock_repository.dart';
import '../features/app_update/application/app_update_controller.dart';
import '../features/student/documents/data/document_file_store.dart';
import '../features/student/remote_courses/data/remote_course_file_store.dart';

/// Runs before any feature can inspect a session or subscribe to push events.
class EnvironmentGuard {
  EnvironmentGuard({
    String? apiUrl,
    String? qrUrl,
    required this._resetPush,
    SecureTokenStore? tokens,
    SecureAppLockRepository? appLock,
    Future<SharedPreferences> Function()? preferences,
    Future<Directory> Function()? temporaryDirectory,
  }) : _environment = AppConfig.resolveEndpoints(
         apiUrl: apiUrl ?? AppConfig.apiBaseUrl,
         qrUrl: qrUrl ?? apiUrl ?? AppConfig.qrOrigin,
       )?.api.origin,
       _preferences = preferences ?? SharedPreferences.getInstance,
       _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _tokens = tokens ?? SecureTokenStore(preferences: preferences),
       _appLock = appLock ?? SecureAppLockRepository(),
       _admissionsDraft = SecureAdmissionsDraftRepository(
         baseUrl: apiUrl ?? AppConfig.apiBaseUrl,
       );

  final String? _environment;
  final Future<void> Function() _resetPush;
  final Future<SharedPreferences> Function() _preferences;
  final Future<Directory> Function() _temporaryDirectory;
  final SecureTokenStore _tokens;
  final SecureAppLockRepository _appLock;
  final SecureAdmissionsDraftRepository _admissionsDraft;
  Future<void>? _inFlight;

  Future<void> prepare() =>
      _inFlight ??= _prepare().whenComplete(() => _inFlight = null);

  Future<void> _prepare() async {
    final environment = _environment;
    if (environment == null) throw StateError('Invalid API environment');
    final prefs = await _preferences();
    await prefs.reload();
    final previous = prefs.get(AppStorageKeys.apiEnvironment);
    final interrupted = prefs.containsKey(
      AppStorageKeys.environmentMigrationPending,
    );
    if (previous == environment && !interrupted) return;

    final userKeys = prefs
        .getKeys()
        .where(
          (key) =>
              key == ApiApplicantAccountRepository.storageKey ||
              key == AppStorageKeys.dashboardServiceSlots ||
              key == appUpdateDismissedKey ||
              key.startsWith(AppStorageKeys.admissionChecklistPrefix),
        )
        .toList();
    final temporary = kIsWeb ? null : await _temporaryDirectory();
    final caches = temporary == null
        ? const <Directory>[]
        : [
            Directory(
              '${temporary.path}/${DocumentTemplateStore.temporaryFolder}',
            ),
            Directory(
              '${temporary.path}/${RemoteCourseFileStore.temporaryFolder}',
            ),
            Directory('${temporary.path}/${DocumentFileStore.temporaryFolder}'),
          ];
    final existingCaches = <Directory>[];
    for (final cache in caches) {
      if (await cache.exists()) existingCaches.add(cache);
    }
    final migrate =
        interrupted ||
        previous != null ||
        userKeys.isNotEmpty ||
        existingCaches.isNotEmpty ||
        prefs.containsKey(AppStorageKeys.pushEnabled) ||
        prefs.containsKey(AppStorageKeys.pushPermissionRequested) ||
        await _tokens.hasStoredSessionState() ||
        await _appLock.hasStoredBinding();
    if (migrate) {
      // Keep this marker even on error. Switching back to the previous
      // environment must still complete any interrupted cleanup.
      await _persist(
        prefs.setBool(AppStorageKeys.environmentMigrationPending, true),
      );
      await _tokens.clearForEnvironmentChange();
      await _appLock.clear('*');
      for (final key in userKeys) {
        await _persist(prefs.remove(key));
      }
      for (final cache in existingCaches) {
        await cache.delete(recursive: true);
      }
      if (prefs.get(AppStorageKeys.pushEnabled) == true) {
        await _persist(prefs.remove(AppStorageKeys.pushEnabled));
      }
      await _admissionsDraft.resetPushRegistration();
      await _resetPush();
    }
    await _persist(prefs.setString(AppStorageKeys.apiEnvironment, environment));
    if (migrate) {
      await _persist(prefs.remove(AppStorageKeys.environmentMigrationPending));
    }
  }

  Future<void> _persist(Future<bool> operation) async {
    if (!await operation) {
      throw StateError('Could not persist API environment migration');
    }
  }
}
