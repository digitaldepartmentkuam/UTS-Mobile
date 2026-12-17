import 'dart:async';

import 'remote_course.dart';

typedef RemoteTransferProgress = void Function(int completed, int total);

class RemoteCancellation {
  final _completion = Completer<void>();
  bool get isCancelled => _completion.isCompleted;
  Future<void> get whenCancel => _completion.future;

  void cancel() {
    if (!isCancelled) _completion.complete();
  }
}

class RemoteUpload {
  const RemoteUpload({
    required this.name,
    required this.bytes,
    required this.length,
    required this.openRead,
    this.mimeType,
  });

  final String name;
  final int bytes;
  final Future<int> Function() length;
  final Stream<List<int>> Function() openRead;
  final String? mimeType;
}

abstract interface class RemoteCoursesRepository {
  Future<List<RemoteCourse>> courses(RemoteCancellation cancel);
  Future<Map<String, String>> subjects(
    List<String> ids,
    RemoteCancellation cancel,
  );
  Future<RemoteWork> work(String id, RemoteCancellation cancel);
  Future<RemoteUploadRules> uploadRules(RemoteCancellation cancel);
  Future<String> keepPickerCopy(String path);
  Future<RemoteSubmission> submit(
    String id, {
    required String? text,
    required WorkTextFormat? format,
    required List<RemoteUpload> files,
    required RemoteCancellation cancel,
    required RemoteTransferProgress onProgress,
  });
  Future<void> accept(String id, RemoteCancellation cancel);
  Future<String> download(
    RemoteFile file, {
    required bool submission,
    required RemoteCancellation cancel,
    required RemoteTransferProgress onProgress,
  });

  bool get isCurrent;
}
