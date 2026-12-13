import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/support/domain/support_models.dart';

void main() {
  group('SupportMessage.fromJson', () {
    test('reads a line and its sender', () {
      final m = SupportMessage.fromJson({
        'idEnc': 'E1',
        'kind': 1,
        'text': 'Здравствуйте',
        'at': '2026-12-10T09:00:00Z',
      });
      expect(m.idEnc, 'E1');
      expect(m.sender, SupportSender.operator);
      expect(m.isMine, isFalse);
      expect(m.delivery, SupportDelivery.sent);
      expect(m.at, DateTime.utc(2026, 12, 10, 9));
    });

    test('person, operator and system are 0, 1 and 2', () {
      for (final (kind, sender) in [
        (0, SupportSender.person),
        (1, SupportSender.operator),
        (2, SupportSender.system),
      ]) {
        final m = SupportMessage.fromJson({
          'idEnc': 'E',
          'kind': kind,
          'text': 't',
          'at': '2026-12-10T09:00:00Z',
        });
        expect(m.sender, sender);
      }
      expect(
        SupportMessage.fromJson({
          'idEnc': 'E',
          'kind': 0,
          'text': 't',
          'at': '2026-12-10T09:00:00Z',
        }).isMine,
        isTrue,
      );
    });

    test('a malformed line is refused, never half-read', () {
      for (final bad in <Map<String, dynamic>>[
        {'kind': 0, 'text': 't', 'at': '2026-12-10T09:00:00Z'},
        {'idEnc': '', 'kind': 0, 'text': 't', 'at': '2026-12-10T09:00:00Z'},
        {'idEnc': 'E', 'kind': 9, 'text': 't', 'at': '2026-12-10T09:00:00Z'},
        {'idEnc': 'E', 'kind': 0, 'at': '2026-12-10T09:00:00Z'},
        {'idEnc': 'E', 'kind': 0, 'text': 't', 'at': 'yesterday'},
      ]) {
        expect(() => SupportMessage.fromJson(bad), throwsFormatException);
      }
    });
  });

  group('SupportConversation.fromJson', () {
    test('reads status, times and unread', () {
      final c = SupportConversation.fromJson({
        'idEnc': 'C1',
        'status': 1,
        'startedAt': '2026-12-10T09:00:00Z',
        'lastMessageAt': '2026-12-10T09:05:00Z',
        'unread': 3,
      });
      expect(c.status, SupportStatus.pending);
      expect(c.unread, 3);
      expect(c.isClosed, isFalse);
      expect(c.copyWith(status: SupportStatus.closed).isClosed, isTrue);
    });

    test(
      'a negative or missing unread is zero; an unknown status is refused',
      () {
        final base = {
          'idEnc': 'C1',
          'startedAt': '2026-12-10T09:00:00Z',
          'lastMessageAt': '2026-12-10T09:05:00Z',
        };
        expect(
          SupportConversation.fromJson({...base, 'status': 0, 'unread': -4})
              .unread,
          0,
        );
        expect(SupportConversation.fromJson({...base, 'status': 0}).unread, 0);
        expect(
          () => SupportConversation.fromJson({...base, 'status': 7}),
          throwsFormatException,
        );
      },
    );
  });

  group('SupportState.fromJson', () {
    test('reads the settings and the conversation', () {
      final s = SupportState.fromJson({
        'enabled': true,
        'callCenterPhone': ' +7 700 000 00 00 ',
        'workingHours': 'Пн–Пт 9:00–18:00',
        'maxLength': 2000,
        'conversation': {
          'idEnc': 'C1',
          'status': 0,
          'startedAt': '2026-12-10T09:00:00Z',
          'lastMessageAt': '2026-12-10T09:05:00Z',
          'unread': 2,
        },
      });
      expect(s.enabled, isTrue);
      expect(s.callCenterPhone, '+7 700 000 00 00');
      expect(s.unread, 2);
    });

    test('without a conversation there is nothing unread; only an explicit false turns the chat off', () {
      final on = SupportState.fromJson({
        'callCenterPhone': '',
        'workingHours': '',
      });
      expect(on.enabled, isTrue);
      expect(on.unread, 0);
      expect(on.maxLength, 2000);
      expect(SupportState.fromJson({'enabled': false}).enabled, isFalse);
    });
  });

  group('SupportThread and SupportSendResult', () {
    test('a thread keeps the lines in the order sent and the older flag', () {
      final t = SupportThread.fromJson({
        'conversation': null,
        'hasOlder': true,
        'messages': [
          {'idEnc': 'a', 'kind': 0, 'text': '1', 'at': '2026-12-10T09:00:00Z'},
          {'idEnc': 'b', 'kind': 1, 'text': '2', 'at': '2026-12-10T09:01:00Z'},
        ],
      });
      expect(t.messages.map((m) => m.idEnc), ['a', 'b']);
      expect(t.hasOlder, isTrue);
      expect(t.conversation, isNull);
      expect(
        () => SupportThread.fromJson({'messages': 'x'}),
        throwsFormatException,
      );
    });

    test('a send result says whether it was a repeat', () {
      final r = SupportSendResult.fromJson({
        'message': {
          'idEnc': 'a',
          'kind': 0,
          'text': 't',
          'at': '2026-12-10T09:00:00Z',
        },
        'conversation': {
          'idEnc': 'C1',
          'status': 0,
          'startedAt': '2026-12-10T09:00:00Z',
          'lastMessageAt': '2026-12-10T09:00:00Z',
          'unread': 0,
        },
        'duplicate': true,
      });
      expect(r.duplicate, isTrue);
      expect(r.message.idEnc, 'a');
    });
  });
}
