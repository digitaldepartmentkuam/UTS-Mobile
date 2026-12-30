import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/notifications/domain/notification_models.dart';

Map<String, dynamic> _item({Map<String, dynamic> extra = const {}}) => {
  'notificationID_Enc': 'enc-1',
  'category': 7,
  'type': 'timetable.class.cancelled',
  'title': 'Занятие отменено',
  'text': 'Физика, 25.11',
  'link': '/home/timetable/my',
  'priority': 1,
  'isEmergency': false,
  'needsConfirmation': false,
  'confirmedAt': null,
  'readAt': null,
  'at': '2026-11-24T08:30:00Z',
  'count': 1,
  'announcementID_Enc': null,
  'from': null,
  ...extra,
};

void main() {
  group('AppNotification.fromJson', () {
    test('parses the server DTO', () {
      final n = AppNotification.fromJson(_item());
      expect(n.idEnc, 'enc-1');
      expect(n.category, NotificationCategory.timetable);
      expect(n.isHigh, isTrue);
      expect(n.isRead, isFalse);
      expect(n.awaitsConfirmation, isFalse);
      expect(n.link, '/home/timetable/my');
      expect(n.at.isUtc, isTrue);
      expect(n.from, isNull);
    });

    test('tracks acknowledgement and read state', () {
      final n = AppNotification.fromJson(
        _item(
          extra: {
            'needsConfirmation': true,
            'announcementID_Enc': 'a-1',
            'from': 'Деканат',
            'count': 3,
          },
        ),
      );
      expect(n.awaitsConfirmation, isTrue);
      expect(n.count, 3);
      expect(n.from, 'Деканат');
      final confirmed = n.copyWith(
        confirmedAt: DateTime.utc(2026, 11, 24),
        readAt: DateTime.utc(2026, 11, 24),
      );
      expect(confirmed.awaitsConfirmation, isFalse);
      expect(confirmed.isRead, isTrue);
    });

    test('an unknown category does not break parsing', () {
      final n = AppNotification.fromJson(_item(extra: {'category': 99}));
      expect(n.category, isNull);
      expect(n.categoryId, 99);
    });

    test('a broken item is rejected', () {
      expect(
        () =>
            AppNotification.fromJson(_item(extra: {'notificationID_Enc': ''})),
        throwsFormatException,
      );
      expect(
        () => AppNotification.fromJson(_item(extra: {'at': null})),
        throwsFormatException,
      );
    });
  });

  test('InboxPage and InboxCount parse', () {
    final page = InboxPage.fromJson({
      'items': [
        _item(),
        _item(extra: {'notificationID_Enc': 'enc-2'}),
      ],
      'total': 5,
      'unread': 2,
      'needConfirm': 1,
    });
    expect(page.items.map((e) => e.idEnc), ['enc-1', 'enc-2']);
    expect(page.total, 5);
    expect(page.unread, 2);
    expect(page.needConfirm, 1);

    final count = InboxCount.fromJson({
      'unread': 4,
      'needConfirm': 0,
      'pollSeconds': 60,
    });
    expect(count.unread, 4);
    expect(count.pollSeconds, 60);
  });

  group('NotificationPrefs', () {
    final json = {
      'muted': [1, 2],
      'categories': [for (var i = 0; i <= 12; i++) i],
      'unmutable': [9],
      'pushMode': 1,
      'quietEnabled': true,
      'quietFrom': 1320,
      'quietTo': 480,
      'digestHour': 19,
      'pushDevices': 2,
    };

    test('parses the shared settings', () {
      final p = NotificationPrefs.fromJson(json);
      expect(p.isMuted(1), isTrue);
      expect(p.isMuted(0), isFalse);
      expect(p.canMute(9), isFalse);
      expect(p.canMute(0), isTrue);
      expect(p.pushMode, PushMode.digest);
      expect(p.quietFrom, 1320);
      expect(p.digestHour, 19);
      expect(p.pushDevices, 2);
      expect(p.categories.length, 13);
    });

    test('every server category id has an app counterpart', () {
      for (var id = 0; id <= 14; id++) {
        expect(NotificationCategory.fromId(id), isNotNull, reason: '$id');
      }
      expect(NotificationCategory.fromId(16), NotificationCategory.dormitories);
      expect(NotificationCategory.values.length, 16);
      expect(NotificationCategory.fromId(13), NotificationCategory.support);
      // A section the server adds later is not a crash: it simply has no counterpart yet.
      expect(NotificationCategory.fromId(14), NotificationCategory.documents);
      expect(NotificationCategory.fromId(15), isNull);
    });

    test('the Support section cannot be switched off, as the server says', () {
      final p = NotificationPrefs.fromJson({
        ...json,
        'categories': [for (var i = 0; i <= 13; i++) i],
        'unmutable': [9, 13],
      });
      expect(p.categories.length, 14);
      expect(p.canMute(13), isFalse);
      expect(p.canMute(7), isTrue);
    });

    test('copyWith keeps the rest', () {
      final p = NotificationPrefs.fromJson(json)
          .copyWith(muted: {3}, pushMode: PushMode.off);
      expect(p.muted, {3});
      expect(p.pushMode, PushMode.off);
      expect(p.quietTo, 480);
      expect(p.unmutable, {9});
    });

    test('unknown push mode falls back to instant', () {
      expect(PushMode.fromId(42), PushMode.instant);
      expect(PushMode.fromId(2), PushMode.off);
    });
  });
}
