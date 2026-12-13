import 'dart:async';

import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/remote_course.dart';
import '../domain/remote_course_failure.dart';
import '../domain/remote_courses_repository.dart';
import 'remote_course_dto.dart';
import 'remote_course_file_store.dart';

class ApiRemoteCoursesRepository implements RemoteCoursesRepository {
  ApiRemoteCoursesRepository(this._api, this._sessions, this._files)
    : _generation = _sessions.generation {
    _subscription = _sessions.generations.listen((_) => dispose());
  }

  final ApiHandler _api;
  final SessionCoordinator _sessions;
  final RemoteCourseFileStore _files;
  final int _generation;
  final _active = <CancelToken>{};
  final _attachments = <(bool, String), String>{};
  final _downloads = <(bool, String), Future<String>>{};
  late final StreamSubscription<int> _subscription;
  bool _disposed = false;

  @override
  bool get isCurrent => !_disposed && _sessions.isCurrent(_generation);

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _attachments.clear();
    for (final token in _active) {
      token.cancel();
    }
    unawaited(_subscription.cancel());
    unawaited(_files.close());
  }

  Options _options({bool mutation = false, bool stream = false}) => Options(
    followRedirects: false,
    responseType: stream ? ResponseType.stream : ResponseType.json,
    headers: stream
        ? const {'Accept': '*/*', 'Accept-Encoding': 'identity'}
        : null,
    sendTimeout: mutation ? const Duration(minutes: 5) : null,
    receiveTimeout: mutation || stream ? const Duration(minutes: 2) : null,
    extra: {
      sessionPolicyExtraKey: SessionRequestPolicy.protected,
      if (mutation) sessionNoAuthReplayExtraKey: true,
    },
  );

  @override
  Future<List<RemoteCourse>> courses(RemoteCancellation cancel) =>
      _get('/api/tasks/remote/my', remoteCoursesFromJson, cancel);

  @override
  Future<RemoteWork> work(String id, RemoteCancellation cancel) async {
    final work = await _get(
      '/api/tasks/my/detail',
      remoteWorkFromJson,
      cancel,
      query: {'assignmentIdEnc': id},
    );
    if (work.id != null && work.id != id) {
      throw const RemoteFailure(RemoteFailureKind.invalid);
    }
    return work;
  }

  @override
  Future<RemoteUploadRules> uploadRules(RemoteCancellation cancel) => _get(
    '/api/tasks/settings/upload-rules',
    remoteUploadRulesFromJson,
    cancel,
  );

  @override
  Future<String> keepPickerCopy(String path) => _files.keepPickerCopy(path);

  @override
  Future<Map<String, String>> subjects(
    List<String> ids,
    RemoteCancellation cancel,
  ) async {
    if (ids.isEmpty) return const {};
    final resolved = await _get(
      '/api/subject/all',
      remoteSubjectsFromJson,
      cancel,
      query: {'ids': ids.join(','), 'pageNumber': 1, 'pageSize': 100},
    );
    return Map.fromEntries(
      resolved.entries.where((entry) => ids.contains(entry.key)),
    );
  }

  Future<T> _get<T>(
    String path,
    T Function(Object?) decode,
    RemoteCancellation cancel, {
    Map<String, Object?>? query,
  }) => _run(
    cancel,
    (token) async => (await _api.getData(
      path,
      decode: decode,
      queryParameters: query,
      options: _options(),
      cancelToken: token,
    )).data,
  );

  @override
  Future<RemoteSubmission> submit(
    String id, {
    required String? text,
    required WorkTextFormat? format,
    required List<RemoteUpload> files,
    required RemoteCancellation cancel,
    required RemoteTransferProgress onProgress,
  }) => _run(
    cancel,
    (token) async {
      final form = FormData();
      form.fields.add(MapEntry('assignmentID_Enc', id));
      if (text != null) form.fields.add(MapEntry('answerText', text));
      if (format?.wire case final wire?) {
        form.fields.add(MapEntry('answerFormat', wire.toString()));
      }
      for (final file in files) {
        try {
          if (await file.length() != file.bytes || file.bytes <= 0) {
            throw const RemoteFailure(RemoteFailureKind.invalid);
          }
        } on Exception {
          throw const RemoteFailure(RemoteFailureKind.invalid);
        }
        _check(cancel);
        form.files.add(
          MapEntry(
            'files',
            MultipartFile.fromStream(
              file.openRead,
              file.bytes,
              filename: file.name,
              contentType: _fileContentType(file.mimeType),
            ),
          ),
        );
      }
      if (form.length > RemoteUploadRules.multipartLimitBytes) {
        throw const RemoteFailure(RemoteFailureKind.tooLarge);
      }
      return (await _api.postData(
        '/api/tasks/submissions/submit',
        decode: remoteSubmissionFromJson,
        data: form,
        options: _options(mutation: true),
        cancelToken: token,
        onSendProgress: onProgress,
      )).data;
    },
    mutation: true,
    reconcileOnBadRequest: true,
  );

  @override
  Future<void> accept(String id, RemoteCancellation cancel) =>
      _run(cancel, (token) async {
        final response = await _api.postData(
          '/api/tasks/my/accept',
          decode: (data) => data as bool,
          data: {'assignmentID_Enc': id},
          options: _options(mutation: true),
          cancelToken: token,
        );
        if (!response.data) {
          throw const RemoteFailure(RemoteFailureKind.invalid, uncertain: true);
        }
      }, mutation: true);

  @override
  Future<String> download(
    RemoteFile file, {
    required bool submission,
    required RemoteCancellation cancel,
    required RemoteTransferProgress onProgress,
  }) => _run(cancel, (token) async {
    final id = file.id;
    if (id == null) throw const RemoteFailure(RemoteFailureKind.notFound);
    final key = (submission, id);
    final cached = _attachments[key];
    if (cached != null &&
        await _files.hasCompleteAttachment(cached, file.bytes)) {
      _check(cancel);
      return cached;
    }
    _check(cancel);
    final existing = _downloads[key];
    final operation =
        existing ?? _downloadAttachment(file, key, token, onProgress);
    final path = await Future.any([
      operation,
      token.whenCancel.then<String>(
        (_) => throw const RemoteFailure(RemoteFailureKind.cancelled),
      ),
    ]);
    if (!await _files.hasCompleteAttachment(path, file.bytes)) {
      _check(cancel);
      throw const RemoteFailure(RemoteFailureKind.incomplete);
    }
    return path;
  });

  Future<String> _downloadAttachment(
    RemoteFile file,
    (bool, String) key,
    CancelToken token,
    RemoteTransferProgress onProgress,
  ) {
    final operation =
        (() async {
          final previous = _attachments.remove(key);
          if (previous != null) await _files.discardAttachment(previous);
          final path = await _fetchAttachment(file, key, token, onProgress);
          if (isCurrent) _attachments[key] = path;
          return path;
        })().whenComplete(() {
          _downloads.remove(key);
        });
    _downloads[key] = operation;
    return operation;
  }

  Future<String> _fetchAttachment(
    RemoteFile file,
    (bool, String) key,
    CancelToken token,
    RemoteTransferProgress onProgress,
  ) async {
    final (submission, id) = key;
    final response = await _api.request<ResponseBody>(
      submission
          ? '/api/tasks/submissions/download'
          : '/api/tasks/bank/files/download',
      method: 'GET',
      queryParameters: {'fileIdEnc': id},
      options: _options(stream: true),
      cancelToken: token,
    );
    final body = response.data;
    final disposition = response.headers
        .value('content-disposition')
        ?.toLowerCase();
    if (response.statusCode != 200 ||
        body == null ||
        disposition?.split(';').first.trim() != 'attachment') {
      if (body != null) await body.stream.listen(null).cancel();
      throw const RemoteFailure(RemoteFailureKind.incomplete);
    }
    return _files.save(
      body,
      file,
      contentLength: int.tryParse(
        response.headers.value('content-length') ?? '',
      ),
      cancel: token,
      isCurrent: () => isCurrent,
      onProgress: onProgress,
    );
  }

  void _check(RemoteCancellation cancel) {
    if (!isCurrent || cancel.isCancelled) {
      throw const RemoteFailure(RemoteFailureKind.cancelled);
    }
  }

  Future<T> _run<T>(
    RemoteCancellation cancel,
    Future<T> Function(CancelToken) operation, {
    bool mutation = false,
    bool reconcileOnBadRequest = false,
  }) async {
    _check(cancel);
    final token = CancelToken();
    _active.add(token);
    unawaited(
      cancel.whenCancel.then((_) {
        if (_active.contains(token)) token.cancel();
      }),
    );
    try {
      final result = await operation(token);
      if (!mutation) {
        _check(cancel);
      } else if (!isCurrent) {
        throw const RemoteFailure(RemoteFailureKind.cancelled);
      }
      return result;
    } on ApiTransportException catch (error) {
      throw _failure(
        error.statusCode,
        error.details.code,
        mutation,
        transport: error.kind,
        reconcileOnBadRequest: reconcileOnBadRequest,
      );
    } on ApiEnvelopeException catch (error) {
      throw _failure(
        error.statusCode,
        error.details.code,
        mutation,
        reconcileOnBadRequest: reconcileOnBadRequest,
      );
    } finally {
      _active.remove(token);
    }
  }
}

