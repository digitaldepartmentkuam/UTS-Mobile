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
  Future<AdmissionsDraft> read() async {
    final raw = await _storage.read(key: await _key);
    return raw == null
        ? AdmissionsDraft()
        : AdmissionsDraft.fromJson(jsonDecode(raw));
  }

  Future<void> _enqueue(Future<void> Function() operation) {
    final next = _writes.then(
      (_) => operation(),
      onError: (Object _, StackTrace _) => operation(),
    );
    _writes = next;
    return next;
  }

  @override
  Future<void> write(AdmissionsDraft draft) => _enqueue(() async {
    await _storage.write(key: await _key, value: jsonEncode(draft.toJson()));
  });
  @override
  Future<void> clear() =>
      _enqueue(() async => _storage.delete(key: await _key));
}
