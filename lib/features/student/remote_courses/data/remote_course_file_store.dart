import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/remote_course.dart';
import '../domain/remote_course_failure.dart';

class RemoteCourseFileStore {
  RemoteCourseFileStore({Future<Directory> Function()? temporaryDirectory})
    : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  static const temporaryFolder = 'uts-remote-courses';
  final Future<Directory> Function() _temporaryDirectory;
  static final _sweepByRoot = <String, Future<void>>{};
  final _writes = <Future<String>>{};
  final _unmovedPickerCopies = <File>{};
  Future<Directory>? _directory;
  bool _closed = false;
  int _sequence = 0;

  Future<Directory> _open() async {
    final temporary = await _temporaryDirectory();
    final root = Directory('${temporary.path}/$temporaryFolder');
    await root.create(recursive: true);
    await _sweepByRoot.putIfAbsent(root.path, () async {
      await for (final entity in root.list(followLinks: false)) {
        if (entity is Directory) await _delete(entity);
      }
    });
    return root.createTemp('session-');
  }

  Future<String> save(
    ResponseBody body,
    RemoteFile file, {
    required int? contentLength,
    required CancelToken cancel,
    required bool Function() isCurrent,
    required ProgressCallback onProgress,
  }) {
    return _track(
      _save(body, file, contentLength, cancel, isCurrent, onProgress),
    );
  }

  Future<String> keepPickerCopy(String path) => _track(_keepPickerCopy(path));

  Future<bool> hasCompleteAttachment(String path, int bytes) async {
    try {
      return !_closed && await File(path).length() == bytes;
    } on FileSystemException {
      return false;
    }
  }

  Future<void> discardAttachment(String path) => _delete(File(path));

  Future<String> _keepPickerCopy(String path) async {
    if (!Platform.isAndroid && !Platform.isIOS) return path;
    try {
      final temporary = await _temporaryDirectory();
      final root = await temporary.resolveSymbolicLinks();
      final canonical = await File(path).resolveSymbolicLinks();
      if (!canonical.startsWith('$root/')) return path;
      final relative = canonical.substring(root.length + 1);
      // Android file_selector imports into a URI-derived UUID directory.
      // On iOS the document picker is launched with asCopy: true.
      if (Platform.isAndroid &&
          !RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-3[0-9a-f]{3}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$',
          ).hasMatch(relative)) {
        return path;
      }
      final copy = File(canonical);
      if (_closed) {
        await _delete(copy);
        return path;
      }
      _unmovedPickerCopies.add(copy);
      final directory = await (_directory ??= _open());
      if (_closed) return path;
      final owned = await copy.rename(
        '${directory.path}/picked-${++_sequence}',
      );
      _unmovedPickerCopies.remove(copy);
      return owned.path;
    } on FileSystemException {
      // If the picker file remains accessible it can still be sent in place.
      return path;
    }
  }

  Future<String> _track(Future<String> operation) {
    _writes.add(operation);
    return operation.whenComplete(() => _writes.remove(operation));
  }

  Future<String> _save(
    ResponseBody body,
    RemoteFile file,
    int? contentLength,
    CancelToken cancel,
    bool Function() isCurrent,
    ProgressCallback onProgress,
  ) async {
    final stream = StreamIterator(body.stream);
    var reading = true;
    unawaited(
      cancel.whenCancel.then((_) {
        if (reading) return stream.cancel();
      }),
    );
    File? part;
    File? completed;
    void checkSession() {
      if (_closed || cancel.isCancelled || !isCurrent()) {
        throw const RemoteFailure(RemoteFailureKind.cancelled);
      }
    }

    try {
      checkSession();
      final directory = await (_directory ??= _open());
      checkSession();
      final extension = remoteExtension(file.name);
      final suffix = RegExp(r'^[a-z0-9]{1,12}$').hasMatch(extension)
          ? '.$extension'
          : '';
      final path = '${directory.path}/attachment-${++_sequence}$suffix';
      part = File('$path.part');
      final sink = await part.open(mode: FileMode.write);
      final expected = contentLength ?? file.bytes;
      var received = 0;
      try {
        while (await stream.moveNext().timeout(const Duration(seconds: 60))) {
          checkSession();
          final bytes = stream.current;
          received += bytes.length;
          if (received > expected) {
            throw const RemoteFailure(RemoteFailureKind.incomplete);
          }
          await sink.writeFrom(bytes);
          checkSession();
          onProgress(received, expected);
        }
      } finally {
        await sink.close();
      }
      checkSession();
      if (received != expected || received != file.bytes) {
        throw const RemoteFailure(RemoteFailureKind.incomplete);
      }
      completed = await part.rename(path);
      checkSession();
      return path;
    } on Object catch (error) {
      if (completed != null) await _delete(completed);
      if (error is RemoteFailure) rethrow;
      checkSession();
      if (error is FileSystemException) {
        throw const RemoteFailure(RemoteFailureKind.storage);
      }
      throw const RemoteFailure(RemoteFailureKind.incomplete);
    } finally {
      reading = false;
      await stream.cancel();
      if (part != null) await _delete(part);
    }
  }

  Future<void> close() async {
    _closed = true;
    await Future.wait(
      _writes
          .map((write) => write.then<void>((_) {}, onError: (Object _) {}))
          .toList(),
    );
    for (final file in _unmovedPickerCopies.toList()) {
      await _delete(file);
    }
    _unmovedPickerCopies.clear();
    try {
      final directory = await _directory;
      if (directory != null) await _delete(directory);
    } on FileSystemException {
      // The next run attempts to remove any leftover temporary directories.
    }
  }

  static Future<void> _delete(FileSystemEntity entity) async {
    try {
      if (await entity.exists()) {
        await entity.delete(recursive: entity is Directory);
      }
    } on FileSystemException {
      // OS cache eviction or a retained file handle can race with cleanup.
    }
  }
}
