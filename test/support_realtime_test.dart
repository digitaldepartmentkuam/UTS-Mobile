import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/support/data/notifications_realtime.dart';

void main() {
  test('SignalR authenticates by header, handles frames and reconnects', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final sockets = <WebSocket>[];
    final handshakes = <Object>[];
    server.listen((request) async {
      expect(request.uri.path, '/hubs/notifications');
      expect(request.uri.query, isEmpty);
      expect(
        request.headers.value(HttpHeaders.authorizationHeader),
        'Bearer test-token',
      );
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      socket.listen((frame) {
        final packet = jsonDecode((frame as String).split('\x1e').first) as Map;
        if (packet['protocol'] == 'json') {
          handshakes.add(packet);
          socket.add('{}\x1e');
        }
      });
    });
    var current = true;
    final live = NotificationsRealtime(
      endpoint: Uri.parse('ws://127.0.0.1:${server.port}/hubs/notifications'),
      accessToken: () async => 'test-token',
      isCurrent: () => current,
      retryDelay: const Duration(milliseconds: 10),
    );
    var events = 0;
    final sub = live.events.listen((_) => events++);
    addTearDown(() async {
      live.dispose();
      await sub.cancel();
      for (final socket in sockets) {
        await socket.close();
      }
      await server.close(force: true);
    });
    Future<void> until(bool Function() done) async {
      final deadline = DateTime.now().add(const Duration(seconds: 3));
      while (!done() && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(done(), isTrue);
    }

    await until(() => events == 1);
    expect(handshakes.single, {'protocol': 'json', 'version': 1});
    sockets.last.add('{"type":1,"target":"cou');
    sockets.last.add(
      'nt","arguments":[]}\x1e{"type":1,"target":"arrived","arguments":[]}\x1e',
    );
    await until(() => events == 3);
    sockets.last.add('{"type":7}\x1e');
    await until(() => events == 4 && sockets.length == 2);
    current = false;
    sockets.last.add('{"type":1,"target":"arrived","arguments":[]}\x1e');
    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(events, 4);
    live.dispose();
  });
}
