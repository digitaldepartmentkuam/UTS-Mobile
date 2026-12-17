import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/admissions_draft.dart';

/// Separate from auth records, scoped to the configured backend. No plaintext PII.
class SecureAdmissionsDraftRepository implements AdmissionsDraftRepository {
  SecureAdmissionsDraftRepository({
    required this.baseUrl,
    FlutterSecureStorage? storage,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.first_unlock_this_device,
             ),
           );
  final String baseUrl;
  final FlutterSecureStorage _storage;
  Future<void> _writes = Future<void>.value();

  Future<String> get _key async {
    final digest = await Sha256().hash(
      utf8.encode(baseUrl.replaceAll(RegExp(r'/+$'), '')),
    );
    return 'uts.admissions.draft.v1.${digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  @override
  Future<AdmissionsDraft> read() => _enqueue(_readAndMigrate);

  Future<AdmissionsDraft> _readAndMigrate() async {
    final key = await _key;
    final raw = await _storage.read(key: key);
    if (raw == null) return AdmissionsDraft();
    final draft = AdmissionsDraft.fromJson(jsonDecode(raw));
    final sanitized = jsonEncode(draft.toJson());
    if (sanitized != raw) {
      await _storage.write(key: key, value: sanitized);
    }
    return draft;
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final next = _writes.then((_) => operation());
    _writes = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  @override
  Future<void> write(AdmissionsDraft draft) => _enqueue(() async {
    await _storage.write(key: await _key, value: jsonEncode(draft.toJson()));
  });

  /// An acknowledged subscription may have been revoked while away. Keep the
  /// application and any completed account handoff, and register afresh.
  Future<void> resetPushRegistration() => _enqueue(() async {
    final draft = await _readAndMigrate();
    final subscription = draft.pushSubscription;
    if (subscription == null) return;
    final version = subscription['version'];
    // Preserve ordering on the server while discarding the previous payload.
    final checkpoint = version is int
        ? {'version': version, 'acknowledged': true}
        : null;
    await _storage.write(
      key: await _key,
      value: jsonEncode(
        draft
            .copy(clearPush: checkpoint == null, pushSubscription: checkpoint)
            .toJson(),
      ),
    );
  });

  @override
  Future<void> clear() =>
      _enqueue(() async => _storage.delete(key: await _key));
}
