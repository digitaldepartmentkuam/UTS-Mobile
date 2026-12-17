import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/support/data/notifications_realtime.dart';

void main() {
  group('UTS-05: WebSocket security', () {
    test('does not follow WebSocket redirects', () async {
      final target = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

      final source = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

      var targetRequests = 0;
      final sourceReceived = Completer<String?>();

      target.listen((request) async {
        targetRequests++;
        request.response.statusCode = 403;
        await request.response.close();
      });

      source.listen((request) async {
        request.response.statusCode = 302;
        request.response.headers.set(
          HttpHeaders.locationHeader,
          'http://127.0.0.1:${target.port}/redirected',
        );

        await request.response.close();

        if (!sourceReceived.isCompleted) {
          sourceReceived.complete(
            request.headers.value(HttpHeaders.authorizationHeader),
          );
        }
      });

      final realtime = NotificationsRealtime(
        endpoint: Uri.parse('ws://127.0.0.1:${source.port}/hubs/notifications'),
        accessToken: () async => 'test-token',
        isCurrent: () => true,
        retryDelay: const Duration(minutes: 1),
      );

      final subscription = realtime.events.listen((_) {});

      try {
        expect(
          await sourceReceived.future.timeout(const Duration(seconds: 5)),
          'Bearer test-token',
        );

        await Future<void>.delayed(const Duration(milliseconds: 500));

        expect(targetRequests, 0);
      } finally {
        realtime.dispose();
        await subscription.cancel();
        await source.close(force: true);
        await target.close(force: true);
      }
    });

    test('normal WebSocket handshake remains functional', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

      final received = Completer<String?>();
      WebSocket? socket;

      server.listen((request) async {
        final authorization = request.headers.value(
          HttpHeaders.authorizationHeader,
        );

        socket = await WebSocketTransformer.upgrade(request);

        if (!received.isCompleted) {
          received.complete(authorization);
        }

        socket!.listen((message) {
          socket!.add('{}\x1e');
        });
      });

      final realtime = NotificationsRealtime(
        endpoint: Uri.parse('ws://127.0.0.1:${server.port}/hubs/notifications'),
        accessToken: () async => 'test-token',
        isCurrent: () => true,
      );

      try {
        await realtime.events.first.timeout(const Duration(seconds: 5));

        expect(await received.future, 'Bearer test-token');
      } finally {
        realtime.dispose();
        await socket?.close();
        await server.close(force: true);
      }
    });
  });
}