DioMediaType? _fileContentType(String? value) {
  if (value == null || value.contains(RegExp(r'[\r\n]'))) return null;
  try {
    return DioMediaType.parse(value);
  } on FormatException {
    return null;
  }
}

RemoteFailure _failure(
  int? status,
  String? code,
  bool mutation, {
  ApiTransportFailureKind? transport,
  bool reconcileOnBadRequest = false,
}) {
  final kind = switch ((status, code, transport)) {
    (403, 'not_for_app', _) => RemoteFailureKind.unavailable,
    (503, 'maintenance', _) => RemoteFailureKind.maintenance,
    (401, _, _) => RemoteFailureKind.unauthorized,
    (403, _, _) => RemoteFailureKind.forbidden,
    (404, _, _) => RemoteFailureKind.notFound,
    (413, _, _) => RemoteFailureKind.tooLarge,
    (400 || 415 || 422, _, _) => RemoteFailureKind.invalid,
    (_, _, ApiTransportFailureKind.cancelled) => RemoteFailureKind.cancelled,
    (
      _,
      _,
      ApiTransportFailureKind.timeout ||
          ApiTransportFailureKind.connection ||
          ApiTransportFailureKind.tls,
    ) =>
      RemoteFailureKind.network,
    _ => RemoteFailureKind.unknown,
  };
  final uncertain =
      mutation &&
      (status == null ||
          status >= 500 ||
          status == 401 ||
          status == 409 ||
          (reconcileOnBadRequest && status == 400));
  return RemoteFailure(kind, uncertain: uncertain, status: status);
}
