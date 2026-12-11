import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/features/student/profile/data/api_profile_photo_repository.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/data/api_schedule_repository.dart';

import 'helpers/attendance_device.dart';

const _body = {
  'success': true,
  'data': {
    'accessToken': 'access-new',
    'refreshToken': 'refresh-new',
    'tokenType': 'Bearer',
    'accessExpiresAt': '2099-01-01T00:00:00Z',
    'refreshExpiresAt': '2099-02-01T00:00:00Z',
  },
};

ResponseBody _response(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final FutureOr<ResponseBody> Function(RequestOptions request, int call) reply;
  final List<RequestOptions> requests = [];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return reply(options, requests.length);
  }

  @override
  void close({bool force = false}) {}
}

class _OfflineHttpClient implements HttpClient {
  int opens = 0;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    opens++;
    throw const SocketException('synthetic DNS failure');
  }

  @override
  set connectionTimeout(Duration? _) {}

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RefreshContractAdapter extends _Adapter {
  _RefreshContractAdapter() : super((_, _) => _response(200, _body));

  String? jsonBody;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    if (stream != null) {
      jsonBody = utf8.decode(await stream.expand((chunk) => chunk).toList());
    }
    return super.fetch(options, stream, cancel);
  }
}

class _MultipartAdapter extends _Adapter {
  _MultipartAdapter(super.reply);

  final bodies = <List<int>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    expect((options.data as FormData).isFinalized, isTrue);
    bodies.add(await stream!.expand((chunk) => chunk).toList());
    return super.fetch(options, stream, cancel);
  }
}

ProfilePhotoFile _photo() => ProfilePhotoFile(
  bytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0x41, 0x42]),
  fileName: 'avatar.jpg',
  mimeType: 'image/jpeg',
);

class _FailingStore extends MemoryTokenStore {
  bool failRead = false;
  @override
  Future<TokenRecord?> readRecord() async {
    if (failRead) throw StateError('storage unavailable');
    return super.readRecord();
  }

  bool failCommit = false;
  bool failJournal = false;
  Duration journalDelay = Duration.zero;
  @override
  Future<void> writeRecord(TokenRecord value) async {
    if (value.recoveryAttempted && journalDelay > Duration.zero) {
      await Future<void>.delayed(journalDelay);
    }
    if ((failCommit && value.refreshToken == 'refresh-new') || failJournal) {
      throw StateError('storage unavailable');
    }
    await super.writeRecord(value);
  }
}

class _JournalGateStore extends MemoryTokenStore {
  final journaling = Completer<void>();
  final finishWrite = Completer<void>();

  @override
  Future<void> writeRecord(TokenRecord value) async {
    if (value.pendingSince != null && !journaling.isCompleted) {
      journaling.complete();
      await finishWrite.future;
    }
    await super.writeRecord(value);
  }
}

