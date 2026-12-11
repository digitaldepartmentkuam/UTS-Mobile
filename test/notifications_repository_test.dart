import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/notifications/data/api_notifications_repository.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_models.dart';
import 'package:flutter_application_1/features/notifications/domain/notifications_repository.dart';

class _Reply {
  const _Reply(this.status, this.body);
  final int status;
  final Object? body;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.replies);
  final List<_Reply> replies;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = replies.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _ok(Object? data) => {
  'success': true,
  'status': 200,
  'data': data,
};

(ApiNotificationsRepository, _Adapter) _repo(List<_Reply> replies) {
  final adapter = _Adapter(replies);
  final dio = Dio(BaseOptions(baseUrl: 'https://uts.test'))
    ..httpClientAdapter = adapter;
  return (ApiNotificationsRepository(ApiHandler(dio)), adapter);
}

const _item = {
  'notificationID_Enc': 'n1',
  'category': 7,
  'type': 'timetable.class.moved',
  'title': 'Занятие перенесено',
  'text': 'Физика',
  'at': '2026-11-24T08:00:00Z',
  'priority': 0,
};

void main() {
  test('list sends scope, category, paging and language', () async {
    final (repo, adapter) = _repo([
      _Reply(
        200,
        _ok({
          'items': [_item],
          'total': 1,
          'unread': 1,
          'needConfirm': 0,
        }),
      ),
    ]);
    final page = await repo.list(
      scope: NotificationScope.unread,
      category: NotificationCategory.timetable,
      page: 2,
      pageSize: 10,
      lang: 'kz',
    );
    expect(page.items.single.idEnc, 'n1');
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/notifications');
    expect(request.queryParameters, {
      'scope': 'unread',
      'category': 7,
      'page': 2,
      'pageSize': 10,
      'lang': 'kz',
    });
  });

  test('list omits the category when none is chosen', () async {
    final (repo, adapter) = _repo([
      _Reply(
        200,
        _ok({'items': [], 'total': 0, 'unread': 0, 'needConfirm': 0}),
      ),
    ]);
    await repo.list(lang: 'ru');
    expect(
      adapter.requests.single.queryParameters.containsKey('category'),
      isFalse,
    );
    expect(adapter.requests.single.queryParameters['scope'], 'all');
  });

  test('count, read, read-all and confirm hit the website endpoints', () async {
    final (repo, adapter) = _repo([
      _Reply(200, _ok({'unread': 3, 'needConfirm': 1, 'pollSeconds': 60})),
      _Reply(200, _ok(1)),
      _Reply(200, _ok(2)),
      _Reply(200, _ok(true)),
    ]);
    expect((await repo.count()).unread, 3);
    await repo.markRead(['a', 'b']);
    await repo.markAllRead(category: NotificationCategory.events);
    await repo.confirm('ann-1');

    expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
      'GET /api/notifications/count',
      'POST /api/notifications/read',
      'POST /api/notifications/read-all',
      'POST /api/notifications/confirm',
    ]);
    expect(adapter.requests[1].data, {
      'ids': ['a', 'b'],
    });
    expect(adapter.requests[2].data, {'category': 1});
    expect(adapter.requests[3].data, {'idEnc': 'ann-1'});
  });

  test('markRead with no ids sends nothing', () async {
    final (repo, adapter) = _repo([]);
    await repo.markRead(const []);
    expect(adapter.requests, isEmpty);
  });

  test('savePrefs sends only what changed', () async {
    final prefs = {
      'muted': [1],
      'categories': [0, 1, 9],
      'unmutable': [9],
      'pushMode': 2,
      'quietEnabled': false,
      'quietFrom': 1320,
      'quietTo': 480,
      'digestHour': 19,
      'pushDevices': 1,
    };
    final (repo, adapter) = _repo([_Reply(200, _ok(prefs))]);
    final saved = await repo.savePrefs(muted: {1}, pushMode: PushMode.off);
    expect(saved.pushMode, PushMode.off);
    expect(adapter.requests.single.data, {
      'muted': [1],
      'pushMode': 2,
    });
  });

  test('device registration sends token, platform and device key', () async {
    final (repo, adapter) = _repo([
      _Reply(200, _ok(true)),
      _Reply(200, _ok(1)),
    ]);
    await repo.registerDevice(
      token: 'tok',
      platform: 'android',
      deviceKey: 'dk',
      version: 11,
      locale: 'kz',
      appVersion: '1.0.0+1',
    );
    await repo.removeDevice('tok', deviceKey: 'dk', version: 12);
    expect(adapter.requests[0].path, '/api/notifications/push/device');
    expect(adapter.requests[0].data, {
      'token': 'tok',
      'platform': 'android',
      'deviceKey': 'dk',
      'version': 11,
      'locale': 'kz',
      'appVersion': '1.0.0+1',
    });
    expect(adapter.requests[1].path, '/api/notifications/push/device/remove');
    expect(adapter.requests[1].data, {
      'token': 'tok',
      'deviceKey': 'dk',
      'version': 12,
    });
  });

  test('test push reports whether a device accepted it', () async {
    final (repo, _) = _repo([
      _Reply(200, _ok(true)),
      _Reply(409, {'success': false, 'status': 409, 'message': 'no device'}),
    ]);
    expect(await repo.sendTestPush(), isTrue);
    expect(await repo.sendTestPush(), isFalse);
  });

  test(
    '401, 403, transport and malformed answers map to typed failures',
    () async {
      Future<NotificationsFailureKind> kind(_Reply reply) async {
        final (repo, _) = _repo([reply]);
        try {
          await repo.count();
          fail('expected a failure');
        } on NotificationsFailure catch (e) {
          return e.kind;
        }
      }

      expect(
        await kind(const _Reply(401, {})),
        NotificationsFailureKind.unauthorized,
      );
      expect(
        await kind(const _Reply(403, {})),
        NotificationsFailureKind.forbidden,
      );
      expect(
        await kind(const _Reply(500, {})),
        NotificationsFailureKind.network,
      );
      expect(
        await kind(_Reply(200, _ok('not an object'))),
        NotificationsFailureKind.invalid,
      );
      expect(
        await kind(
          const _Reply(200, {'success': false, 'status': 400, 'message': 'x'}),
        ),
        NotificationsFailureKind.invalid,
      );
    },
  );
}
