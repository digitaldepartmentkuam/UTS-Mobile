import 'dart:convert';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/features/admissions/calendar/application/public_calendar_providers.dart';
import 'package:flutter_application_1/features/admissions/calendar/domain/admission_event.dart';

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/admissions/calendar/data/api_admission_calendar_repository.dart';

Map<String, Object?> event(String start, String end) => {
  'id_Enc': 'event',
  'academicYearID_Enc': 'year+/=',
  'startDate': start,
  'endDate': end,
  'title': 'Title',
  'description': null,
  'color': '#1677ff',
};

class Adapter implements HttpClientAdapter {
  Object? body = {'success': true, 'data': []};
  int status = 200;
  RequestOptions? request;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        'content-type': ['application/json'],
        'retry-after': ['2'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class SlowRepository extends ApiAdmissionCalendarRepository {
  SlowRepository() : super(ApiHandler(Dio()));
  final pending = <String?, Completer<List<AdmissionEvent>>>{};
  @override
  Future<List<AdmissionEvent>> events(String? year) =>
      (pending[year] ??= Completer<List<AdmissionEvent>>()).future;
}

void main() {
  test('optional year 401 never expires session or refreshes tokens', () async {
    final coordinator = SessionCoordinator();
    final client = ApiClient(coordinator: coordinator);
    addTearDown(client.dispose);
    final adapter = Adapter()..status = 401;
    client.dio.httpClientAdapter = adapter;
    var expired = 0;
    final listener = coordinator.expiredSessions.listen((_) => expired++);
    addTearDown(listener.cancel);
    final container = ProviderContainer(
      overrides: [apiHandlerProvider.overrideWithValue(ApiHandler(client.dio))],
    );
    addTearDown(container.dispose);
    await expectLater(
      container.read(admissionYearsProvider.future),
      throwsA(isA<ApiTransportException>()),
    );
    expect(
      adapter.request!.extra[sessionPolicyExtraKey],
      SessionRequestPolicy.public,
    );
    expect(expired, 0);
    expect(coordinator.generation, 0);
    expect(container.read(admissionYearsProvider).isLoading, false);
  });
  test('calendar failure stays settled until explicit retry', () async {
    final repo = SlowRepository();
    final container = ProviderContainer(
      overrides: [publicCalendarRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      publicCalendarProvider(null),
      (_, _) {},
    );
    addTearDown(subscription.close);
    final request = container.read(publicCalendarProvider(null).future);
    repo.pending[null]!.completeError(
      const AdmissionCalendarFailure('not_for_app'),
    );
    await expectLater(request, throwsA(isA<AdmissionCalendarFailure>()));
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(container.read(publicCalendarProvider(null)).hasError, true);
    expect(container.read(publicCalendarProvider(null)).isLoading, false);
  });
  test('late previous year never replaces selected year', () async {
    final repo = SlowRepository();
    final container = ProviderContainer(
      overrides: [publicCalendarRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final old = container.read(publicCalendarProvider('old').future);
    final selected = container.read(publicCalendarProvider('new').future);
    repo.pending['new']!.complete([
      decodeAdmissionEvent(event('2028-01-01', '2028-01-01')),
    ]);
    expect((await selected).single.startDate.year, 2028);
    repo.pending['old']!.complete([]);
    await old;
    expect(
      container
          .read(publicCalendarProvider('new'))
          .value!
          .single
          .startDate
          .year,
      2028,
    );
  });
  test('inclusive single day, month boundary and calendar-only dates', () {
    final single = decodeAdmissionEvent(event('2027-06-01', '2027-06-01'));
    expect(single.occursOn(DateTime(2027, 6, 1)), true);
    expect(single.occursOn(DateTime(2027, 6, 2)), false);
    final range = decodeAdmissionEvent(event('2027-06-30', '2027-07-02'));
    expect(range.occursOn(DateTime(2027, 7, 1)), true);
    expect(range.occursOn(DateTime(2027, 7, 2)), true);
    expect(range.occursOn(DateTime(2027, 7, 3)), false);
    expect(range.color, 0xFF1677FF);
    expect(() => admissionDate('2027-02-30'), throwsFormatException);
    expect(() => admissionDate('2027-06-01T00:00:00Z'), throwsFormatException);
  });
  test(
    'default query, empty year, encoded year and retry after failure',
    () async {
      final adapter = Adapter();
      final repo = ApiAdmissionCalendarRepository(
        ApiHandler(Dio()..httpClientAdapter = adapter),
      );
      expect(await repo.events(null), isEmpty);
      expect(adapter.request!.queryParameters, isEmpty);
      adapter.status = 429;
      adapter.body = {
        'success': false,
        'details': {'code': 'rate_limited'},
      };
      await expectLater(
        repo.events('year+/='),
        throwsA(
          isA<AdmissionCalendarFailure>()
              .having((e) => e.code, 'code', 'rate_limited')
              .having((e) => e.retryAt, 'retryAt', isNotNull),
        ),
      );
      adapter.status = 200;
      adapter.body = {
        'success': true,
        'data': [event('2025-06-01', '2025-06-02')],
      };
      expect((await repo.events('year+/=')).single.startDate.year, 2025);
      expect(adapter.request!.queryParameters, {
        'academicYearIdEnc': 'year+/=',
      });
      adapter.body = {
        'success': true,
        'data': [event('2028-06-01', '2028-06-02')],
      };
      expect((await repo.events('year+/=')).single.startDate.year, 2028);
      await expectLater(
        repo.events('wrong'),
        throwsA(isA<AdmissionCalendarFailure>()),
      );
    },
  );
  test('local gateway DTO', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:5000'));
    addTearDown(() => dio.close(force: true));
    final repo = ApiAdmissionCalendarRepository(ApiHandler(dio));
    final items = await repo.events(null);
    if (items.isNotEmpty) {
      expect(await repo.events(items.first.academicYearId), isNotEmpty);
    }
  }, skip: !const bool.fromEnvironment('LIVE_CALENDAR'));
}