class _FaultySecureStorage implements FlutterSecureStorage {
  final Map<String, String> values = {};
  bool failTombstone = false;
  bool failDelete = false;
  @override
  dynamic noSuchMethod(Invocation call) {
    final key = call.namedArguments[#key] as String;
    if (call.memberName == #read) return Future<String?>.value(values[key]);
    if (call.memberName == #write) {
      final value = call.namedArguments[#value] as String;
      if (failTombstone && value == '{"cleared":true}') {
        return Future<void>.error(StateError('tombstone failed'));
      }
      values[key] = value;
      return Future<void>.value();
    }
    if (call.memberName == #delete) {
      if (failDelete) return Future<void>.error(StateError('delete failed'));
      values.remove(key);
      return Future<void>.value();
    }
    return super.noSuchMethod(call);
  }
}

ApiClient _client(
  TokenStore store,
  _Adapter adapter, {
  SessionCoordinator? coordinator,
  Duration repeat = const Duration(seconds: 10),
}) {
  final transport = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
    ..httpClientAdapter = adapter;
  final client = ApiClient(
    tokenStore: store,
    coordinator: coordinator ?? SessionCoordinator.process,
    refreshDio: transport,
    repeatWindow: repeat,
  );
  addTearDown(client.dispose);
  return client;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SecureTokenStore.debugResetProcessBarrier();
  });

  for (final downtime in [
    const Duration(minutes: 1),
    const Duration(hours: 1),
    const Duration(hours: 24),
  ]) {
    test('pre-send failure permits a fresh rotation after $downtime', () async {
      var now = DateTime.utc(2026, 12, 10);
      final store = MemoryTokenStore();
      await store.writeRecord(
        TokenRecord(
          refreshToken: 'old',
          refreshExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      final http = _OfflineHttpClient();
      final transport = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
        ..httpClientAdapter = IOHttpClientAdapter(createHttpClient: () => http);
      final client = ApiClient(
        tokenStore: store,
        coordinator: SessionCoordinator(),
        refreshDio: transport,
        repeatWindow: Duration.zero,
        now: () => now,
      );
      addTearDown(client.dispose);
      expect(
        (await client.restoreAccessToken()).status,
        RefreshStatus.temporary,
      );
      expect(http.opens, 1);
      expect((await store.readRecord())!.pendingSince, isNull);
      expect(await store.readRefreshToken(), 'old');

      now = now.add(downtime);
      final online = _Adapter((_, _) => _response(200, _body));
      transport.httpClientAdapter = online;
      expect((await client.restoreAccessToken()).isSuccess, isTrue);
      expect(online.requests, hasLength(1));
      expect(await store.readRefreshToken(), 'refresh-new');
    });
  }

  test('pre-send failure restores the earlier uncertain attempt', () async {
    final now = DateTime.utc(2026, 12, 10);
    final since = now.subtract(const Duration(seconds: 15));
    final store = MemoryTokenStore();
    await store.writeRecord(
      TokenRecord(refreshToken: 'old', pendingSince: since),
    );
    final http = _OfflineHttpClient();
    final transport = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..httpClientAdapter = IOHttpClientAdapter(createHttpClient: () => http);
    final client = ApiClient(
      tokenStore: store,
      coordinator: SessionCoordinator(),
      refreshDio: transport,
      repeatWindow: const Duration(minutes: 1),
      now: () => now,
    );
    addTearDown(client.dispose);
    expect((await client.refreshAccessToken()).status, RefreshStatus.temporary);
    final journal = (await store.readRecord())!;
    expect(journal.pendingSince, since);
    expect(journal.recoveryAttempted, isFalse);
    expect(http.opens, 1);
  });

  test(
    'an ambiguous connection error preserves the journal and defers retry',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final adapter = _Adapter((request, call) {
        if (call == 1) {
          throw DioException.connectionError(
            requestOptions: request,
            reason: 'synthetic disconnect',
            error: const HttpException('response interrupted'),
          );
        }
        return _response(200, _body);
      });
      final client = _client(store, adapter);
      expect(
        (await client.refreshAccessToken()).status,
        RefreshStatus.temporary,
      );
      expect(adapter.requests, hasLength(1));
      expect((await store.readRecord())!.pendingSince, isNotNull);
      expect((await store.readRecord())!.recoveryAttempted, isFalse);
      expect((await client.refreshAccessToken()).isSuccess, isTrue);
      expect(adapter.requests, hasLength(2));
    },
  );

  for (final status in [502, 503, 504]) {
    test(
      'gateway $status leaves an uncertain journal after connectivity returns',
      () async {
        final store = MemoryTokenStore();
        await store.writeRefreshToken('old');
        final adapter = _Adapter(
          (_, call) =>
              call == 1 ? _response(status, {}) : _response(200, _body),
        );
        final client = _client(store, adapter, repeat: Duration.zero);
        expect(
          (await client.refreshAccessToken()).status,
          RefreshStatus.recoveryRequired,
        );
        expect(
          (await client.restoreAccessToken()).status,
          RefreshStatus.recoveryRequired,
        );
        expect(adapter.requests, hasLength(1));
        expect((await store.readRecord())!.pendingSince, isNotNull);
      },
    );
  }

  test(
    'contractual 503 on recovery retains the preceding pending journal',
    () async {
      final store = MemoryTokenStore();
      final since = DateTime.now().toUtc();
      await store.writeRecord(
        TokenRecord(refreshToken: 'old', pendingSince: since),
      );
      final adapter = _Adapter(
        (_, _) => _response(503, {
          'details': {'code': 'mobile_signin_unavailable'},
        }),
      );
      final client = _client(store, adapter);
      expect(
        (await client.refreshAccessToken()).status,
        RefreshStatus.temporary,
      );
      final journal = (await store.readRecord())!;
      expect(journal.pendingSince, since);
      expect(journal.recoveryAttempted, isTrue);
      expect(adapter.requests, hasLength(1));
    },
  );

  test('uncoded refresh 401 retains the rotation journal', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final coordinator = SessionCoordinator();
    addTearDown(coordinator.dispose);
    final events = <SessionExpiredEvent>[];
    addTearDown(coordinator.expiredSessions.listen(events.add).cancel);
    final client = _client(
      store,
      _Adapter((_, _) => _response(401, {})),
      coordinator: coordinator,
      repeat: Duration.zero,
    );
    expect(
      (await client.refreshAccessToken()).status,
      RefreshStatus.unconfirmedUnauthorized,
    );
    expect(await store.readRefreshToken(), 'old');
    expect((await store.readRecord())!.pendingSince, isNotNull);
    expect(events, isEmpty);
  });

  test(
    'terminal refusal for an old refresh adopts the newer stored pair',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final events = <SessionExpiredEvent>[];
      addTearDown(coordinator.expiredSessions.listen(events.add).cancel);
      final started = Completer<void>();
      final reply = Completer<ResponseBody>();
      final adapter = _Adapter((_, _) {
        started.complete();
        return reply.future;
      });
      final client = _client(store, adapter, coordinator: coordinator);
      final refreshing = client.refreshAccessToken();
      await started.future;
      await store.writeRecord(TokenRecord.fromResponse(_body).atVersion(2));
      reply.complete(
        _response(401, {
          'details': {'code': 'refresh_invalid'},
        }),
      );
      expect((await refreshing).isSuccess, isTrue);
      expect(await store.readRefreshToken(), 'refresh-new');
      expect(events, isEmpty);
    },
  );

  test(
    'protected 401 uses a newer stored pair without another rotation',
    () async {
      final store = MemoryTokenStore();
      final client = _client(
        store,
        _Adapter((_, _) => throw StateError('unexpected refresh')),
      );
      final old = TokenRecord(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
        accessExpiresAt: DateTime.utc(2099),
        refreshExpiresAt: DateTime.utc(2099),
      );
      await store.writeRecord(old);
      expect((await client.restoreAccessToken()).isSuccess, isTrue);
      final adapter = _Adapter((request, call) async {
        if (call == 1) {
          await store.writeRecord(TokenRecord.fromResponse(_body).atVersion(1));
          return _response(401, {});
        }
        return _response(200, {});
      });
      client.dio.httpClientAdapter = adapter;
      await client.dio.get<void>(
        '/protected',
        options: protectedSessionOptions,
      );
      expect(adapter.requests.map((r) => r.headers['Authorization']), [
        'Bearer old-access',
        'Bearer access-new',
      ]);
      expect(await store.readRefreshToken(), 'refresh-new');
    },
  );

