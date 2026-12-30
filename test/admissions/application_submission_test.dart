import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/network_limits.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';
import 'package:flutter_application_1/features/admissions/application/data/secure_admissions_draft_repository.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/applicant_applications_content.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/personal_card_editor.dart';
import 'package:flutter_application_1/features/admissions/programs/application/program_providers.dart';
import 'package:flutter_application_1/features/admissions/programs/presentation/program_details_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'draft_fixture.dart';

ApplicantPersonalCard applicationCard() {
  final base = completePersonalCard();
  return ApplicantPersonalCard(
    values: {
      ...base.values,
      PersonalCardField.middleName: 'Лишнее',
      PersonalCardField.fatherName: 'Лишний',
      PersonalCardField.fatherWork: 'Лишняя работа',
      PersonalCardField.fatherAddress: 'Лишний адрес',
      PersonalCardField.motherName: 'Мать Тест',
      PersonalCardField.motherWork: 'Школа',
      PersonalCardField.motherAddress: 'Адрес матери',
    },
    noMiddleName: true,
    fatherUnknown: true,
    motherUnknown: false,
    socialStatuses: {
      ApplicantSocialStatus.orphan,
      ApplicantSocialStatus.largeFamily,
    },
  );
}

AdmissionsDraft readyDraft({
  ApplicantPersonalCard? card,
  List<ServerApplication> history = const [],
  bool reapplying = false,
  Map<String, dynamic>? pending,
}) => AdmissionsDraft(
  card: card ?? applicationCard(),
  program: const DraftProgram(
    id: 'variant-id',
    courseId: 'course-id',
    yearId: 'year-id',
    name: 'Информационные системы',
    code: '6B06101',
    admissionId: 'admission-program-id',
  ),
  contractReviewed: true,
  history: history,
  reapplying: reapplying,
  pending: pending,
);

ServerApplication storedApplication(
  String number,
  String secret, {
  String status = 'submitted',
  String programme = 'Информационные системы',
}) => ServerApplication(secret, {
  'application': {
    'id_Enc': 'id-$number',
    'number': number,
    'programmeName': programme,
    'academicYearID_Enc': 'year-id',
    'status': status,
    'submittedAt': '2026-12-08T10:00:00Z',
    'updatedAt': '2026-12-08T10:00:00Z',
  },
  'card': completePersonalCard().toJson(),
  'contractReviewed': true,
});

Map<String, Object?> confirmation(
  Object? body, {
  String status = 'submitted',
  String number = 'APP-2026-000001',
}) {
  final request = body is Map ? body : const {};
  return {
    'application': {
      'id_Enc': 'app-$number',
      'number': number,
      'programmeName': 'Информационные системы',
      'academicYearID_Enc': 'year-id',
      'status': status,
      'submittedAt': '2026-12-08T10:00:00Z',
      'updatedAt': '2026-12-08T10:00:00Z',
    },
    'card': request['card'] ?? completePersonalCard().toSubmissionJson(),
    'contractReviewed': true,
  };
}

ResponseBody envelope(
  int status,
  Object? data, {
  String? retryAfter,
  String? code,
}) => ResponseBody.fromString(
  jsonEncode({
    'success': status >= 200 && status < 300,
    'data': status >= 200 && status < 300 ? data : null,
    if (code != null) 'details': {'code': code},
  }),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    if (retryAfter != null) 'retry-after': [retryAfter],
  },
);

class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.handlers);
  final List<
    Future<ResponseBody> Function(RequestOptions options, Future<void>? cancel)
  >
  handlers;
  final requests = <RequestOptions>[];
  final preparations = <RequestOptions>[];
  var index = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/mobile/prepare')) {
      preparations.add(options);
      return envelope(200, {
        'applicationToken': 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ',
        'expiresAt': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 1))
            .toIso8601String(),
      });
    }
    requests.add(options);
    final response = await handlers[index++](options, cancelFuture);
    if (!options.path.endsWith('/mobile/submit') ||
        response.statusCode != 200) {
      return response;
    }
    final decoded =
        jsonDecode(await utf8.decoder.bind(response.stream).join()) as Map;
    return envelope(200, {
      'detail': decoded['data'],
      'applicationToken': (options.data as Map)['applicationToken'],
      'expiresAt': DateTime.now()
          .toUtc()
          .add(const Duration(days: 240))
          .toIso8601String(),
    });
  }

  @override
  void close({bool force = false}) {}
}

