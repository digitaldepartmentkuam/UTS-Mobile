import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';
import 'package:flutter_application_1/features/support/domain/support_models.dart';
import 'package:flutter_application_1/features/support/domain/support_repository.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';

import 'admissions/mobile_lifecycle_test.dart' as lifecycle;

import 'support/support_fakes.dart';

/// Polling is switched off (a day apart); the tests call `poll()` themselves.
ProviderContainer _container(
  FakeSupportRepository repo, {
  Duration interval = const Duration(days: 1),
}) {
  var n = 0;
  final container = ProviderContainer(
    overrides: [
      supportRepositoryProvider.overrideWithValue(repo),
      supportPollIntervalProvider.overrideWithValue(interval),
      supportClientIdProvider.overrideWithValue(
        () => 'client${(++n).toString().padLeft(4, '0')}',
      ),
      notificationsLangProvider.overrideWithValue('kz'),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<SupportChatController> _open(ProviderContainer container) async {
  container.listen(supportChatProvider, (_, _) {});
  await pumpEventQueue();
  return container.read(supportChatProvider.notifier);
}

SupportChatState _state(ProviderContainer c) => c.read(supportChatProvider);

List<String> _texts(ProviderContainer c) =>
    _state(c).messages.map((m) => m.text).toList();

FakeSupportRepository _repoWithChat({int unread = 0}) => FakeSupportRepository(
  conversation: supportConversation(unread: unread),
  lines: [
    serverLine('m1', SupportSender.person, 'Здравствуйте', minute: 0),
    serverLine('m2', SupportSender.operator, 'Чем помочь?', minute: 1),
  ],
);

class _HeldFailure extends FakeSupportRepository {
  final refuse = Completer<SupportSendResult>();

  @override
  Future<SupportSendResult> send({
    required String text,
    required String clientId,
    required String lang,
  }) => refuse.future;
}

const _offline = SupportFailure(kind: SupportFailureKind.network);

void main() {
  testWidgets('polling timer receives replies when realtime is unavailable', (
    tester,
  ) async {
    final repo = _repoWithChat();
    final c = _container(repo, interval: const Duration(seconds: 5));
    c.listen(supportChatProvider, (_, _) {});
    await tester.pump();
    repo.arrives(SupportSender.operator, 'Polling reply');
    await tester.pump(const Duration(seconds: 5));
    expect(_texts(c), contains('Polling reply'));
    expect(repo.reads, isNotEmpty);
    c.read(supportChatProvider.notifier).setActive(false);
    final before = repo.threadCursors.length;
    await tester.pump(const Duration(seconds: 10));
    expect(repo.threadCursors.length, before);
    c.dispose();
  });
  test(
    'account change clears support state and ignores an old send response',
    () async {
      final first = _repoWithChat()..holdSend = Completer<void>();
      final second = FakeSupportRepository();
      var repository = first;
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(lifecycle.ApplicantAuth()),
          supportRepositoryProvider.overrideWith((ref) => repository),
          supportPollIntervalProvider.overrideWithValue(
            const Duration(days: 1),
          ),
        ],
      );
      addTearDown(c.dispose);
      await c.read(authStateProvider.notifier).login('account-a', 'password');
      final controller = await _open(c);
      c.listen(supportStateProvider, (_, _) {});
      await c.read(supportStateProvider.future);
      final pending = controller.send('private account A');
      repository = second;
      c.invalidate(supportRepositoryProvider);
      await c.read(authStateProvider.notifier).login('account-b', 'password');
      await pumpEventQueue();
      first.holdSend!.complete();
      await pending;
      await pumpEventQueue();
      expect(_texts(c), isEmpty);
      expect(_state(c).conversation, isNull);
      expect((await c.read(supportStateProvider.future)).unread, 0);
      expect(second.threadCursors, isNotEmpty);
    },
  );

  test('SignalR invalidation refreshes replies and unread using the shared controller', () async {
    final events = StreamController<int>();
    final repo = _repoWithChat();
    final c = ProviderContainer(
      overrides: [
        supportRepositoryProvider.overrideWithValue(repo),
        supportRealtimeProvider.overrideWith((ref) => events.stream),
        supportPollIntervalProvider.overrideWithValue(const Duration(days: 1)),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await events.close();
    });
    await _open(c);
    c.listen(supportStateProvider, (_, _) {});
    await c.read(supportStateProvider.future);
    final before = repo.stateCalls;
    repo.arrives(SupportSender.operator, 'Realtime reply');
    events.add(1);
    await pumpEventQueue();
    expect(_texts(c), contains('Realtime reply'));
    expect(repo.reads, isNotEmpty);
    expect(repo.stateCalls, greaterThan(before));
  });
  group('opening', () {
    test('shows the latest lines of the conversation', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      await _open(c);

      expect(_state(c).status, SupportChatStatus.ready);
      expect(_texts(c), ['Здравствуйте', 'Чем помочь?']);
      expect(_state(c).conversation!.idEnc, 'c1');
      expect(repo.threadCursors, [null]);
    });

    test(
      'a person with no conversation yet sees an empty, ready chat',
      () async {
        final repo = FakeSupportRepository();
        final c = _container(repo);
        await _open(c);

        expect(_state(c).status, SupportChatStatus.ready);
        expect(_state(c).messages, isEmpty);
        expect(_state(c).conversation, isNull);
        expect(_state(c).isClosed, isFalse);
      },
    );

    test('unread replies are marked read once the chat is open', () async {
      final repo = _repoWithChat(unread: 1);
      final c = _container(repo);
      await _open(c);

      expect(repo.reads, ['m2']);
      expect(_state(c).conversation!.unread, 0);
    });

    test('nothing unread, nothing marked', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      await _open(c);
      expect(repo.reads, isEmpty);
    });

    test('a failed load says so and can be tried again', () async {
      final repo = _repoWithChat()..threadFailures.add(_offline);
      final c = _container(repo);
      final controller = await _open(c);

      expect(_state(c).status, SupportChatStatus.failed);
      expect(_state(c).failure!.kind, SupportFailureKind.network);

      await controller.load();
      expect(_state(c).status, SupportChatStatus.ready);
      expect(_state(c).failure, isNull);
      expect(_texts(c), ['Здравствуйте', 'Чем помочь?']);
    });

    test(
      'closing the screen while the first answer is on its way is harmless',
      () async {
        final repo = _repoWithChat()..holdThread = Completer<void>();
        final container = ProviderContainer(
          overrides: [
            supportRepositoryProvider.overrideWithValue(repo),
            supportPollIntervalProvider.overrideWithValue(
              const Duration(days: 1),
            ),
            notificationsLangProvider.overrideWithValue('ru'),
          ],
        );
        final subscription = container.listen(supportChatProvider, (_, _) {});
        await pumpEventQueue();
        subscription.close();
        container.dispose();
        repo.holdThread!.complete();
        await pumpEventQueue();
        // no "state used after dispose" error reaches the zone
      },
    );
  });

  group('polling', () {
    test(
      'asks for what is newer than the last line and adds each line once',
      () async {
        final repo = _repoWithChat();
        final c = _container(repo);
        final controller = await _open(c);

        repo.arrives(SupportSender.operator, 'Ещё вопрос?');
        await controller.poll();
        await controller.poll(); // nothing new

        expect(_texts(c), ['Здравствуйте', 'Чем помочь?', 'Ещё вопрос?']);
        expect(repo.threadCursors, [null, 'm2', 'm100']);
      },
    );

    test(
      'a new line from support is marked read while the chat is in front',
      () async {
        final repo = _repoWithChat();
        final c = _container(repo);
        final controller = await _open(c);
        expect(repo.reads, isEmpty);

        repo.arrives(SupportSender.operator, 'Ответ');
        await controller.poll();

        expect(repo.reads, ['m100']);
        expect(_state(c).conversation!.unread, 0);
      },
    );

    test(
      'a line the person wrote elsewhere appears but is not "read"',
      () async {
        final repo = _repoWithChat();
        final c = _container(repo);
        final controller = await _open(c);

        repo.arrives(SupportSender.person, 'С другого телефона');
        await controller.poll();

        expect(_texts(c).last, 'С другого телефона');
        expect(repo.reads, isEmpty);
      },
    );

    test('a poll that fails is quiet and the next one recovers', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      repo.arrives(SupportSender.operator, 'Ответ');
      repo.threadFailures.add(_offline);
      await controller.poll();
      expect(_state(c).status, SupportChatStatus.ready);
      expect(_texts(c), hasLength(2));

      await controller.poll();
      expect(_texts(c).last, 'Ответ');
    });

    test('a conversation closed by support shows as closed', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      repo.conversation = supportConversation(status: SupportStatus.closed);
      await controller.poll();

      expect(_state(c).isClosed, isTrue);
    });

    test(
      'another conversation starting (another device) reloads the chat',
      () async {
        final repo = _repoWithChat();
        final c = _container(repo);
        final controller = await _open(c);

        repo.lines
          ..clear()
          ..add(
            serverLine('n1', SupportSender.person, 'Новый вопрос', minute: 30),
          );
        repo.conversation = supportConversation(id: 'c2');
        await controller.poll();
        await pumpEventQueue();

        expect(_state(c).conversation!.idEnc, 'c2');
        expect(_texts(c), ['Новый вопрос']);
      },
    );

    test('while the app is in the background it does not poll; back in front it does at once', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      controller.setActive(false);
      repo.arrives(SupportSender.operator, 'Пока вас не было');
      await controller.poll();
      expect(repo.threadCursors, [null]);

      controller.setActive(true);
      await pumpEventQueue();
      expect(_texts(c).last, 'Пока вас не было');
      expect(repo.reads, ['m100']);
    });

    test('polls do not pile up: one in flight at a time', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      repo.holdThread = Completer<void>();
      final first = controller.poll();
      await controller.poll(); // ignored: the first is still out
      repo.holdThread!.complete();
      await first;

      expect(repo.threadCursors, [null, 'm2']);
    });
  });

  group('sending', () {
    test('shows the line at once and replaces it with the one the server confirmed', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      repo.holdSend = Completer<void>();
      final sending = controller.send('  Нужна справка  ');
      await pumpEventQueue();

      final pending = _state(c).messages.last;
      expect(pending.text, 'Нужна справка');
      expect(pending.delivery, SupportDelivery.sending);
      expect(pending.idEnc, isNull);
      expect(pending.clientId, 'client0001');

      repo.holdSend!.complete();
      await sending;

      final sent = _state(c).messages.last;
      expect(sent.delivery, SupportDelivery.sent);
      expect(sent.idEnc, isNotNull);
      expect(
        _state(c).messages.where((m) => m.text == 'Нужна справка'),
        hasLength(1),
      );
      expect(repo.sends.single, (
        text: 'Нужна справка',
        clientId: 'client0001',
        lang: 'kz',
      ));
    });

    test('empty or blank text is never sent', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      await controller.send('');
      await controller.send('   \n ');

      expect(repo.sends, isEmpty);
      expect(_texts(c), hasLength(2));
    });

    test(
      'the first line of a person with no conversation creates it',
      () async {
        final repo = FakeSupportRepository();
        final c = _container(repo);
        final controller = await _open(c);

        await controller.send('Здравствуйте');

        expect(_state(c).conversation, isNotNull);
        expect(_texts(c), ['Здравствуйте']);
      },
    );

    test('a refused send stays in the chat as "not sent" and retrying reuses the same id', () async {
      final repo = _repoWithChat()..sendFailures.add(_offline);
      final c = _container(repo);
      final controller = await _open(c);

      await controller.send('Повторите, пожалуйста');
      final failed = _state(c).messages.last;
      expect(failed.delivery, SupportDelivery.failed);
      expect(_state(c).sendFailure!.kind, SupportFailureKind.network);

      await controller.retry(failed.clientId!);

      expect(repo.sends.map((s) => s.clientId), ['client0001', 'client0001']);
      expect(
        _state(c).messages.where((m) => m.text == 'Повторите, пожалуйста'),
        hasLength(1),
      );
      expect(_state(c).messages.last.delivery, SupportDelivery.sent);
      expect(_state(c).sendFailure, isNull);
    });

    test('retrying something that did not fail does nothing', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      await controller.send('Привет');
      await controller.retry('client0001');
      await controller.retry('no-such-line');

      expect(repo.sends, hasLength(1));
    });

    test('a line the server already took (a retry after a lost answer) is not shown twice', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      // The server takes the line, but its answer is slow; a poll meanwhile already sees it.
      repo.holdSend = Completer<void>();
      final sending = controller.send('Спасибо');
      await pumpEventQueue();
      await controller.poll();
      repo.holdSend!.complete();
      await sending;

      expect(
        _state(c).messages.where((m) => m.text == 'Спасибо'),
        hasLength(1),
      );
      expect(
        _state(c).messages.every((m) => m.delivery == SupportDelivery.sent),
        isTrue,
      );
    });

    test('"too fast" is kept so the screen can say so', () async {
      final repo = _repoWithChat()
        ..sendFailures.add(
          const SupportFailure(
            kind: SupportFailureKind.rateLimited,
            code: 'rate_limited',
            retryAfter: Duration(seconds: 45),
          ),
        );
      final c = _container(repo);
      final controller = await _open(c);

      await controller.send('Раз');

      expect(_state(c).sendFailure!.kind, SupportFailureKind.rateLimited);
      expect(_state(c).sendFailure!.retryAfter, const Duration(seconds: 45));
      expect(_state(c).messages.last.delivery, SupportDelivery.failed);
    });

    test('a switched-off chat is remembered', () async {
      final repo = _repoWithChat()
        ..sendFailures.add(
          const SupportFailure(
            kind: SupportFailureKind.disabled,
            code: 'support_disabled',
          ),
        );
      final c = _container(repo);
      final controller = await _open(c);

      await controller.send('Алло');

      expect(_state(c).disabled, isTrue);
    });

    test('writing after the conversation was closed starts a new one and shows only that', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);
      await controller.close();
      expect(_state(c).isClosed, isTrue);

      await controller.send('Новый вопрос');
      await pumpEventQueue();

      expect(_state(c).isClosed, isFalse);
      expect(_state(c).conversation!.idEnc, isNot('c1'));
      expect(_texts(c), ['Новый вопрос']);
    });
  });

  group('a reload while a request is in flight', () {
    test('a new conversation started during a poll keeps polling', () async {
      final repo = FakeSupportRepository(
        conversation: supportConversation(status: SupportStatus.closed),
        lines: [serverLine('m1', SupportSender.person, 'old')],
      );
      final c = _container(repo);
      final controller = await _open(c);
      final hold = repo.holdThread = Completer<void>();
      final poll = controller.poll();
      await pumpEventQueue();
      repo.holdThread = null;
      await controller.send('new question');
      hold.complete();
      await poll;

      repo.arrives(SupportSender.operator, 'reply');
      await controller.poll();

      expect(_texts(c), ['new question', 'reply']);
    });

    test('the line being sent is shown once and confirmed', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);
      final hold = repo.holdSend = Completer<void>();
      final send = controller.send('hello');
      await pumpEventQueue();
      await controller.load();
      hold.complete();
      await send;

      final sent = _state(c).messages.where((m) => m.text == 'hello');
      expect(sent.single.delivery, SupportDelivery.sent);
      expect(sent.single.idEnc, isNotNull);
    });

    test('the line that failed can be retried', () async {
      final repo = _HeldFailure();
      final c = _container(repo);
      final controller = await _open(c);
      final send = controller.send('hello');
      await pumpEventQueue();
      await controller.load();
      repo.refuse.completeError(_offline);
      await send;

      final line = _state(c).messages.singleWhere((m) => m.text == 'hello');
      expect(line.delivery, SupportDelivery.failed);
    });
  });

  group('closing', () {
    test('the person ends the conversation', () async {
      final repo = _repoWithChat();
      final c = _container(repo);
      final controller = await _open(c);

      expect(await controller.close(), isTrue);

      expect(repo.closes, 1);
      expect(_state(c).isClosed, isTrue);
      expect(_texts(c), hasLength(2)); // the lines stay
    });

    test(
      'nothing to close without a conversation, or when it is already closed',
      () async {
        final empty = _container(FakeSupportRepository());
        expect(await (await _open(empty)).close(), isFalse);

        final repo = _repoWithChat();
        final c = _container(repo);
        final controller = await _open(c);
        await controller.close();
        expect(await controller.close(), isFalse);
        expect(repo.closes, 1);
      },
    );

    test('a refused close leaves it open and says why', () async {
      final repo = _repoWithChat()..closeFailure = _offline;
      final c = _container(repo);
      final controller = await _open(c);

      expect(await controller.close(), isFalse);

      expect(_state(c).isClosed, isFalse);
      expect(_state(c).sendFailure!.kind, SupportFailureKind.network);
    });
  });
}
