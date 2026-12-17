import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Existing NotificationsHub, JSON protocol over WebSockets (skip negotiation).
/// Events are invalidations only; all account data is read through REST.
class NotificationsRealtime {
  NotificationsRealtime({
    required this.endpoint,
    required this.accessToken,
    required this.isCurrent,
    this.retryDelay = const Duration(seconds: 5),
  });
  final Uri endpoint;
  final Future<String?> Function() accessToken;
  final bool Function() isCurrent;
  final Duration retryDelay;
  final _client = _WebSocketHttpClient();
  late final _events = StreamController<void>.broadcast(onListen: _connect);
  Stream<void> get events => _events.stream;
  WebSocket? _socket;
  Timer? _retry, _heartbeat, _handshakeTimeout;
  bool _disposed = false, _connecting = false;

  Future<void> _connect() async {
    if (_disposed || _connecting || !isCurrent()) return;
    _connecting = true;
    try {
      final token = await accessToken();
      if (_disposed || !isCurrent()) return;
      if (token == null || token.isEmpty) {
        _scheduleRetry();
        return;
      }
      var timedOut = false;
      final socket =
          await WebSocket.connect(
                endpoint.toString(),
                headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
                customClient: _client,
              )
              .then((socket) {
                if (timedOut) unawaited(socket.close());
                return socket;
              })
              .timeout(
                const Duration(seconds: 10),
                onTimeout: () {
                  timedOut = true;
                  throw const SocketException('Realtime timeout');
                },
              );
      if (_disposed || !isCurrent()) {
        await socket.close();
        return;
      }
      _socket = socket;
      var buffer = '';
      var ready = false;
      socket.listen(
        (frame) {
          if (_disposed || !isCurrent()) return;
          try {
            buffer += frame is String ? frame : utf8.decode(frame as List<int>);
          } catch (_) {
            _disconnect(socket);
            return;
          }
          if (buffer.length > 256 * 1024) {
            _disconnect(socket);
            return;
          }
          var boundary = buffer.indexOf('\x1e');
          while (boundary >= 0) {
            final record = buffer.substring(0, boundary);
            buffer = buffer.substring(boundary + 1);
            try {
              final packet = jsonDecode(record) as Map;
              if (!ready) {
                if (packet.containsKey('error') || packet.containsKey('type')) {
                  _disconnect(socket);
                  return;
                }
                ready = true;
                _handshakeTimeout?.cancel();
                _events.add(null); // Re-read anything missed during reconnect.
              } else if (packet['type'] == 7) {
                _disconnect(socket);
                return;
              } else if (packet['type'] == 1 &&
                  (packet['target'] == 'count' ||
                      packet['target'] == 'arrived')) {
                _events.add(null);
              }
            } catch (_) {
              _disconnect(socket);
              return;
            }
            boundary = buffer.indexOf('\x1e');
          }
        },
        onError: (Object _) => _disconnect(socket),
        onDone: () => _disconnect(socket),
      );
      socket.add('${jsonEncode({'protocol': 'json', 'version': 1})}\x1e');
      _handshakeTimeout = Timer(
        const Duration(seconds: 10),
        () => _disconnect(socket),
      );
      _heartbeat = Timer.periodic(const Duration(seconds: 15), (_) {
        if (!_disposed && isCurrent() && ready) socket.add('{"type":6}\x1e');
      });
    } catch (_) {
      _scheduleRetry(); // REST polling remains available; never log credentials.
    } finally {
      _connecting = false;
    }
  }

  void _disconnect(WebSocket socket) {
    if (!identical(_socket, socket)) return;
    _socket = null;
    _heartbeat?.cancel();
    _handshakeTimeout?.cancel();
    unawaited(socket.close());
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (_disposed || !isCurrent() || _retry?.isActive == true) return;
    _retry = Timer(retryDelay, _connect);
  }

  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _heartbeat?.cancel();
    _handshakeTimeout?.cancel();
    final socket = _socket;
    _socket = null;
    if (socket != null) unawaited(socket.close());
    _client.close(force: true);
    unawaited(_events.close());
  }
}

/// WebSocket.connect delegates the HTTP upgrade to openUrl. Disable redirects
/// on that request before the SDK attaches its Authorization header.
class _WebSocketHttpClient implements HttpClient {
  final _inner = HttpClient();

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final request = await _inner.openUrl(method, url);
    return request..followRedirects = false;
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
