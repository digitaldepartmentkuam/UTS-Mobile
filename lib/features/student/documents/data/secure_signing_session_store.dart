import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/document_models.dart';
import '../domain/documents_repository.dart';
import 'documents_dto.dart';

/// Начатая подпись в защищённом хранилище: ссылка eGov mobile открывает
/// документ. Ключ свой у каждой учётной записи и каждого сервера, поэтому
/// запись переживает выход, но другому студенту не видна.
class SecureSigningSessionStore implements SigningSessionStore {
  SecureSigningSessionStore({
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

  Future<String> _key(String account) async {
    final digest = await Sha256().hash(
      utf8.encode('$baseUrl\n${account.toLowerCase()}'),
    );
    final hex = digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0'));
    return 'uts.documents.signing.v1.${hex.join()}';
  }

  @override
  Future<SigningSession?> read(String account) async {
    final key = await _key(account);
    final raw = await _storage.read(key: key);
    if (raw == null) return null;
    try {
      return decodeSession(jsonDecode(raw));
    } on FormatException {
      await _storage.delete(key: key);
      return null;
    }
  }

  @override
  Future<void> write(String account, SigningSession session) async =>
      _storage.write(
        key: await _key(account),
        value: jsonEncode(encodeSession(session)),
      );

  @override
  Future<void> clear(String account) async =>
      _storage.delete(key: await _key(account));
}
