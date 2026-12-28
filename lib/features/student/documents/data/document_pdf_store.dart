import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Временные PDF документов: открыть во встроенном просмотрщике и удалить.
class DocumentPdfStore {
  DocumentPdfStore({Future<Directory> Function()? temporaryDirectory})
    : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  static const folder = 'signing_documents';
  final Future<Directory> Function() _temporaryDirectory;

  Future<File> write(String name, Uint8List bytes) async {
    final directory = Directory(
      '${(await _temporaryDirectory()).path}/$folder',
    );
    await directory.create(recursive: true);
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return File('${directory.path}/$safe.pdf').writeAsBytes(bytes, flush: true);
  }

  Future<void> clear() async {
    final directory = Directory(
      '${(await _temporaryDirectory()).path}/$folder',
    );
    if (await directory.exists()) await directory.delete(recursive: true);
  }
}
