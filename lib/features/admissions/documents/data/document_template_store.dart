import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';

import 'public_documents_repository.dart';

/// Opaque IDs never become path segments. Equal display names remain isolated.
class DocumentTemplateStore {
  const DocumentTemplateStore({this.root});
  static const temporaryFolder = 'admission-templates';
  final Directory? root;

  Future<File> save(String documentId, DocumentTemplate template) async {
    final digest = await Sha256().hash(utf8.encode(documentId));
    final key = digest.bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    final base = root ?? await getTemporaryDirectory();
    final directory = await Directory('${base.path}/$temporaryFolder/$key')
        .create(recursive: true);
    final name = template.name;
    if (name.isEmpty ||
        name == '.' ||
        name == '..' ||
        name.contains('/') ||
        name.contains(String.fromCharCode(92)) ||
        name.runes.any((code) => code < 32)) {
      throw const FormatException('Invalid template filename');
    }
    return File('${directory.path}/$name')
        .writeAsBytes(template.bytes, flush: true);
  }
}