  test('malformed response types differ from a storage read failure', () async {
    final store = _FailingStore();
    await store.writeRefreshToken('old');
    final adapter = _Adapter(
      (_, _) => _response(200, {
        'success': true,
        'data': {'refreshToken': 'next', 'accessToken': 123},
      }),
    );
    final client = _client(store, adapter, repeat: Duration.zero);
    expect(
      (await client.refreshAccessToken()).status,
      RefreshStatus.invalidResponse,
    );
    expect((await store.readRecord())!.pendingSince, isNotNull);
    store.failRead = true;
    expect(
      (await client.restoreAccessToken()).status,
      RefreshStatus.storageFailure,
    );
    expect(adapter.requests, hasLength(1));
  });

  test('disposing before dispatch releases the flight without poisoning the journal', () async {
    final store = _JournalGateStore();
    await store.writeRefreshToken('old');
    final coordinator = SessionCoordinator();
    addTearDown(coordinator.dispose);
    final adapter = _Adapter((_, _) => _response(200, _body));
    final owner = _client(store, adapter, coordinator: coordinator);
    final beforeDispose = owner.refreshAccessToken();
    await store.journaling.future;
    owner.dispose();
    final replacement = _client(store, adapter, coordinator: coordinator);
    final joined = replacement.refreshAccessToken();
    store.finishWrite.complete();
    expect((await beforeDispose).status, RefreshStatus.stale);
    expect((await joined).status, RefreshStatus.stale);
    expect(adapter.requests, isEmpty);
    expect((await store.readRecord())!.pendingSince, isNull);
    expect((await replacement.refreshAccessToken()).isSuccess, isTrue);
    expect(adapter.requests, hasLength(1));
  });

