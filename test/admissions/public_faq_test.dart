import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/features/admissions/faq/application/faq_providers.dart';
import 'package:flutter_application_1/features/admissions/faq/domain/faq_item.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/admissions/faq/data/api_faq_repository.dart';

Map<String, Object?> item(String id, {String answer = 'Line 1\nLine 2'}) => {
  'id_Enc': id,
  'question': 'Question $id',
  'answer': answer,
  'sortOrder': 1,
  'isPublished': true,
};

class Adapter implements HttpClientAdapter {
  Object? data = [];
  int status = 200;
  bool networkError = false;
  Duration delay = Duration.zero;
  RequestOptions? request;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    request = options;
    await Future<void>.delayed(delay);
    if (networkError) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': status == 200,
        'data': data,
        'details': {'code': status == 429 ? 'rate_limited' : 'not_for_app'},
      }),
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

class PendingRepository extends ApiFaqRepository {
  PendingRepository() : super(ApiHandler(Dio()));
  final calls = <Completer<List<FaqItem>>>[];
  @override
  Future<List<FaqItem>> getQuestions({CancelToken? cancelToken}) {
    final call = Completer<List<FaqItem>>();
    calls.add(call);
    return call.future;
  }
}

void main() {
  test('superseded responses ignored and reopening fetches again', () async {
    final repo = PendingRepository();
    final container = ProviderContainer(
      overrides: [faqRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(faqProvider, (_, _) {});
    container.read(faqProvider.future);
    container.invalidate(faqProvider);
    final current = container.read(faqProvider.future);
    const latest = FaqItem(
      id: 'latest',
      category: FaqCategory.admission,
      question: 'New',
      answer: 'New answer',
    );
    repo.calls[1].complete([latest]);
    await current;
    repo.calls[0].complete([]);
    await container.pump();
    expect(container.read(faqProvider).value!.single.id, 'latest');
    subscription.close();
    await container.pump();
    final reopened = container.listen(faqProvider, (_, _) {});
    expect(repo.calls.length, 3);
    repo.calls[2].complete([]);
    await container.read(faqProvider.future);
    reopened.close();
  });
  test(
    'empty, server order, multiline and long answers, newly published data',
    () async {
      final adapter = Adapter();
      final repo = ApiFaqRepository(
        ApiHandler(Dio()..httpClientAdapter = adapter),
      );
      expect(await repo.getQuestions(), isEmpty);
      adapter.data = [item('b'), item('a', answer: 'Long answer. ' * 700)];
      final rows = await repo.getQuestions();
      expect(rows.map((e) => e.id), ['b', 'a']);
      expect(rows.first.answer, 'Line 1\nLine 2');
      expect(rows.last.answer.length, greaterThan(8000));
      expect(adapter.request!.queryParameters, isEmpty);
      expect(
        adapter.request!.extra[sessionPolicyExtraKey],
        SessionRequestPolicy.public,
      );
      adapter.data = [item('published')];
      expect((await repo.getQuestions()).single.id, 'published');
    },
  );
  test('malformed data is rejected', () async {
    final adapter = Adapter();
    final repo = ApiFaqRepository(
      ApiHandler(Dio()..httpClientAdapter = adapter),
    );
    for (final value in [
      null,
      {},
      [item('x')..remove('answer')],
      [item('x'), item('x')],
    ]) {
      adapter.data = value;
      await expectLater(repo.getQuestions(), throwsA(isA<FaqFailure>()));
    }
  });
  test('network retry, 429 deadline and forbidden', () async {
    final adapter = Adapter()..networkError = true;
    final repo = ApiFaqRepository(
      ApiHandler(Dio()..httpClientAdapter = adapter),
    );
    await expectLater(repo.getQuestions(), throwsA(isA<FaqFailure>()));
    adapter.networkError = false;
    expect(await repo.getQuestions(), isEmpty);
    adapter.status = 429;
    await expectLater(
      repo.getQuestions(),
      throwsA(isA<FaqFailure>().having((e) => e.retryAt, 'retryAt', isNotNull)),
    );
    adapter.status = 403;
    await expectLater(
      repo.getQuestions(),
      throwsA(isA<FaqFailure>().having((e) => e.code, 'code', 'not_for_app')),
    );
    adapter.status = 200;
    adapter.delay = const Duration(milliseconds: 100);
    await expectLater(
      ApiFaqRepository(
        ApiHandler(Dio()..httpClientAdapter = adapter),
        deadline: const Duration(milliseconds: 10),
      ).getQuestions(),
      throwsA(isA<FaqFailure>().having((e) => e.code, 'code', 'timeout')),
    );
  });
  test('local gateway FAQ contract', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:5000'));
    addTearDown(() => dio.close(force: true));
    await ApiFaqRepository(ApiHandler(dio)).getQuestions();
  }, skip: !const bool.fromEnvironment('LIVE_FAQ'));
}
