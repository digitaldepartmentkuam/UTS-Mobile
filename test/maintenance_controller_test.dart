import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/config/app_config_repository.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/maintenance_http.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/maintenance/application/maintenance_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/http.dart';

const _code = {
  'details': {'code': 'maintenance'},
};

JsonReply _config({
  required bool active,
  String? starts,
  String? ends,
  String? message,
  String serverTime = '2026-12-10T19:00:00Z',
}) => JsonReply(
  200,
  jsonEnvelope({
    'serverTime': serverTime,
    'campus': {'timeZone': 'Asia/Almaty', 'utcOffsetMinutes': 300},
    'maintenance': {
      'isActive': active,
      'startsAt': ?starts,
      'endsAt': ?ends,
      'message': ?message,
    },
    'apiAccess': {'open': false},
  }),
);

class _PendingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final _replies = <Completer<ResponseBody>>[];
  final _arrivals = <int, Completer<void>>{};

  Future<void> received(int index) => requests.length > index
      ? Future<void>.value()
      : _arrivals.putIfAbsent(index, Completer<void>.new).future;

  void reply(int index, JsonReply reply) => _replies[index].complete(
    jsonResponse(reply.status, reply.body, headers: reply.headers),
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final result = Completer<ResponseBody>();
    final index = requests.length;
    requests.add(options);
    _replies.add(result);
    _arrivals.remove(index)?.complete();
    return result.future;
  }

  @override
  void close({bool force = false}) {}
}

ProviderContainer _container({MaintenanceHttp? http}) {
  final container = ProviderContainer(
    overrides: [
      tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
      if (http != null) maintenanceHttpProvider.overrideWithValue(http),
    ],
  );
  addTearDown(container.dispose);
  if (http != null) addTearDown(http.dispose);
  return container;
}