class _FailConfirmationRepository extends SecureAdmissionsDraftRepository {
  _FailConfirmationRepository({required super.baseUrl});

  @override
  Future<void> write(AdmissionsDraft draft) {
    if (draft.history.isNotEmpty) {
      throw StateError('Process ended before the receipt was saved');
    }
    return super.write(draft);
  }
}

Future<ResponseBody> hang(RequestOptions options, Future<void>? cancel) {
  final pending = Completer<ResponseBody>();
  cancel?.then((_) {
    if (!pending.isCompleted) {
      pending.completeError(
        DioException(requestOptions: options, type: DioExceptionType.cancel),
      );
    }
  });
  return pending.future;
}

Future<
  ({
    ProviderContainer container,
    AdmissionsDraftController controller,
    ScriptedAdapter adapter,
  })
>
openController(AdmissionsDraftRepository repo, ScriptedAdapter adapter) async {
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  final container = ProviderContainer(
    overrides: [
      admissionsDraftRepositoryProvider.overrideWithValue(repo),
      apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
    ],
  );
  addTearDown(container.dispose);
  await container.read(admissionsDraftProvider.future);
  return (
    container: container,
    controller: container.read(admissionsDraftProvider.notifier),
    adapter: adapter,
  );
}

Future<void> pumpApplicant(
  WidgetTester tester,
  MemoryAdmissionsDraftRepository repo,
  ScriptedAdapter adapter,
) async {
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        admissionsDraftRepositoryProvider.overrideWithValue(repo),
        apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: SafeArea(child: ApplicantApplicationsContent()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => admissionsSubmissionTimeout = const Duration(milliseconds: 200));
  tearDown(
    () => admissionsSubmissionTimeout = NetworkLimits.publicOperationTimeout,
  );

  test(
    'submit stores credentials first and sends the admission program id',
    () async {
      final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
      final session = await openController(
        repo,
        ScriptedAdapter([
          (options, _) async {
            expect(
              repo.draft.pending?['requestId'],
              (options.data as Map)['requestId'],
            );
            expect(
              repo.draft.pending?['applicationToken'],
              (options.data as Map)['applicationToken'],
            );
            expect(
              DateTime.parse(repo.draft.pending!['expiresAt'] as String)
                  .isAfter(DateTime.now()),
              isTrue,
            );
            expect(repo.draft.history, isEmpty);
            return envelope(200, confirmation(options.data));
          },
        ]),
      );
      await session.controller.submit();

      final request = session.adapter.requests.single;
      final body = request.data as Map;
      final secret = body['secretCode'] as String;
      expect(request.method, 'POST');
      expect(request.path, '/api/admissions/public/applications/mobile/submit');
      expect(session.adapter.preparations, hasLength(1));
      expect(session.adapter.preparations.single.data, isNull);
      expect(request.uri.query, isEmpty);
      expect(request.uri.toString().contains(secret), isFalse);
      expect(body.keys.toSet(), {
        'requestId',
        'secretCode',
        'applicationToken',
        'programID_Enc',
        'contractReviewed',
        'card',
      });
      expect(
        body['applicationToken'],
        repo.draft.history.single.applicationToken,
      );
      expect(body['programID_Enc'], 'admission-program-id');
      expect(body['contractReviewed'], isTrue);
      expect(
        body['requestId'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(secret, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
      final card = body['card'] as Map;
      final values = (card['values'] as Map).cast<String, Object?>();
      expect(card.keys.toSet(), {
        'values',
        'referenceCodes',
        'socialStatuses',
        'noMiddleName',
        'fatherUnknown',
        'motherUnknown',
      });
      expect(card['referenceCodes'], {
        'nationality': values['nationality'],
        'citizenship': values['citizenship'],
        'identityIssuer': values['identityIssuer'],
      });
      expect(values.keys, isNot(contains('middleName')));
      expect(values.keys, isNot(contains('fatherName')));
      expect(values.keys, isNot(contains('fatherWork')));
      expect(values.keys, isNot(contains('fatherAddress')));
      expect(values['motherName'], 'Мать Тест');
      expect(values['lastName'], 'Примеров');
      expect(values['gender'], 'male');
      expect(values['studyLanguage'], 'ru');
      expect((card['socialStatuses'] as List).toSet(), {
        'orphan',
        'largeFamily',
      });
      expect(repo.draft.pending, isNull);
      expect(repo.draft.history.single.number, 'APP-2026-000001');
      expect(repo.draft.history.single.secret, secret);
      expect(repo.draft.history.single.status, 'submitted');
      expect(repo.draft.card.values, isEmpty);
      expect(
        session.container
            .read(admissionsDraftProvider)
            .requireValue
            .card
            .values,
        isEmpty,
      );
      expect(repo.draft.history.single.data.keys, ['application']);
    },
  );

  test(
    'timeout keeps the same credentials through an application restart',
    () async {
      final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
      final adapter = ScriptedAdapter([
        hang,
        (options, _) async => envelope(
          200,
          confirmation(options.data, number: 'APP-2026-000002'),
        ),
      ]);
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(dio.close);
      final first = ProviderContainer(
        overrides: [
          admissionsDraftRepositoryProvider.overrideWithValue(repo),
          apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
        ],
      );
      addTearDown(first.dispose);
      await first.read(admissionsDraftProvider.future);
      await expectLater(
        first.read(admissionsDraftProvider.notifier).submit(),
        throwsA(
          isA<SubmissionFailure>().having((error) => error.status, 'status', 0),
        ),
      );
      final pending = Map<String, dynamic>.from(repo.draft.pending!);
      expect(repo.draft.history, isEmpty);
      expect(repo.draft.card.values, isEmpty);

      final restarted = ProviderContainer(
        overrides: [
          admissionsDraftRepositoryProvider.overrideWithValue(repo),
          apiHandlerProvider.overrideWithValue(ApiHandler(dio)),
        ],
      );
      addTearDown(restarted.dispose);
      expect(
        (await restarted.read(admissionsDraftProvider.future)).card.values,
        isEmpty,
      );
      await restarted.read(admissionsDraftProvider.notifier).submit();
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.last.data, adapter.requests.first.data);
      expect(
        (adapter.requests.last.data as Map)['requestId'],
        pending['requestId'],
      );
      expect(
        (adapter.requests.last.data as Map)['secretCode'],
        pending['secretCode'],
      );
      expect(
        (adapter.requests.last.data as Map)['applicationToken'],
        pending['applicationToken'],
      );
      expect(adapter.preparations, hasLength(1));
      expect(repo.draft.pending, isNull);
      expect(repo.draft.history.single.number, 'APP-2026-000002');
      expect(repo.draft.history.single.secret, pending['secretCode']);
    },
  );

  test(
    'a lost confirmation write can be recovered from secure storage',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const origin = 'https://recovery.example.test';
      final repo = _FailConfirmationRepository(baseUrl: origin);
      await repo.write(readyDraft(card: ApplicantPersonalCard()));
      final adapter = ScriptedAdapter([
        for (var i = 0; i < 2; i++)
          (options, _) async => envelope(200, confirmation(options.data)),
      ]);
      final first = await openController(repo, adapter);
      await first.controller.saveCard(applicationCard());
      expect((await repo.read()).card.values, isEmpty);
      await expectLater(first.controller.submit(), throwsStateError);
      final restarted = SecureAdmissionsDraftRepository(baseUrl: origin);
      final recovered = await openController(restarted, adapter);
      final pending = await restarted.read();
      expect(pending.card.values, isEmpty);
      expect(pending.pending?['card'], isNotNull);
      await recovered.controller.submit();
      expect(adapter.preparations, hasLength(1));
      expect(adapter.requests.last.data, adapter.requests.first.data);
      final confirmed = await restarted.read();
      expect(confirmed.pending, isNull);
      expect(confirmed.card.values, isEmpty);
      expect(confirmed.history.single.number, 'APP-2026-000001');
      expect(confirmed.history.single.data.keys, ['application']);
      final raw = await const FlutterSecureStorage().readAll();
      expect(raw.values.single, isNot(contains('"card"')));
    },
  );

  test(
    'a confirmed rejection permits editing and another submission',
    () async {
      final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
      final session = await openController(
        repo,
        ScriptedAdapter([
          (_, _) async => envelope(400, null),
          (options, _) async => envelope(200, confirmation(options.data)),
        ]),
      );
      await expectLater(
        session.controller.submit(),
        throwsA(
          isA<SubmissionFailure>().having((e) => e.rejected, 'rejected', true),
        ),
      );
      expect(repo.draft.pending, isNull);
      expect(repo.draft.card.values, isEmpty);
      expect(
        session.container.read(admissionsDraftProvider).requireValue.editable,
        isTrue,
      );
      await session.controller.saveCard(applicationCard());
      await session.controller.submit();
      expect(session.adapter.preparations, hasLength(2));
      expect(
        session.adapter.requests.last.data['requestId'],
        isNot(session.adapter.requests.first.data['requestId']),
      );
    },
  );

  test(
    '409 preserves the original credentials and never creates a new reserve',
    () async {
      final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
      final session = await openController(
        repo,
        ScriptedAdapter([
          (_, _) async => envelope(409, null, code: 'conflict'),
          (_, _) async => envelope(409, null, code: 'conflict'),
        ]),
      );
      await expectLater(
        session.controller.submit(),
        throwsA(
          isA<SubmissionFailure>().having(
            (error) => error.status,
            'status',
            409,
          ),
        ),
      );
      expect(repo.draft.pending, isNotNull);
      expect(repo.draft.history, isEmpty);
      expect(repo.draft.card.values, isEmpty);
      await expectLater(
        session.controller.submit(),
        throwsA(isA<SubmissionFailure>()),
      );
      expect(session.adapter.requests, hasLength(2));
      expect(
        (session.adapter.requests.first.data as Map)['requestId'],
        (session.adapter.requests.last.data as Map)['requestId'],
      );
      expect(
        (session.adapter.requests.first.data as Map)['secretCode'],
        (session.adapter.requests.last.data as Map)['secretCode'],
      );
    },
  );

  test(
    'a 400 on replay cannot discard an earlier uncertain submission',
    () async {
      final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
      final session = await openController(
        repo,
        ScriptedAdapter([hang, (_, _) async => envelope(400, null)]),
      );
      await expectLater(
        session.controller.submit(),
        throwsA(isA<SubmissionFailure>()),
      );
      final pending = repo.draft.pending;
      expect(pending, isNotNull);
      await expectLater(
        session.controller.submit(),
        throwsA(isA<SubmissionFailure>().having((e) => e.status, 'status', 0)),
      );
      expect(repo.draft.pending, pending);
      expect(
        session.adapter.requests.last.data,
        session.adapter.requests.first.data,
      );
      expect(session.adapter.preparations, hasLength(1));
    },
  );

  test(
    '429 waits for Retry-After and then repeats the same credentials',
    () async {
      final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
      final session = await openController(
        repo,
        ScriptedAdapter([
          (_, _) async =>
              envelope(429, null, code: 'rate_limited', retryAfter: '1'),
          (options, _) async => envelope(200, confirmation(options.data)),
        ]),
      );
      await expectLater(
        session.controller.submit(),
        throwsA(
          isA<SubmissionFailure>()
              .having((error) => error.status, 'status', 429)
              .having((error) => error.retryAfter, 'delay', 1),
        ),
      );
      final requestId = repo.draft.pending!['requestId'];
      final secret = repo.draft.pending!['secretCode'];
      await expectLater(
        session.controller.submit(),
        throwsA(
          isA<SubmissionFailure>().having(
            (error) => error.status,
            'status',
            429,
          ),
        ),
      );
      expect(session.adapter.requests, hasLength(1));
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      await session.controller.submit();
      expect(session.adapter.requests, hasLength(2));
      expect(
        (session.adapter.requests.last.data as Map)['requestId'],
        requestId,
      );
      expect((session.adapter.requests.last.data as Map)['secretCode'], secret);
      expect(repo.draft.history.single.secret, secret);
    },
  );

  test('503 keeps the credentials for an explicit retry', () async {
    final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
    final session = await openController(
      repo,
      ScriptedAdapter([
        (_, _) async => envelope(503, null, code: 'data_key_unavailable'),
        (options, _) async => envelope(
          200,
          confirmation(options.data, number: 'APP-2026-000004'),
        ),
      ]),
    );
    await expectLater(
      session.controller.submit(),
      throwsA(
        isA<SubmissionFailure>().having((error) => error.status, 'status', 503),
      ),
    );
    final secret = repo.draft.pending!['secretCode'];
    final requestId = repo.draft.pending!['requestId'];
    await session.controller.submit();
    expect((session.adapter.requests.last.data as Map)['requestId'], requestId);
    expect((session.adapter.requests.last.data as Map)['secretCode'], secret);
    expect(repo.draft.history.single.number, 'APP-2026-000004');
  });

  test('a wrong secret is not treated as success', () async {
    const secret = 'stored-secret-0123456789abcdefABCDEF';
    final repo = MemoryAdmissionsDraftRepository(
      initial: readyDraft(history: [storedApplication('APP-1', secret)]),
    );
    final session = await openController(
      repo,
      ScriptedAdapter([
        (options, _) async {
          expect(options.method, 'POST');
          expect(options.path, '/api/admissions/public/applications/read');
          expect(options.uri.query, isEmpty);
          expect(options.uri.toString().contains(secret), isFalse);
          expect((options.data as Map)['secretCode'], secret);
          expect((options.data as Map)['number'], 'APP-1');
          return envelope(404, null, code: 'not_found');
        },
      ]),
    );
    await expectLater(
      session.controller.refresh('APP-1'),
      throwsA(
        isA<SubmissionFailure>().having((error) => error.status, 'status', 404),
      ),
    );
    expect(repo.draft.history.single.secret, secret);
    expect(repo.draft.history.single.number, 'APP-1');
    expect(repo.draft.history.single.status, 'submitted');
  });

  test('read shows the server status without replacing the secret', () async {
    const secret = 'same-secret-0123456789abcdefghijklm';
    final repo = MemoryAdmissionsDraftRepository(
      initial: readyDraft(history: [storedApplication('APP-1', secret)]),
    );
    final session = await openController(
      repo,
      ScriptedAdapter([
        (options, _) async => envelope(
          200,
          confirmation(options.data, status: 'accepted', number: 'APP-1'),
        ),
      ]),
    );
    final updated = await session.controller.refresh('APP-1');
    expect(updated.status, 'accepted');
    expect(updated.secret, secret);
    expect(repo.draft.history.single.status, 'accepted');
    expect(repo.draft.history.single.secret, secret);
    expect(repo.draft.history.single.program, 'Информационные системы');
  });

  test('a new submission after rejection keeps the rejected record', () async {
    const oldSecret = 'old-secret-0123456789abcdefghijklmn';
    final repo = MemoryAdmissionsDraftRepository(
      initial: readyDraft(
        history: [
          storedApplication(
            'APP-OLD',
            oldSecret,
            status: 'rejected',
            programme: 'Старая программа',
          ),
        ],
        reapplying: true,
      ),
    );
    final session = await openController(
      repo,
      ScriptedAdapter([
        hang,
        (options, _) async =>
            envelope(200, confirmation(options.data, number: 'APP-NEW')),
      ]),
    );
    await expectLater(
      session.controller.submit(),
      throwsA(
        isA<SubmissionFailure>().having((error) => error.status, 'status', 0),
      ),
    );
    expect(repo.draft.history.single.number, 'APP-OLD');
    expect(repo.draft.history.single.status, 'rejected');
    expect(repo.draft.history.single.secret, oldSecret);
    expect(repo.draft.history.single.program, 'Старая программа');
    expect(repo.draft.pending!['secretCode'], isNot(oldSecret));
    await session.controller.submit();
    expect(repo.draft.pending, isNull);
    expect(repo.draft.history.first.number, 'APP-NEW');
    expect(repo.draft.history.first.status, 'submitted');
    expect(repo.draft.history.last.number, 'APP-OLD');
    expect(repo.draft.history.last.status, 'rejected');
    expect(repo.draft.history.last.secret, oldSecret);
    expect(repo.draft.history.last.program, 'Старая программа');
  });

  test('malformed confirmation stays unconfirmed', () async {
    final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
    final session = await openController(
      repo,
      ScriptedAdapter([(_, _) async => envelope(200, const {})]),
    );
    await expectLater(
      session.controller.submit(),
      throwsA(
        isA<SubmissionFailure>().having((error) => error.status, 'status', 0),
      ),
    );
    expect(repo.draft.pending, isNotNull);
    expect(repo.draft.history, isEmpty);
    expect(repo.draft.card.values, isEmpty);
  });

  test('public submit does not refresh a student session', () async {
    final coordinator = SessionCoordinator();
    addTearDown(coordinator.dispose);
    final client = ApiClient(
      tokenStore: MemoryTokenStore(),
      coordinator: coordinator,
    );
    addTearDown(client.dispose);
    client.setAccessToken('student-access-token');
    final adapter = ScriptedAdapter([
      (_, _) async => envelope(401, null, code: 'session_ended'),
    ]);
    client.dio.httpClientAdapter = adapter;
    final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());
    final container = ProviderContainer(
      overrides: [
        admissionsDraftRepositoryProvider.overrideWithValue(repo),
        apiHandlerProvider.overrideWithValue(ApiHandler(client.dio)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(admissionsDraftProvider.future);
    await expectLater(
      container.read(admissionsDraftProvider.notifier).submit(),
      throwsA(
        isA<SubmissionFailure>().having((error) => error.status, 'status', 401),
      ),
    );
    expect(adapter.requests, hasLength(1));
    expect(
      adapter.requests.single.path,
      '/api/admissions/public/applications/mobile/submit',
    );
    expect(
      adapter.requests.single.extra[sessionPolicyExtraKey],
      SessionRequestPolicy.public,
    );
    expect(adapter.requests.single.headers['Authorization'], isNull);
    expect(repo.draft.pending, isNotNull);
    expect(client.hasAccessToken, isTrue);
    expect(coordinator.generation, client.generation);
  });

  testWidgets(
    'accepted and legacy awaiting contact show the call centre message',
    (tester) async {
      Future<void> open(String status) async {
        final repo = MemoryAdmissionsDraftRepository(
          initial: readyDraft(
            history: [storedApplication('APP-1', 'dialog-secret')],
          ),
        );
        Future<ResponseBody> read(
          RequestOptions options,
          Future<void>? _,
        ) async => envelope(
          200,
          confirmation(
            options.data,
            status: status,
            number: (options.data as Map)['number'] as String,
          ),
        );
        final adapter = ScriptedAdapter([read, read]);
        await pumpApplicant(tester, repo, adapter);
        await tester.ensureVisible(
          find.byKey(const ValueKey('application-APP-1')),
        );
        await tester.tap(find.byKey(const ValueKey('application-APP-1')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(
          find.text('Заявка принята. Ожидайте обратной связи из call-центра.'),
          findsOneWidget,
        );
        expect(find.text('Принята'), findsWidgets);
        expect(find.text('Заполнить заново'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }

      await open('accepted');
      await open('awaiting_contact');
    },
  );

  testWidgets('rejected application opens the editor for a new submission', (
    tester,
  ) async {
    final repo = MemoryAdmissionsDraftRepository(
      initial: readyDraft(
        card: ApplicantPersonalCard(),
        history: [
          storedApplication('APP-OLD', 'dialog-secret', status: 'rejected'),
        ],
      ),
    );
    Future<ResponseBody> read(RequestOptions options, Future<void>? _) async =>
        envelope(
          200,
          confirmation(
            options.data,
            status: 'rejected',
            number: (options.data as Map)['number'] as String,
          ),
        );
    await pumpApplicant(tester, repo, ScriptedAdapter([read, read]));
    final rejected = find.byKey(const ValueKey('application-APP-OLD'));
    await tester.ensureVisible(rejected);
    expect(
      find.descendant(of: rejected, matching: find.byIcon(Icons.close_rounded)),
      findsOneWidget,
    );
    await tester.tap(rejected);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Заявка отклонена. Заполните анкету заново и отправьте новую заявку.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Заполнить заново'));
    await tester.pumpAndSettle();
    expect(find.byType(ApplicantPersonalCardEditor), findsOneWidget);
    expect(find.text('Примеров'), findsNothing);
    expect(repo.draft.reapplying, isTrue);
  });

  testWidgets('pull to refresh and an unconfirmed draft stay explicit', (
    tester,
  ) async {
    final repo = MemoryAdmissionsDraftRepository(
      initial: readyDraft(
        history: [storedApplication('APP-1', 'dialog-secret')],
      ),
    );
    Future<ResponseBody> read(RequestOptions options, Future<void>? _) async =>
        envelope(
          200,
          confirmation(
            options.data,
            status: 'accepted',
            number: (options.data as Map)['number'] as String,
          ),
        );
    final adapter = ScriptedAdapter([read, read]);
    await pumpApplicant(tester, repo, adapter);
    expect(
      adapter.requests.single.path,
      '/api/admissions/public/applications/read',
    );
    expect(find.textContaining('Принята'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('application-APP-1')),
        matching: find.byIcon(Icons.check_circle_outline_rounded),
      ),
      findsOneWidget,
    );
    expect(repo.draft.history.single.status, 'accepted');
    expect(repo.draft.history.single.data.keys, ['application']);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1200);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(adapter.requests, hasLength(2));
    expect(
      adapter.requests.last.path,
      '/api/admissions/public/applications/read',
    );

    repo.draft = readyDraft(
      pending: {
        'requestId': '11111111-1111-4111-8111-111111111111',
        'secretCode': 'pending-secret',
        'programID_Enc': 'admission-program-id',
        'contractReviewed': true,
        'card': applicationCard().toSubmissionJson(),
      },
    );
    await pumpApplicant(tester, repo, ScriptedAdapter([]));
    expect(find.byKey(const Key('admission-personal-card')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('admission-send-card')));
    await tester.tap(find.byKey(const Key('admission-send-card')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(
          'Отправка не подтверждена. Повторите тот же запрос.',
        ),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const Key('admission-draft-send-disabled')),
          )
          .onPressed,
      isNotNull,
    );
  });

  test('reset clears draft fields and persists empty state', () async {
    final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());

    final session = await openController(repo, ScriptedAdapter([]));

    expect(repo.draft.canResetDraft, isTrue);

    await session.controller.resetDraft();

    expect(repo.draft.card.values, isEmpty);
    expect(repo.draft.card.socialStatuses, isEmpty);
    expect(repo.draft.card.completedCount, 0);
    expect(repo.draft.program, isNull);
    expect(repo.draft.contractReviewed, isFalse);
    expect(repo.draft.pending, isNull);
    expect(repo.draft.savedAt, isNull);
    expect(repo.draft.editable, isTrue);
    expect(repo.draft.canResetDraft, isFalse);
    expect(repo.draft.canSubmit, isFalse);
    expect(session.adapter.requests, isEmpty);
  });

  test('choosing a programme keeps the reviewed contract', () async {
    final ready = readyDraft();
    final repo = MemoryAdmissionsDraftRepository(
      initial: AdmissionsDraft(contractReviewed: true),
    );
    final session = await openController(repo, ScriptedAdapter([]));

    await session.controller.selectProgram(ready.program!);
    expect(repo.draft.program?.admissionId, 'admission-program-id');
    expect(repo.draft.contractReviewed, isTrue);

    await session.controller.selectProgram(
      const DraftProgram(
        id: 'other-id',
        courseId: 'course-id',
        yearId: 'year-id',
        name: 'Другая программа',
        code: '6B00000',
        admissionId: 'other-admission-id',
      ),
    );
    expect(repo.draft.contractReviewed, isTrue);
    expect(session.adapter.requests, isEmpty);
  });

  test('reset cannot discard an unconfirmed submission', () async {
    final repo = MemoryAdmissionsDraftRepository(initial: readyDraft());

    final session = await openController(repo, ScriptedAdapter([hang]));

    await expectLater(
      session.controller.submit(),
      throwsA(isA<SubmissionFailure>()),
    );

    final before = jsonEncode(repo.draft.toJson());

    expect(repo.draft.canResetDraft, isFalse);

    await expectLater(
      session.controller.resetDraft(),
      throwsA(isA<StateError>()),
    );

    expect(jsonEncode(repo.draft.toJson()), before);
    expect(repo.draft.pending, isNotNull);
    expect(repo.draft.card.values, isEmpty);
  });

  test('reset preserves application history and push subscription', () async {
    final previous = storedApplication(
      'APP-OLD',
      'old-secret',
      status: 'rejected',
    );

    final initial = readyDraft(history: [previous], reapplying: true).copy(
      activationAttempts: ['APP-OLD'],
      pushSubscription: {'version': 1, 'acknowledged': true},
      pushHandedOff: true,
    );

    final repo = MemoryAdmissionsDraftRepository(initial: initial);

    final session = await openController(repo, ScriptedAdapter([]));

    await session.controller.resetDraft();

    expect(repo.draft.card.values, isEmpty);
    expect(repo.draft.program, isNull);
    expect(repo.draft.history.single.number, 'APP-OLD');
    expect(repo.draft.history.single.secret, 'old-secret');
    expect(repo.draft.activationAttempts, initial.activationAttempts);
    expect(repo.draft.pushSubscription, initial.pushSubscription);
    expect(repo.draft.pushHandedOff, isTrue);
    expect(repo.draft.reapplying, isTrue);
  });

  testWidgets(
    'submitted application hides draft form and blocks another programme',
    (tester) async {
      final repo = MemoryAdmissionsDraftRepository(
        initial: readyDraft(
          history: [storedApplication('APP-1', 'dialog-secret')],
        ),
      );
      await pumpApplicant(tester, repo, ScriptedAdapter([]));
      expect(find.byKey(const Key('admission-contract-card')), findsNothing);
      expect(find.byKey(const Key('admission-program-card')), findsNothing);
      expect(find.byKey(const Key('admission-personal-card')), findsNothing);
      expect(find.byKey(const Key('admission-send-card')), findsNothing);
      expect(find.byKey(const Key('admission-reset-draft')), findsNothing);
      expect(find.byKey(const ValueKey('application-APP-1')), findsOneWidget);
      expect(find.text('У меня есть код активации'), findsOneWidget);
      final program = draftCatalogProgram('one');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            admissionsDraftRepositoryProvider.overrideWithValue(repo),
            catalogVariantProvider((
              course: program.courseId,
              year: program.academicYearId,
            )).overrideWith((ref) async => program),
          ],
          child: MaterialApp(
            locale: const Locale('ru'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: ProgramDetailsScreen(programId: program.id, program: program),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Подать заявку'));
      await tester.pumpAndSettle();
      expect(find.text('Заявка уже создана'), findsOneWidget);
      expect(
        find.text('Анкета уже создана. Дождитесь ответа по ней.'),
        findsOneWidget,
      );
      expect(find.text('Подать заявку'), findsOneWidget);
      expect(repo.writes, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
