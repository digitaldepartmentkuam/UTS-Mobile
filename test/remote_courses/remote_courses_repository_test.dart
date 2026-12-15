import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/maintenance_http.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/features/student/remote_courses/data/api_remote_courses_repository.dart';
import 'package:flutter_application_1/features/student/remote_courses/data/remote_course_file_store.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course_failure.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_courses_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/http.dart';
import 'contract_fixtures.dart';

class _Queue implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final replies = <FutureOr<ResponseBody> Function()>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    if (body != null && !options.path.endsWith('/refresh')) {
      await body.drain<void>();
    }
    return replies.removeAt(0)();
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late SessionCoordinator sessions;
  late MaintenanceHttp maintenance;
  late ApiClient api;
  late _Queue adapter;
  late _Queue refreshAdapter;
  late ApiRemoteCoursesRepository repository;
  late RemoteCourseFileStore files;
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('remote-course-tests-');
    sessions = SessionCoordinator();
    maintenance = MaintenanceHttp();
    refreshAdapter = _Queue();
    api = ApiClient(
      coordinator: sessions,
      maintenanceHttp: maintenance,
      tokenStore: MemoryTokenStore(),
      refreshDio: Dio()..httpClientAdapter = refreshAdapter,
    );
    api.setAccessToken('synthetic-token');
    adapter = _Queue();
    api.dio.httpClientAdapter = adapter;
    files = RemoteCourseFileStore(temporaryDirectory: () async => temp);
    repository = ApiRemoteCoursesRepository(
      ApiHandler(api.dio),
      sessions,
      files,
    );
    addTearDown(() async {
      repository.dispose();
      await files.close();
      api.dispose();
      await sessions.dispose();
      maintenance.dispose();
      await temp.delete(recursive: true);
    });
  });

  void reply(int status, String id) =>
      adapter.replies.add(() => jsonResponse(status, fixture(id)));

  test(
    'repeated equivalent content types preserve a streamed API error',
    () async {
      final request = RequestOptions(path: '/api/tasks/bank/files/download');
      final body = jsonResponse(403, fixture('F17'));
      final error = DioException.badResponse(
        statusCode: 403,
        requestOptions: request,
        response: Response<ResponseBody>(
          requestOptions: request,
          statusCode: 403,
          headers: Headers.fromMap({
            Headers.contentTypeHeader: [
              'application/json',
              'application/json; charset=utf-8',
            ],
          }),
          data: body,
        ),
      );
      final decoded = await readApiStreamError(error);
      expect(decoded.response?.statusCode, 403);
      expect(ApiErrorDetails(decoded.response?.data).code, 'not_for_app');
    },
  );

  test(
    'remote courses collection keeps HTTP 404 distinct from an empty list',
    () async {
      adapter.replies.add(() => ResponseBody.fromString('Not Found', 404));
      await expectLater(
        repository.courses(RemoteCancellation()),
        throwsA(
          isA<RemoteFailure>().having(
            (failure) => failure.kind,
            'kind',
            RemoteFailureKind.notFound,
          ),
        ),
      );
      expect(adapter.requests.single.path, '/api/tasks/remote/my');
    },
  );

  test('HTTP 401 refreshes the token without replaying the mutation', () async {
    await api.acceptTokens(
      accessToken: 'before',
      refreshToken: 'refresh-before',
    );
    refreshAdapter.replies.add(
      () => jsonResponse(
        200,
        jsonEnvelope({
          'accessToken': 'after',
          'refreshToken': 'refresh-after',
          'tokenType': 'Bearer',
          'accessExpiresAt': '2099-01-01T00:00:00Z',
          'refreshExpiresAt': '2099-02-01T00:00:00Z',
        }),
      ),
    );
    adapter.replies.add(() => ResponseBody.fromString('', 401));
    await expectLater(
      repository.accept('id', RemoteCancellation()),
      throwsA(
        isA<RemoteFailure>().having(
          (error) => error.kind,
          'kind',
          RemoteFailureKind.unauthorized,
        ),
      ),
    );
    expect(refreshAdapter.requests, hasLength(1));
    expect(adapter.requests, hasLength(1));
    expect((await api.readTokens())?.accessToken, 'after');
  });

  test('multipart overhead is counted before opening a file stream', () async {
    const length = RemoteUploadRules.multipartLimitBytes;
    final file = RemoteUpload(
      name: 'large.pdf',
      bytes: length,
      length: () async => length,
      openRead: () =>
          throw StateError('Oversized requests must not start reading files'),
    );
    await expectLater(
      repository.submit(
        'id',
        text: null,
        format: null,
        files: [file],
        cancel: RemoteCancellation(),
        onProgress: (_, _) {},
      ),
      throwsA(
        isA<RemoteFailure>().having(
          (error) => error.kind,
          'kind',
          RemoteFailureKind.tooLarge,
        ),
      ),
    );
    expect(adapter.requests, isEmpty);
  });

  test(
    'an attachment redirect is rejected without sending a second request',
    () async {
      adapter.replies.add(
        () => ResponseBody.fromString(
          '',
          302,
          headers: {
            'location': ['https://external.example/private'],
          },
        ),
      );
      await expectLater(
        repository.download(
          const RemoteFile('id', 'a.pdf', '', 5),
          submission: false,
          cancel: RemoteCancellation(),
          onProgress: (_, _) {},
        ),
        throwsA(isA<RemoteFailure>()),
      );
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.followRedirects, isFalse);
      expect(await temp.list().toList(), isEmpty);
    },
  );

  test(
    'uses one encoded ids parameter and a protected detail with exact casing',
    () async {
      reply(200, 'F18');
      reply(200, 'F05');
      await repository.subjects([
        'enc-subject-11',
        '+/==',
      ], RemoteCancellation());
      await repository.work('enc-assignment-1', RemoteCancellation());
      final request = adapter.requests.first;
      expect(request.uri.queryParameters['ids'], 'enc-subject-11,+/==');
      expect(request.uri.toString(), contains('%2B%2F%3D%3D'));
      expect(request.headers['Authorization'], 'Bearer synthetic-token');
      expect(adapter.requests.last.queryParameters, {
        'assignmentIdEnc': 'enc-assignment-1',
      });
    },
  );

  test('multipart preserves wire names and repeated streamed files and disallows replay', () async {
    reply(200, 'F15');
    reply(200, 'F16');
    RemoteUpload file(String name) => RemoteUpload(
      name: name,
      bytes: 3,
      length: () async => 3,
      openRead: () => Stream.value([1, 2, 3]),
    );
    final receipt = await repository.submit(
      'id+/=',
      text: 'Ответ',
      format: WorkTextFormat.plain,
      files: [file('a.pdf'), file('b.pdf')],
      cancel: RemoteCancellation(),
      onProgress: (_, _) {},
    );
    expect(receipt.attempt, 1);
    await repository.accept('id+/=', RemoteCancellation());
    final request = adapter.requests.first;
    final form = request.data as FormData;
    expect(
      form.fields,
      containsAll(
        [
          const MapEntry('assignmentID_Enc', 'id+/='),
          const MapEntry('answerText', 'Ответ'),
          const MapEntry('answerFormat', '0'),
        ].map(
          (entry) => predicate<MapEntry<String, String>>(
            (actual) => actual.key == entry.key && actual.value == entry.value,
          ),
        ),
      ),
    );
    expect(form.files.map((file) => file.key), ['files', 'files']);
    expect(adapter.requests.last.data, {'assignmentID_Enc': 'id+/='});
    expect(
      adapter.requests.every(
        (request) =>
            request.extra[sessionNoAuthReplayExtraKey] == true &&
            !request.followRedirects,
      ),
      isTrue,
    );
  });

  test(
    'empty 401, HTML 413, ProblemDetails and empty 503 never replay a POST',
    () async {
      adapter.replies
        ..add(() => ResponseBody.fromString('', 401))
        ..add(
          () => ResponseBody.fromString(
            '<html>Too large</html>',
            413,
            headers: {
              Headers.contentTypeHeader: ['text/html'],
            },
          ),
        )
        ..add(
          () => jsonResponse(
            400,
            fixture('E06'),
            headers: {
              Headers.contentTypeHeader: ['application/problem+json'],
            },
          ),
        )
        ..add(() => ResponseBody.fromString('', 503));
      for (final status in [401, 413, 400, 503]) {
        await expectLater(
          repository.submit(
            'id',
            text: 'answer',
            format: null,
            files: [],
            cancel: RemoteCancellation(),
            onProgress: (_, _) {},
          ),
          throwsA(
            isA<RemoteFailure>().having(
              (error) => error.status,
              'HTTP status',
              status,
            ),
          ),
        );
      }
      expect(adapter.requests, hasLength(4));
    },
  );

  test(
    'streamed JSON allowlist and maintenance errors keep their machine codes',
    () async {
      reply(403, 'F17');
      adapter.replies.add(
        () => jsonResponse(
          503,
          fixture('F20'),
          headers: {
            'retry-after': ['300'],
          },
        ),
      );
      final received = maintenance.rejections.first;
      const file = RemoteFile('id/+=', 'paper.pdf', 'application/pdf', 5);
      Future<String> download() => repository.download(
        file,
        submission: false,
        cancel: RemoteCancellation(),
        onProgress: (_, _) {},
      );
      await expectLater(
        download(),
        throwsA(
          isA<RemoteFailure>().having(
            (error) => error.kind,
            'kind',
            RemoteFailureKind.unavailable,
          ),
        ),
      );
      expect(api.hasAccessToken, isTrue);
      await expectLater(
        download(),
        throwsA(
          isA<RemoteFailure>().having(
            (error) => error.kind,
            'kind',
            RemoteFailureKind.maintenance,
          ),
        ),
      );
      expect((await received).endsAt, DateTime.utc(2026, 12, 13, 12, 5));
      expect(await temp.list().toList(), isEmpty);
      expect(adapter.requests.first.queryParameters, {'fileIdEnc': 'id/+='});
    },
  );

  test('404 and incomplete stream never create a completed document', () async {
    reply(404, 'E09');
    final headers = {
      'content-disposition': ['attachment; filename=x.pdf'],
      'content-length': ['5'],
    };
    adapter.replies.add(
      () => ResponseBody.fromString('123', 200, headers: headers),
    );
    const file = RemoteFile('id', '../../x.pdf', 'application/pdf', 5);
    Future<String> download() => repository.download(
      file,
      submission: true,
      cancel: RemoteCancellation(),
      onProgress: (_, _) {},
    );
    await expectLater(
      download(),
      throwsA(
        isA<RemoteFailure>().having(
          (error) => error.kind,
          'kind',
          RemoteFailureKind.notFound,
        ),
      ),
    );
    await expectLater(
      download(),
      throwsA(
        isA<RemoteFailure>().having(
          (error) => error.kind,
          'kind',
          RemoteFailureKind.incomplete,
        ),
      ),
    );
    expect(
      await temp.list(recursive: true).where((entry) => entry is File).toList(),
      isEmpty,
    );
    adapter.replies.add(
      () => ResponseBody.fromString('12345', 200, headers: headers),
    );
    final path = await download();
    expect(await File(path).readAsString(), '12345');
    expect(path, contains('attachment-'));
    expect(path, isNot(contains('..')));
    sessions.advance(sessions.generation);
    await files.close();
    expect(await File(path).exists(), isFalse);
  });

  test('session downloads reuse one copy per source and file ID, including parallel calls', () async {
    const file = RemoteFile('same-id', 'answer.pdf', 'application/pdf', 5);
    final firstReply = Completer<ResponseBody>();
    const headers = {
      'content-disposition': ['attachment'],
      'content-length': ['5'],
    };
    adapter.replies.add(() => firstReply.future);
    Future<String> download({bool submission = false}) => repository.download(
      file,
      submission: submission,
      cancel: RemoteCancellation(),
      onProgress: (_, _) {},
    );
    final first = download();
    final concurrent = download();
    firstReply.complete(
      ResponseBody.fromString('bank!', 200, headers: headers),
    );
    final path = await first;
    expect(await concurrent, path);
    expect(await download(), path);
    expect(adapter.requests, hasLength(1));
    adapter.replies.add(
      () => ResponseBody.fromString('work!', 200, headers: headers),
    );
    final submission = await download(submission: true);
    expect(submission, isNot(path));
    expect(await File(path).readAsString(), 'bank!');
    expect(await File(submission).readAsString(), 'work!');
    expect(
      await temp.list(recursive: true).where((entry) => entry is File).toList(),
      hasLength(2),
    );
    sessions.advance(sessions.generation);
    await files.close();
    expect(await File(path).exists(), isFalse);
    expect(await File(submission).exists(), isFalse);
  });

  test(
    'changing generation during a stream cancels it and clears the part file',
    () async {
      final stream = StreamController<Uint8List>();
      addTearDown(stream.close);
      adapter.replies.add(
        () => ResponseBody(
          stream.stream,
          200,
          headers: {
            'content-disposition': ['attachment'],
            'content-length': ['5'],
          },
        ),
      );
      final wrote = Completer<void>();
      final download = repository.download(
        const RemoteFile('id', 'a.pdf', '', 5),
        submission: true,
        cancel: RemoteCancellation(),
        onProgress: (_, _) => wrote.complete(),
      );
      stream.add(Uint8List.fromList([1]));
      await wrote.future;
      sessions.advance(sessions.generation);
      await expectLater(download, throwsA(isA<RemoteFailure>()));
      await files.close();
      expect(
        await temp
            .list(recursive: true)
            .where((entry) => entry is File)
            .toList(),
        isEmpty,
      );
    },
  );
}