  test('profile photo is serialized again after a protected 401', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old-refresh');
    final refresh = _RefreshContractAdapter();
    final client = _client(store, refresh, coordinator: SessionCoordinator());
    client.setAccessToken('access-old');
    final uploads = _MultipartAdapter(
      (_, call) => _response(call == 1 ? 401 : 200, const {}),
    );
    client.dio.httpClientAdapter = uploads;
    final bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0x41, 0x42]);

    await ApiProfilePhotoRepository(client.dio).upload(
      ProfilePhotoFile(
        bytes: bytes,
        fileName: 'avatar.jpg',
        mimeType: 'image/jpeg',
      ),
    );

    expect(refresh.requests, hasLength(1));
    expect(
      uploads.requests.map((request) => request.headers['Authorization']),
      ['Bearer access-old', 'Bearer access-new'],
    );
    expect(uploads.bodies, hasLength(2));
    expect(uploads.bodies.last, uploads.bodies.first);
    final body = latin1.decode(uploads.bodies.last);
    expect(body, contains('name="file"; filename="avatar.jpg"'));
    expect(body, contains('content-type: image/jpeg'));
    expect(body, contains('\r\n\r\n${latin1.decode(bytes)}\r\n'));
  });

  test(
    'check-in refreshes the session after 401 without replaying the POST',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final refresh = _RefreshContractAdapter();
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final client = _client(store, refresh, coordinator: coordinator)
        ..setAccessToken('access-old');
      final checkins = _Adapter((_, _) => _response(401, const {}));
      client.dio.httpClientAdapter = checkins;
      final repository = ApiScheduleRepository(
        client.dio,
        deviceIdentity: MemoryDeviceIdentityService(),
        deviceInfo: const AttendanceDeviceInfo(),
      );

      await expectLater(
        repository.checkinWithPin(sessionIdEnc: 'session', code: '0123'),
        throwsA(
          isA<AttendanceFailure>()
              .having((failure) => failure.statusCode, 'status', 401)
              .having(
                (failure) => failure.authorizationRefreshed,
                'refresh success',
                true,
              )
              .having(
                (failure) => failure.isRetryableCheckin,
                'explicit retry',
                true,
              )
              .having(
                (failure) => failure.mayHaveCommitted,
                'uncertainty',
                false,
              ),
        ),
      );
      expect(refresh.requests, hasLength(1));
      expect(checkins.requests, hasLength(1));
      expect(await store.readRefreshToken(), 'refresh-new');
      final retry = _Adapter(
        (_, _) => _response(200, {
          'success': true,
          'data': {
            'status': 0,
            'verdict': 'present',
            'previousStatus': null,
            'askLocation': false,
          },
        }),
      );
      client.dio.httpClientAdapter = retry;
      final result = await repository.checkinWithPin(
        sessionIdEnc: 'session',
        code: '0123',
      );
      expect(result.verdict, CheckinVerdict.present);
      expect(
        retry.requests.single.headers['Authorization'],
        'Bearer access-new',
      );
      expect(refresh.requests, hasLength(1));
    },
  );

  test(
    'check-in keeps the refresh 429 instead of returning the original 401',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final refresh = _Adapter(
        (_, _) => ResponseBody.fromString(
          '{"details":{"code":"too_many_attempts"}}',
          429,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'retry-after': ['45'],
          },
        ),
      );
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final client = _client(store, refresh, coordinator: coordinator)
        ..setAccessToken('access-old');
      final checkins = _Adapter((_, _) => _response(401, const {}));
      client.dio.httpClientAdapter = checkins;
      final repository = ApiScheduleRepository(
        client.dio,
        deviceIdentity: MemoryDeviceIdentityService(),
        deviceInfo: const AttendanceDeviceInfo(),
      );

      await expectLater(
        repository.checkinWithPin(sessionIdEnc: 'lesson', code: '0123'),
        throwsA(
          isA<AttendanceFailure>()
              .having((error) => error.statusCode, 'status', 429)
              .having((error) => error.retryAt, 'Retry-After', isNotNull)
              .having((error) => error.mayHaveCommitted, 'uncertainty', false),
        ),
      );
      expect(refresh.requests, hasLength(1));
      expect(checkins.requests, hasLength(1));
    },
  );

  test(
    'check-in connection failure before send is not an uncertain POST',
    () async {
      final offline = _OfflineHttpClient();
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
        ..httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () => offline,
        );
      addTearDown(dio.close);
      final repository = ApiScheduleRepository(
        dio,
        deviceIdentity: MemoryDeviceIdentityService(),
        deviceInfo: const AttendanceDeviceInfo(),
      );

      await expectLater(
        repository.checkinWithPin(sessionIdEnc: 'lesson', code: '0123'),
        throwsA(
          isA<AttendanceFailure>()
              .having(
                (error) => error.isRetryableCheckin,
                'explicit retry',
                true,
              )
              .having((error) => error.mayHaveCommitted, 'uncertainty', false),
        ),
      );
      expect(offline.opens, 1);
      final retry = _Adapter(
        (_, _) => _response(200, {
          'success': true,
          'data': {
            'status': 0,
            'verdict': 'present',
            'previousStatus': null,
            'askLocation': false,
          },
        }),
      );
      dio.httpClientAdapter = retry;
      expect(
        (await repository.checkinWithPin(
          sessionIdEnc: 'lesson',
          code: '0123',
        )).verdict,
        CheckinVerdict.present,
      );
      expect(retry.requests, hasLength(1));
    },
  );

  for (final (uploadStatus, refreshStatus, expectedCalls, failure) in [
    (200, 200, 1, null),
    (403, 200, 1, ProfilePhotoFailureType.forbidden),
    (401, 401, 1, ProfilePhotoFailureType.unauthorized),
    (401, 200, 2, ProfilePhotoFailureType.unauthorized),
  ]) {
    test('photo upload $uploadStatus with refresh $refreshStatus', () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final refresh = _Adapter((_, _) => _response(refreshStatus, _body));
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final client = _client(store, refresh, coordinator: coordinator)
        ..setAccessToken('access-old');
      final uploads = _MultipartAdapter((_, _) => _response(uploadStatus, {}));
      client.dio.httpClientAdapter = uploads;

      final operation = ApiProfilePhotoRepository(client.dio).upload(_photo());
      if (failure == null) {
        await operation;
      } else {
        await expectLater(
          operation,
          throwsA(
            isA<ProfilePhotoFailure>().having(
              (error) => error.type,
              'type',
              failure,
            ),
          ),
        );
      }
      expect(uploads.bodies, hasLength(expectedCalls));
      expect(refresh.requests, hasLength(uploadStatus == 401 ? 1 : 0));
    });
  }

  test(
    'parallel photo uploads share refresh and serialize independent bodies',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final refresh = _RefreshContractAdapter();
      final client = _client(store, refresh, coordinator: coordinator)
        ..setAccessToken('access-old');
      final uploads = _MultipartAdapter(
        (request, _) => _response(
          request.headers['Authorization'] == 'Bearer access-old' ? 401 : 200,
          {},
        ),
      );
      client.dio.httpClientAdapter = uploads;
      final repository = ApiProfilePhotoRepository(client.dio);

      await Future.wait([
        repository.upload(_photo()),
        repository.upload(_photo()),
      ]);

      expect(refresh.requests, hasLength(1));
      expect(uploads.bodies, hasLength(4));
      for (final request in uploads.requests.where(
        (request) => request.headers['Authorization'] == 'Bearer access-new',
      )) {
        final index = uploads.requests.indexOf(request);
        expect(
          uploads.bodies.take(index).map(latin1.decode),
          contains(latin1.decode(uploads.bodies[index])),
        );
      }
    },
  );

  for (final (duringRetry, switchAccount, scenario) in [
    (false, false, 'logout during refresh'),
    (true, false, 'logout during retry'),
    (true, true, 'account switch during retry'),
  ]) {
    test('$scenario fences the previous photo upload', () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old-refresh');
      final coordinator = SessionCoordinator();
      addTearDown(coordinator.dispose);
      final started = Completer<void>();
      final release = Completer<ResponseBody>();
      Future<ResponseBody> delayed() {
        started.complete();
        return release.future;
      }

      final refresh = _Adapter(
        (_, _) => duringRetry ? _response(200, _body) : delayed(),
      );
      final client = _client(store, refresh, coordinator: coordinator)
        ..setAccessToken('access-old');
      final uploads = _MultipartAdapter(
        (_, call) => call == 1 ? _response(401, {}) : delayed(),
      );
      client.dio.httpClientAdapter = uploads;
      final assertion = expectLater(
        ApiProfilePhotoRepository(client.dio).upload(_photo()),
        throwsA(isA<ProfilePhotoFailure>()),
      );

      await started.future;
      await client.clearSession();
      if (switchAccount) {
        await store.beginSession(
          const TokenRecord(
            refreshToken: 'other-account-refresh',
            accessToken: 'other-account-access',
          ),
        );
      }
      release.complete(_response(200, duringRetry ? {} : _body));
      await assertion;

      expect(uploads.bodies, hasLength(duringRetry ? 2 : 1));
      expect(
        (await store.readRecord())?.refreshToken,
        switchAccount ? 'other-account-refresh' : null,
      );
    });
  }

  for (final cancel in [false, true]) {
    test(
      'multipart ${cancel ? 'cancellation' : 'timeout'} does not trigger replay',
      () async {
        final store = MemoryTokenStore();
        await store.writeRefreshToken('old-refresh');
        final coordinator = SessionCoordinator();
        addTearDown(coordinator.dispose);
        final refresh = _RefreshContractAdapter();
        final client = _client(store, refresh, coordinator: coordinator)
          ..setAccessToken('access-old');
        final token = CancelToken();
        final uploads = _MultipartAdapter((request, _) {
          if (cancel) token.cancel();
          throw DioException(
            requestOptions: request,
            type: cancel
                ? DioExceptionType.cancel
                : DioExceptionType.receiveTimeout,
          );
        });
        client.dio.httpClientAdapter = uploads;
        await expectLater(
          client.dio.post<void>(
            '/upload',
            data: FormData.fromMap({'field': 'value'}),
            cancelToken: token,
            options: protectedSessionOptions,
          ),
          throwsA(isA<DioException>()),
        );
        expect(uploads.bodies, hasLength(1));
        expect(refresh.requests, isEmpty);
      },
    );
  }

  test('refresh sends POST to the mobile endpoint with a JSON body', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old-refresh');
    final adapter = _RefreshContractAdapter();
    final client = _client(store, adapter);

    expect((await client.refreshAccessToken()).isSuccess, isTrue);

    expect(adapter.requests, hasLength(1));
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/auth/mobile/refresh');
    expect(request.uri.query, isEmpty);
    expect(request.contentType, Headers.jsonContentType);
    expect(adapter.jsonBody, isNotNull);
    expect(jsonDecode(adapter.jsonBody!), {'refreshToken': 'old-refresh'});
  });

  test('a new generation never joins a previous refresh flight', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final coordinator = SessionCoordinator();
    final gate = Completer<ResponseBody>();
    final started = Completer<void>();
    final old = _client(
      store,
      _Adapter((_, _) {
        started.complete();
        return gate.future;
      }),
      coordinator: coordinator,
    );
    final pending = old.refreshAccessToken();
    await started.future;
    coordinator.advance(0);
    expect(ApiClient.debugRetainedEntries(coordinator, generation: 0), 0);
    final adapter = _Adapter((_, _) => _response(200, _body));
    final next = _client(store, adapter, coordinator: coordinator);
    await next.acceptTokens(
      accessToken: 'login-access',
      refreshToken: 'login-refresh',
    );
    expect(
      (await next.refreshAccessToken().timeout(const Duration(seconds: 2)))
          .isSuccess,
      isTrue,
    );
    expect(adapter.requests, hasLength(1));
    gate.complete(_response(200, _body));
    expect((await pending).status, RefreshStatus.stale);
    expect(ApiClient.debugRetainedEntries(coordinator, generation: 0), 0);
  });

  test('distinct coordinators do not share a refresh flight', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final gate = Completer<ResponseBody>();
    final started = Completer<void>();
    final a = _client(
      store,
      _Adapter((_, _) {
        started.complete();
        return gate.future;
      }),
      coordinator: SessionCoordinator(),
    );
    final pending = a.refreshAccessToken();
    await started.future;
    final adapter = _Adapter((_, _) => _response(200, _body));
    final b = _client(store, adapter, coordinator: SessionCoordinator());
    expect(
      (await b.refreshAccessToken().timeout(const Duration(seconds: 2)))
          .isSuccess,
      isTrue,
    );
    expect(adapter.requests, hasLength(1));
    gate.complete(_response(200, _body));
    await pending;
  });

  test(
    'late protected 401 reuses the updated access without rotating again',
    () async {
      final store = MemoryTokenStore();
      final coordinator = SessionCoordinator();
      final refresh = _Adapter((_, _) => _response(200, _body));
      final client = _client(store, refresh, coordinator: coordinator);
      final peer = _client(store, refresh, coordinator: coordinator);
      await client.acceptTokens(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
      );
      final late = Completer<ResponseBody>();
      final started = Completer<void>();
      final business = _Adapter((request, _) {
        if (request.path == '/late' &&
            request.headers['Authorization'] == 'Bearer old-access') {
          started.complete();
          return late.future;
        }
        return _response(
          request.headers['Authorization'] == 'Bearer old-access' ? 401 : 200,
          {},
        );
      });
      client.dio.httpClientAdapter = business;
      peer.dio.httpClientAdapter = business;
      final first = client.dio.get<void>(
        '/late',
        options: protectedSessionOptions,
      );
      await started.future;
      await peer.dio.get<void>('/fast', options: protectedSessionOptions);
      late.complete(_response(401, {}));
      await first;
      expect(refresh.requests, hasLength(1));
      expect(business.requests, hasLength(4));
      expect(
        business.requests.last.headers['Authorization'],
        'Bearer access-new',
      );
    },
  );

  test(
    'late 401 of an already-retried old token does not end the renewed session',
    () async {
      final store = MemoryTokenStore();
      final coordinator = SessionCoordinator();
      final events = <SessionExpiredEvent>[];
      final subscription = coordinator.expiredSessions.listen(events.add);
      addTearDown(subscription.cancel);
      final refresh = _Adapter(
        (_, call) => _response(200, {
          'success': true,
          'data': {
            ...(_body['data'] as Map),
            'accessToken': 'access-$call',
            'refreshToken': 'refresh-$call',
          },
        }),
      );
      final client = _client(store, refresh, coordinator: coordinator);
      await client.acceptTokens(accessToken: 'old', refreshToken: 'old');
      final gate = Completer<ResponseBody>();
      final started = Completer<void>();
      client.dio.httpClientAdapter = _Adapter((_, call) {
        if (call == 1) return _response(401, {});
        started.complete();
        return gate.future;
      });
      final request = client.dio.get<void>(
        '/protected',
        options: protectedSessionOptions,
      );
      final failure = expectLater(
        request,
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      await started.future;
      expect((await client.refreshAccessToken()).isSuccess, isTrue);
      gate.complete(_response(401, {}));
      await failure;
      expect(refresh.requests, hasLength(2));
      expect(events, isEmpty);
      expect(await store.readRefreshToken(), 'refresh-2');
    },
  );

  test(
    'failed tombstone and deletion cannot restore a session after restart',
    () async {
      final storage = _FaultySecureStorage();
      final store = SecureTokenStore(storage: storage);
      await store.beginSession(TokenRecord.fromResponse(_body));
      storage.failTombstone = true;
      storage.failDelete = true;
      await store.clearRefreshToken();
      expect(storage.values['uts.mobile.tokens.v2'], contains('refresh-new'));
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'uts.mobile.local_logout.v1',
        ),
        isTrue,
      );
      SecureTokenStore.debugResetProcessBarrier();
      final restarted = SecureTokenStore(storage: storage);
      expect(await restarted.readRecord(), isNull);
      await expectLater(
        restarted.writeRecord(TokenRecord.fromResponse(_body)),
        throwsStateError,
      );
      storage.failDelete = false;
      await restarted.beginSession(TokenRecord.fromResponse(_body));
      expect((await restarted.readRecord())!.refreshToken, 'refresh-new');
    },
  );

  test(
    'failed logout marker falls back to deleting both secure formats',
    () async {
      final storage = _FaultySecureStorage();
      final store = SecureTokenStore(storage: storage);
      await store.beginSession(TokenRecord.fromResponse(_body));
      storage.values['uts.mobile.refresh_token.v1'] = 'legacy';
      storage.failTombstone = true;
      final unavailablePreferences = SecureTokenStore(
        storage: storage,
        preferences: () => Future.error(StateError('preferences unavailable')),
      );
      await unavailablePreferences.clearRefreshToken();
      expect(storage.values, isEmpty);
      SecureTokenStore.debugResetProcessBarrier();
      expect(await store.readRecord(), isNull);
    },
  );

  test('failure of both durable logout barriers is reported and blocks this process', () async {
    final storage = _FaultySecureStorage();
    final store = SecureTokenStore(storage: storage);
    await store.beginSession(TokenRecord.fromResponse(_body));
    storage.failTombstone = true;
    storage.failDelete = true;
    final failing = SecureTokenStore(
      storage: storage,
      preferences: () => Future.error(StateError('preferences unavailable')),
    );
    await expectLater(failing.clearRefreshToken(), throwsStateError);
    expect(await SecureTokenStore(storage: storage).readRecord(), isNull);
  });

  test('repeat deadline bounds connect and the entire network call', () async {
    final store = MemoryTokenStore();
    await store.writeRecord(
      TokenRecord(refreshToken: 'old', pendingSince: DateTime.now().toUtc()),
    );
    final never = Completer<ResponseBody>();
    final adapter = _Adapter((_, _) => never.future);
    final watch = Stopwatch()..start();
    final result = await _client(
      store,
      adapter,
      repeat: const Duration(milliseconds: 2400),
    ).refreshAccessToken();
    expect(result.status, RefreshStatus.recoveryRequired);
    expect(adapter.requests, hasLength(1));
    final request = adapter.requests.single;
    expect(request.connectTimeout!.inMilliseconds, lessThanOrEqualTo(400));
    expect(request.sendTimeout, request.connectTimeout);
    expect(request.receiveTimeout, request.connectTimeout);
    expect(request.cancelToken!.isCancelled, isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    never.complete(_response(200, _body));
    await Future<void>.delayed(Duration.zero);
    expect(await store.readRefreshToken(), 'old');
  });

  test(
    'journal I/O consuming the repeat budget prevents network dispatch',
    () async {
      final store = _FailingStore();
      await store.writeRecord(
        TokenRecord(refreshToken: 'old', pendingSince: DateTime.now().toUtc()),
      );
      store.journalDelay = const Duration(milliseconds: 350);
      final adapter = _Adapter((_, _) => _response(200, _body));
      expect(
        (await _client(
          store,
          adapter,
          repeat: const Duration(milliseconds: 2250),
        ).refreshAccessToken()).status,
        RefreshStatus.recoveryRequired,
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test(
    'static caches are evicted on generation advance and last-client disposal',
    () async {
      final store = _FailingStore();
      final coordinator = SessionCoordinator();
      await store.writeRefreshToken('old');
      store.failCommit = true;
      final a = _client(
        store,
        _Adapter((_, _) => _response(200, _body)),
        coordinator: coordinator,
      );
      expect(
        (await a.refreshAccessToken()).status,
        RefreshStatus.storageFailure,
      );
      expect(ApiClient.debugRetainedEntries(coordinator), 1);
      coordinator.advance(0);
      expect(ApiClient.debugRetainedEntries(coordinator), 0);
      store.failCommit = false;
      final b = _client(
        store,
        _Adapter((_, _) => _response(200, _body)),
        coordinator: coordinator,
      );
      await b.acceptTokens(accessToken: 'new', refreshToken: 'new');
      final c = _client(
        store,
        _Adapter((_, _) => _response(200, _body)),
        coordinator: coordinator,
      );
      b.dispose();
      expect(ApiClient.debugRetainedEntries(coordinator), 1);
      c.dispose();
      expect(ApiClient.debugRetainedEntries(coordinator), 0);
      a.dispose();
      expect(ApiClient.debugRetainedEntries(coordinator), 0);
    },
  );

  test(
    'ordinary protected request uses memory without platform storage',
    () async {
      final store = _FailingStore();
      final client = _client(
        store,
        _Adapter((_, _) => throw StateError('unexpected refresh')),
      );
      await client.acceptTokens(
        accessToken: 'memory-access',
        refreshToken: 'refresh',
      );
      store.failRead = true;
      final business = _Adapter(
        (_, _) => _response(200, {'success': true, 'data': null}),
      );
      client.dio.httpClientAdapter = business;
      await client.dio.get<void>(
        '/protected',
        options: protectedSessionOptions,
      );
      expect(
        business.requests.single.headers['Authorization'],
        'Bearer memory-access',
      );
    },
  );

  test(
    'startup recovers pending rotation before its still-valid access expires',
    () async {
      final store = MemoryTokenStore();
      await store.writeRecord(
        TokenRecord.fromResponse(_body).pending(DateTime.now().toUtc()),
      );
      final adapter = _Adapter((_, _) => _response(200, _body));
      expect(
        (await _client(store, adapter).restoreAccessToken()).isSuccess,
        isTrue,
      );
      expect(adapter.requests, hasLength(1));
      expect((await store.readRecord())!.pendingSince, isNull);
    },
  );

  test('single-flight spans clients and both adopt the saved pair', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final gate = Completer<ResponseBody>();
    final adapter = _Adapter((_, _) => gate.future);
    final a = _client(store, adapter);
    final b = _client(store, adapter);
    final first = a.refreshAccessToken();
    final second = b.refreshAccessToken();
    await Future<void>.delayed(Duration.zero);
    gate.complete(_response(200, _body));
    expect((await first).isSuccess, isTrue);
    expect((await second).isSuccess, isTrue);
    expect(adapter.requests, hasLength(1));
    expect(a.hasAccessToken && b.hasAccessToken, isTrue);
  });

  test(
    'lost response repeats the identical token once within verified window',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final adapter = _Adapter((request, call) {
        if (call == 1) {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          );
        }
        return _response(200, _body);
      });
      expect(
        (await _client(store, adapter).refreshAccessToken()).isSuccess,
        isTrue,
      );
      expect(adapter.requests, hasLength(2));
      expect(
        adapter.requests.map((r) => r.data),
        everyElement({'refreshToken': 'old'}),
      );
    },
  );

  test(
    'unknown window preserves journal across restart and never blindly replays',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final adapter = _Adapter(
        (r, _) => throw DioException(
          requestOptions: r,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      final first = _client(store, adapter, repeat: Duration.zero);
      expect(
        (await first.refreshAccessToken()).status,
        RefreshStatus.recoveryRequired,
      );
      expect(
        (await _client(
          store,
          adapter,
          repeat: Duration.zero,
        ).refreshAccessToken()).status,
        RefreshStatus.recoveryRequired,
      );
      expect(adapter.requests, hasLength(1));
      expect(await store.readRefreshToken(), 'old');
    },
  );

  test('startup recovers a pending attempt only inside its deadline', () async {
    final store = MemoryTokenStore();
    await store.writeRecord(
      TokenRecord(refreshToken: 'old', pendingSince: DateTime.now().toUtc()),
    );
    final adapter = _Adapter((_, _) => _response(200, _body));
    expect(
      (await _client(store, adapter).restoreAccessToken()).isSuccess,
      isTrue,
    );
    expect(adapter.requests, hasLength(1));
    await store.writeRecord(
      TokenRecord(
        refreshToken: 'older',
        pendingSince: DateTime.now().toUtc().subtract(
          const Duration(minutes: 2),
        ),
      ),
    );
    expect(
      (await _client(store, adapter).refreshAccessToken()).status,
      RefreshStatus.recoveryRequired,
    );
    expect(adapter.requests, hasLength(1));
  });

  test('failed journal write sends no refresh', () async {
    final store = _FailingStore();
    await store.writeRefreshToken('old');
    store.failJournal = true;
    final adapter = _Adapter((_, _) => _response(200, _body));
    expect(
      (await _client(store, adapter).refreshAccessToken()).status,
      RefreshStatus.storageFailure,
    );
    expect(adapter.requests, isEmpty);
    expect(await store.readRefreshToken(), 'old');
  });

  test(
    'failed rotation commit is retried from memory without another HTTP',
    () async {
      final store = _FailingStore();
      await store.writeRefreshToken('old');
      store.failCommit = true;
      final adapter = _Adapter((_, _) => _response(200, _body));
      final client = _client(store, adapter);
      expect(
        (await client.refreshAccessToken()).status,
        RefreshStatus.storageFailure,
      );
      store.failCommit = false;
      expect(
        (await _client(store, adapter).refreshAccessToken()).isSuccess,
        isTrue,
      );
      expect(adapter.requests, hasLength(1));
      expect(await store.readRefreshToken(), 'refresh-new');
    },
  );

  test('409 rereads newest pair and never overwrites it', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final adapter = _Adapter((_, _) async {
      await store.writeRecord(TokenRecord.fromResponse(_body).atVersion(2));
      return _response(409, {
        'details': {'code': 'refresh_superseded'},
      });
    });
    expect(
      (await _client(store, adapter).refreshAccessToken()).isSuccess,
      isTrue,
    );
    expect((await store.readRecord())!.version, 2);
    expect(adapter.requests, hasLength(1));
  });

  test(
    '409 without newest token preserves session and does not loop',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final adapter = _Adapter(
        (_, _) => _response(409, {
          'details': {'code': 'refresh_superseded'},
        }),
      );
      expect(
        (await _client(store, adapter).refreshAccessToken()).status,
        RefreshStatus.superseded,
      );
      expect(await store.readRefreshToken(), 'old');
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    '429, 500 and 503 preserve credentials and emit no expiration',
    () async {
      for (final status in [429, 500, 503]) {
        final store = MemoryTokenStore();
        await store.writeRefreshToken('old');
        final coordinator = SessionCoordinator();
        final events = <SessionExpiredEvent>[];
        final subscription = coordinator.expiredSessions.listen(events.add);
        final adapter = _Adapter(
          (_, _) => _response(status, {
            'details': {'code': 'error'},
          }),
        );
        await _client(
          store,
          adapter,
          coordinator: coordinator,
          repeat: Duration.zero,
        ).refreshAccessToken();
        expect(await store.readRefreshToken(), 'old');
        expect(events, isEmpty);
        await subscription.cancel();
        await coordinator.dispose();
      }
    },
  );

  test('startup uses valid saved access without refreshing', () async {
    final store = MemoryTokenStore();
    await store.writeRecord(TokenRecord.fromResponse(_body));
    final adapter = _Adapter((_, _) => throw StateError('unexpected HTTP'));
    expect(
      (await _client(store, adapter).restoreAccessToken()).isSuccess,
      isTrue,
    );
    expect(adapter.requests, isEmpty);
  });

  test('only explicit session_ended expires after protected 401', () async {
    for (final explicit in [true, false]) {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final coordinator = SessionCoordinator();
      final events = <SessionExpiredEvent>[];
      final sub = coordinator.expiredSessions.listen(events.add);
      final refresh = _Adapter((_, _) => _response(200, _body));
      final client = _client(store, refresh, coordinator: coordinator);
      client.dio.httpClientAdapter = _Adapter(
        (_, _) => _response(
          401,
          explicit
              ? {
                  'details': {'code': 'session_ended'},
                }
              : {},
        ),
      );
      try {
        await client.dio.get<void>(
          '/protected',
          options: protectedSessionOptions,
        );
      } catch (_) {}
      expect(events, hasLength(explicit ? 1 : 0));
      expect(await store.readRefreshToken(), explicit ? 'old' : 'refresh-new');
      expect(refresh.requests.length, explicit ? 0 : 1);
      await sub.cancel();
      await coordinator.dispose();
    }
  });

  test('429 cooldown prevents another refresh request', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final adapter = _Adapter(
      (_, _) => ResponseBody.fromString(
        jsonEncode({
          'details': {'code': 'too_many_attempts', 'retryAfter': 20},
        }),
        429,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          'retry-after': ['30'],
        },
      ),
    );
    final client = _client(store, adapter);
    expect((await client.refreshAccessToken()).status, RefreshStatus.temporary);
    expect((await client.refreshAccessToken()).status, RefreshStatus.temporary);
    expect(adapter.requests, hasLength(1));
    expect(await store.readRefreshToken(), 'old');
  });

  test(
    'repeated response loss is bounded even after restarting the client',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final adapter = _Adapter(
        (r, _) => throw DioException(
          requestOptions: r,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(
        (await _client(store, adapter).refreshAccessToken()).status,
        RefreshStatus.recoveryRequired,
      );
      expect(
        (await _client(store, adapter).refreshAccessToken()).status,
        RefreshStatus.recoveryRequired,
      );
      expect(adapter.requests, hasLength(2));
      expect((await store.readRecord())!.recoveryAttempted, isTrue);
    },
  );

  test(
    'late successful refresh cannot overwrite a newer stored rotation',
    () async {
      final store = MemoryTokenStore();
      await store.writeRefreshToken('old');
      final adapter = _Adapter((_, _) async {
        await store.writeRecord(
          const TokenRecord(
            refreshToken: 'newest-refresh',
            accessToken: 'newest-access',
            version: 9,
          ),
        );
        return _response(200, _body);
      });
      final result = await _client(store, adapter).refreshAccessToken();
      expect(result.tokens!.refreshToken, 'newest-refresh');
      expect((await store.readRecord())!.version, 9);
    },
  );

  test('late refresh after logout cannot overwrite a new login', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final coordinator = SessionCoordinator();
    final gate = Completer<ResponseBody>();
    final started = Completer<void>();
    final adapter = _Adapter((_, _) {
      started.complete();
      return gate.future;
    });
    final old = _client(store, adapter, coordinator: coordinator);
    final refresh = old.refreshAccessToken();
    await started.future;
    await old.clearSession();
    final next = _client(
      store,
      _Adapter((_, _) => throw StateError('unexpected HTTP')),
      coordinator: coordinator,
    );
    await next.acceptTokens(
      accessToken: 'login-access',
      refreshToken: 'login-refresh',
    );
    gate.complete(_response(200, _body));
    expect((await refresh).status, RefreshStatus.stale);
    expect(await store.readRefreshToken(), 'login-refresh');
  });

  test('409 may refresh the newest expired access once', () async {
    final store = MemoryTokenStore();
    await store.writeRefreshToken('old');
    final adapter = _Adapter((_, call) async {
      if (call == 1) {
        await store.writeRecord(
          TokenRecord(
            refreshToken: 'newest',
            version: 2,
            accessExpiresAt: DateTime.utc(2020),
            refreshExpiresAt: DateTime.utc(2099),
          ),
        );
        return _response(409, {
          'details': {'code': 'refresh_superseded'},
        });
      }
      return _response(200, _body);
    });
    expect(
      (await _client(store, adapter).refreshAccessToken()).isSuccess,
      isTrue,
    );
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.last.data, {'refreshToken': 'newest'});
  });

  test('expired refresh deadline never sends the expired credential', () async {
    final store = MemoryTokenStore();
    await store.writeRecord(
      TokenRecord(
        refreshToken: 'expired',
        refreshExpiresAt: DateTime.utc(2020),
      ),
    );
    final adapter = _Adapter((_, _) => throw StateError('unexpected HTTP'));
    expect(
      (await _client(store, adapter).restoreAccessToken()).status,
      RefreshStatus.expired,
    );
    expect(adapter.requests, isEmpty);
  });

  test('v1 migration and tombstone prevent legacy resurrection', () async {
    FlutterSecureStorage.setMockInitialValues({
      'uts.mobile.refresh_token.v1': 'legacy',
    });
    final store = SecureTokenStore();
    expect((await store.readRecord())!.refreshToken, 'legacy');
    final storage = const FlutterSecureStorage();
    expect(await storage.read(key: 'uts.mobile.tokens.v2'), isNotNull);
    expect(await storage.read(key: 'uts.mobile.refresh_token.v1'), isNull);
    await store.clearRefreshToken();
    await storage.write(key: 'uts.mobile.refresh_token.v1', value: 'leftover');
    expect(await store.readRecord(), isNull);
  });
}
