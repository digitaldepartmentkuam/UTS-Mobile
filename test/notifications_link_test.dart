import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/notifications/application/notifications_lang.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_link.dart';

const _host = 'uts.kuam.kz';

NotificationTarget _resolve(String? link) =>
    resolveNotificationLink(link, trustedHost: _host);

void main() {
  group('resolveNotificationLink', () {
    test('empty, null and the inbox path lead to the inbox', () {
      expect(_resolve(null), isA<InboxTarget>());
      expect(_resolve('   '), isA<InboxTarget>());
      expect(_resolve('/home/notifications'), isA<InboxTarget>());
    });

    test('timetable paths lead to the schedule', () {
      expect(_resolve('/home/timetable/my'), isA<ScheduleTarget>());
      expect(_resolve('/home/timetable/student?s=abc'), isA<ScheduleTarget>());
      expect(_resolve('/home/timetable'), isA<ScheduleTarget>());
    });

    test(
      'the support path leads to the support screen — only that exact path',
      () {
        expect(_resolve('/home/support'), isA<SupportTarget>());
        expect(_resolve('/home/support?x=1'), isA<SupportTarget>());
        // The call center's desk is a web page; the app has no use for it.
        expect(_resolve('/home/support/desk'), isA<InboxTarget>());
        expect(_resolve('/home/support/desk?c=abc'), isA<InboxTarget>());
        expect(_resolve('/home/supportive'), isA<InboxTarget>());
      },
    );

    test('the student\'s dormitory path leads to the dormitory screen', () {
      expect(_resolve('/home/dormitories/my'), isA<DormitoryTarget>());
      // The wardens' pages are on the site only.
      expect(_resolve('/home/dormitories/movements'), isA<InboxTarget>());
      expect(_resolve('/home/dormitories'), isA<InboxTarget>());
    });

    test('other /home paths have no screen yet and stay in the inbox', () {
      for (final link in [
        '/home/tasks/my',
        '/home/tests/mine',
        '/home/events/event?e=1',
        '/home/clubs/my-clubs',
        '/home/kpi/periods',
        '/home',
      ]) {
        expect(_resolve(link), isA<InboxTarget>(), reason: link);
      }
    });

    test('a university https address opens in the browser', () {
      final target = _resolve('https://uts.kuam.kz/checkin?x=1');
      expect(target, isA<ExternalTarget>());
      expect((target as ExternalTarget).uri.host, _host);
      expect(_resolve('https://UTS.KUAM.KZ/a'), isA<ExternalTarget>());
    });

    test('a non-/home path becomes an address on the university host', () {
      final target = _resolve('/event-guest/abc');
      expect(target, isA<ExternalTarget>());
      expect(
        (target as ExternalTarget).uri.toString(),
        'https://uts.kuam.kz/event-guest/abc',
      );
    });

    test('foreign hosts, lookalikes, other schemes and tricks are ignored', () {
      for (final link in [
        'https://evil.example/phish',
        'https://uts.kuam.kz.evil.example/x',
        'https://evil.example/uts.kuam.kz',
        'https://user@evil.example/x',
        'https://uts.kuam.kz@evil.example/x',
        'http://uts.kuam.kz/x',
        'javascript:alert(1)',
        'intent://scan/#Intent;scheme=zxing;end',
        '//evil.example/x',
        'file:///etc/passwd',
      ]) {
        expect(_resolve(link), isA<InboxTarget>(), reason: link);
      }
    });
  });

  group('notificationsServerLang', () {
    test('maps the app language to the server language', () {
      expect(notificationsServerLang('kk'), 'kz');
      expect(notificationsServerLang('en'), 'en');
      expect(notificationsServerLang('ru'), 'ru');
      expect(notificationsServerLang(null), 'ru');
      expect(notificationsServerLang('de'), 'ru');
    });
  });
}