void main() {
  // Config auth defaults and a 401 must never leak credentials or start rotation.
  test('config uses one public GET and decodes nullable fields', () async {
    final tokens = MemoryTokenStore();
    final coordinator = SessionCoordinator();
    addTearDown(coordinator.dispose);
    final refresh = JsonQueueAdapter([]);
    final client = ApiClient(
      tokenStore: tokens,
      coordinator: coordinator,
      refreshDio: Dio()..httpClientAdapter = refresh,
    );
    addTearDown(client.dispose);
    await client.acceptTokens(
      accessToken: 'local-access',
      refreshToken: 'local-refresh',
    );
    final adapter = JsonQueueAdapter([
      _config(active: false),
      _config(active: true, ends: '2026-12-10T20:00:00+00:00'),
      _config(active: false, starts: '2026-12-10T20:00:00Z', message: 'Update'),
      const JsonReply(401, {
        'details': {'code': 'refresh_invalid'},
      }),
    ]);
    client.dio
      ..httpClientAdapter = adapter
      ..options.headers.addAll({
        'Authorization': 'Bearer example',
        'Cookie': 'access=example',
      });
    final repository = AppConfigRepository(ApiHandler(client.dio));

    final open = await repository.fetch(CancelToken());
    expect(open.maintenance.isActive, isFalse);
    expect(open.maintenance.startsAt, isNull);
    expect(open.maintenance.endsAt, isNull);
    expect(open.maintenance.message, isNull);
    expect(open.campusTimeZone, 'Asia/Almaty');
    expect(open.campusOffsetMinutes, 300);
    final active = await repository.fetch(CancelToken());
    expect(active.maintenance.isActive, isTrue);
    expect(active.maintenance.endsAt, DateTime.utc(2026, 12, 10, 20));
    expect(active.maintenance.startsAt, isNull);
    final planned = await repository.fetch(CancelToken());
    expect(planned.maintenance.startsAt!.isAfter(planned.serverTime), isTrue);
    expect(planned.maintenance.message, 'Update');
    await expectLater(
      repository.fetch(CancelToken()),
      throwsA(isA<ApiTransportException>()),
    );
    expect(
      adapter.requests.map((r) => (r.method, r.path)),
      List.filled(4, ('GET', appConfigPath)),
    );
    for (final request in adapter.requests) {
      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('cookie')),
      );
    }
    expect(
      adapter.requests.every(
        (r) => r.extra[sessionPolicyExtraKey] == SessionRequestPolicy.public,
      ),
      isTrue,
    );
    expect(refresh.requests, isEmpty);
    expect(await tokens.readRefreshToken(), 'local-refresh');
    expect(coordinator.generation, 0);
  });

  // Broken config or connectivity must not publish an open or active confirmation.
  test(
    'missing or malformed maintenance and offline startup are unavailable',
    () async {
      final container = _container();
      final dio = container.read(dioProvider);
      final controller = container.read(maintenanceProvider.notifier);
      dio.httpClientAdapter = JsonQueueAdapter([
        JsonReply(
          200,
          jsonEnvelope({
            'maintenance': {'isActive': false},
          }),
        ),
        JsonReply(
          200,
          jsonEnvelope({
            'serverTime': '2026-12-10T19:00:00Z',
            'maintenance': {'isActive': 'false'},
          }),
        ),
        _config(active: false, starts: 'bad-time'),
      ]);
      expect(
        container.read(maintenanceProvider).phase,
        MaintenancePhase.unknown,
      );
      for (var i = 0; i < 3; i++) {
        await controller.check();
        expect(
          container.read(maintenanceProvider).phase,
          MaintenancePhase.unavailable,
        );
        expect(container.read(maintenanceProvider).isActive, isFalse);
      }
      dio.httpClientAdapter = OfflineJsonQueueAdapter([]);
      await controller.check();
      expect(
        container.read(maintenanceProvider).phase,
        MaintenancePhase.unavailable,
      );
      expect(container.read(maintenanceProvider).isActive, isFalse);
    },
  );

  // Only true maintenance errors may activate the gate, even on endpoints using
  // validateStatus to handle non-200 responses themselves.
  test('only 503 with the maintenance code activates', () async {
    final container = _container();
    container.read(maintenanceProvider.notifier);
    final dio = container.read(dioProvider)
      ..httpClientAdapter = JsonQueueAdapter([
        const JsonReply(503, {
          'errors': ['maintenance'],
        }),
        const JsonReply(503, {
          'details': {'code': 'mobile_signin_unavailable'},
        }),
        const JsonReply(403, {
          'details': {'code': 'not_for_app'},
        }),
        const JsonReply(502, _code),
        const JsonReply(504, _code),
        const JsonReply(429, _code),
        const JsonReply(503, _code),
      ]);
    for (var i = 0; i < 6; i++) {
      await expectLater(
        dio.get<Object?>('/api/feature'),
        throwsA(isA<DioException>()),
      );
      expect(container.read(maintenanceProvider).isActive, isFalse);
    }
    await dio.get<Object?>(
      '/api/public/document',
      options: Options(validateStatus: (_) => true),
    );
    expect(container.read(maintenanceProvider).isActive, isTrue);
  });

  // An in-flight config response can be older than a 503 from a different cache.
  // Old feature responses and cache residue must then be fenced after reopening.
  test('coalesces checks and ignores replies from before reopening', () async {
    var ticks = Duration.zero;
    final container = _container(http: MaintenanceHttp(elapsed: () => ticks));
    final adapter = _PendingAdapter();
    final dio = container.read(dioProvider)..httpClientAdapter = adapter;
    final controller = container.read(maintenanceProvider.notifier);
    var activations = 0;
    container.listen(maintenanceProvider.select((state) => state.isActive), (
      _,
      active,
    ) {
      if (active) activations++;
    });

    final first = controller.check();
    expect(controller.check(), same(first));
    await adapter.received(0);
    final firstRejection = expectLater(
      dio.get<Object?>('/api/first'),
      throwsA(isA<DioException>()),
    );
    final secondRejection = expectLater(
      dio.get<Object?>('/api/second'),
      throwsA(isA<DioException>()),
    );
    final lateRejection = expectLater(
      dio.get<Object?>('/api/late'),
      throwsA(isA<DioException>()),
    );
    await adapter.received(3);
    adapter.reply(1, const JsonReply(503, _code));
    adapter.reply(2, const JsonReply(503, _code));
    await Future.wait([firstRejection, secondRejection]);
    expect(activations, 1);
    adapter.reply(0, _config(active: false));
    await first;
    expect(container.read(maintenanceProvider).isActive, isTrue);
    final fresh = controller.check();
    await adapter.received(4);
    adapter.reply(4, _config(active: false));
    await fresh;
    expect(container.read(maintenanceProvider).phase, MaintenancePhase.open);

    ticks = const Duration(seconds: 20);
    adapter.reply(3, const JsonReply(503, _code));
    await lateRejection;
    expect(container.read(maintenanceProvider).isActive, isFalse);
    final next = expectLater(
      dio.get<Object?>('/api/first'),
      throwsA(isA<DioException>()),
    );
    await adapter.received(5);
    adapter.reply(5, const JsonReply(503, _code));
    await next;
    expect(activations, 2);
  });

  // Repeating an explicitly refused mutation too early must neither hit the
  // adapter nor replay the request automatically when availability changes.
  test(
    'operation respects Retry-After while app config remains available',
    () async {
      var ticks = Duration.zero;
      final container = _container(http: MaintenanceHttp(elapsed: () => ticks));
      final adapter = JsonQueueAdapter([
        const JsonReply(
          503,
          _code,
          headers: {
            'retry-after': ['20'],
          },
        ),
        _config(active: false),
        JsonReply(200, jsonEnvelope({})),
      ]);
      final dio = container.read(dioProvider)..httpClientAdapter = adapter;
      final controller = container.read(maintenanceProvider.notifier);
      Future<Object?> mutate() =>
          dio.post<Object?>('/api/mutate', data: {'change': 1});
      await expectLater(mutate(), throwsA(isA<DioException>()));
      expect(container.read(maintenanceProvider).isActive, isTrue);
      await controller.check();
      expect(container.read(maintenanceProvider).isActive, isFalse);
      ticks = const Duration(seconds: 19);
      await expectLater(mutate(), throwsA(isA<DioException>()));
      expect(adapter.requests.map((r) => r.path), [
        '/api/mutate',
        appConfigPath,
      ]);
      ticks = const Duration(seconds: 20);
      expect((await mutate()), isA<Response<Object?>>());
      expect(adapter.requests.map((r) => r.method), ['POST', 'GET', 'POST']);
    },
  );

  // A passed end time, short Retry-After and connection failures must never
  // unlock the screen or cause sub-30-second polling.
  testWidgets('polling backs off, pauses, resumes and stops on confirmation', (
    tester,
  ) async {
    final origin = tester.binding.clock.now();
    final container = _container(
      http: MaintenanceHttp(
        elapsed: () => tester.binding.clock.now().difference(origin),
      ),
    );
    final adapter = JsonQueueAdapter([
      const JsonReply(
        503,
        _code,
        headers: {
          'retry-after': ['1'],
        },
      ),
      _config(active: true, ends: '2026-12-10T18:00:00Z'),
      const JsonReply(503, {}),
      const JsonReply(503, {}),
      _config(active: false),
    ]);
    final dio = container.read(dioProvider)..httpClientAdapter = adapter;
    final controller = container.read(maintenanceProvider.notifier)
      ..setForeground(true);
    final failure = expectLater(
      dio.get<Object?>('/api/feature'),
      throwsA(isA<DioException>()),
    );
    await tester.pump(Duration.zero);
    await failure;
    await tester.pump(const Duration(seconds: 29));
    expect(adapter.requests, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    expect(adapter.requests, hasLength(2));
    expect(container.read(maintenanceProvider).isActive, isTrue);
    expect(
      container
          .read(maintenanceProvider)
          .window!
          .endsAt!
          .isBefore(controller.estimatedServerTime),
      isTrue,
    );
    await tester.pump(const Duration(seconds: 30));
    expect(
      container.read(maintenanceProvider).phase,
      MaintenancePhase.unavailable,
    );
    expect(container.read(maintenanceProvider).isActive, isTrue);
    await tester.pump(const Duration(seconds: 30));
    expect(adapter.requests, hasLength(4));
    await tester.pump(const Duration(seconds: 59));
    expect(adapter.requests, hasLength(4));

    controller.setForeground(false);
    await tester.pump(const Duration(minutes: 3));
    expect(adapter.requests, hasLength(4));
    controller.setForeground(true);
    await tester.pump(Duration.zero);
    expect(adapter.requests, hasLength(5));
    expect(container.read(maintenanceProvider).phase, MaintenancePhase.open);
    await tester.pump(const Duration(minutes: 5));
    expect(adapter.requests, hasLength(5));
  });

  // A stalled transport must release cold startup and cancel the HTTP work.
  testWidgets('config deadline releases startup and cancels the request', (
    tester,
  ) async {
    final container = _container();
    final adapter = _PendingAdapter();
    container.read(dioProvider).httpClientAdapter = adapter;
    final check = container.read(maintenanceProvider.notifier).check();
    await tester.pump(Duration.zero);
    expect(adapter.requests, hasLength(1));
    expect(container.read(maintenanceProvider).checking, isTrue);
    await tester.pump(const Duration(seconds: 5));
    await check;
    expect(adapter.requests.single.cancelToken!.isCancelled, isTrue);
    expect(container.read(maintenanceProvider).checking, isFalse);
    expect(
      container.read(maintenanceProvider).phase,
      MaintenancePhase.unavailable,
    );
  });

  // A scheduled window uses server time and never locks when its timer expires.
  testWidgets(
    'dismissed schedule rechecks at start and dispose stops future timers',
    (tester) async {
      final origin = tester.binding.clock.now();
      final container = _container(
        http: MaintenanceHttp(
          elapsed: () => tester.binding.clock.now().difference(origin),
        ),
      );
      final adapter = JsonQueueAdapter([
        _config(
          active: false,
          starts: '2026-12-10T19:00:30Z',
          message: 'Original',
        ),
        _config(
          active: false,
          starts: '2026-12-10T19:00:30Z',
          message: 'Original',
        ),
        _config(
          active: false,
          starts: '2026-12-10T19:00:30Z',
          message: 'Updated',
        ),
        _config(active: false, serverTime: '2026-12-10T19:00:30Z'),
        _config(active: true),
      ]);
      container.read(dioProvider).httpClientAdapter = adapter;
      final controller = container.read(maintenanceProvider.notifier)
        ..setForeground(true);
      for (final isFirst in [true, false]) {
        final check = controller.check();
        await tester.pump(Duration.zero);
        await check;
        if (isFirst) {
          expect(controller.visibleSchedule?.message, 'Original');
          controller.dismissSchedule();
        }
        expect(controller.visibleSchedule, isNull);
      }
      final updated = controller.check();
      await tester.pump(Duration.zero);
      await updated;
      expect(controller.visibleSchedule?.message, 'Updated');
      await tester.pump(const Duration(seconds: 30));
      expect(adapter.requests, hasLength(4));
      expect(container.read(maintenanceProvider).phase, MaintenancePhase.open);
      final active = controller.check();
      await tester.pump(Duration.zero);
      await active;
      container.dispose();
      await tester.pump(const Duration(minutes: 3));
      expect(adapter.requests, hasLength(5));
    },
  );
}
