import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../domain/documents_repository.dart';

/// PDF живут во временной папке, пока открыт просмотр или «Поделиться».
class DocumentFileStore implements DocumentFiles {
  DocumentFileStore({Future<Directory> Function()? temporaryDirectory})
    : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  static const temporaryFolder = 'uts-documents';

  /// Android-копия файла, которую share_plus оставляет до следующего раза.
  static const _shareFolder = 'share_plus';

  final Future<Directory> Function() _temporaryDirectory;

  /// Меняется при выходе: файл прежней учётной записи после него не остаётся.
  int _generation = 0;

  /// Файлы, которые остались, если приложение закрыли посреди просмотра.
  Future<void>? _sweep;

  @override
  Future<String> save(Uint8List bytes, String fileName) async {
    final generation = _generation;
    final root = Directory(
      '${(await _temporaryDirectory()).path}/$temporaryFolder',
    );
    await (_sweep ??= _delete(root));
    await root.create(recursive: true);
    final directory = await root.createTemp('pdf-');
    final file = File('${directory.path}/${safeFileName(fileName)}');
    await file.writeAsBytes(bytes, flush: true);
    if (generation != _generation) {
      await _delete(directory);
      throw const FileSystemException('Session changed');
    }
    return file.path;
  }

  @override
  Future<void> discard(String path) => _delete(File(path).parent);

  @override
  Future<void> clear() async {
    _generation++;
    final temporary = await _temporaryDirectory();
    for (final folder in [temporaryFolder, _shareFolder]) {
      await _delete(Directory('${temporary.path}/$folder'));
    }
  }

  static Future<void> _delete(Directory directory) async {
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
    } on FileSystemException {
      // The OS can evict its cache at the same moment.
    }
  }

  /// Имя видит получатель, поэтому кириллица остаётся. Имя файла на Android
  /// ограничено 255 байтами.
  static String safeFileName(String value) {
    var name = value
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (name.toLowerCase().endsWith('.pdf')) {
      name = name.substring(0, name.length - 4).trim();
    }
    name = String.fromCharCodes(name.runes.take(60)).trim();
    if (name.replaceAll('.', '').isEmpty) name = 'document';
    return '$name.pdf';
  }
}
