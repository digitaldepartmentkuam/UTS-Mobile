import 'dart:async';

import 'package:dio/dio.dart';

import 'api_handler.dart';

const appConfigPath = '/api/app/config';
const clientHeaderName = 'X-UTS-Client';
const _refreshPath = '/api/auth/mobile/refresh';

DateTime? parseApiUtcTime(Object? value) {
  if (value is! String || !RegExp(r'(?:Z|[+-]\d\d:?\d\d)$').hasMatch(value)) {
    return null;
  }
  return DateTime.tryParse(value)?.toUtc();
}

class MaintenanceRejection {
  const MaintenanceRejection(this.endsAt, this.message);

  final DateTime? endsAt;
  final String? message;
}

/// Shared by successive session-scoped clients. Uses elapsed time for request
/// fencing and Retry-After so wall-clock changes cannot extend either window.
class MaintenanceHttp {
  MaintenanceHttp({Duration Function()? elapsed})
    : elapsed = elapsed ?? _elapsedClock();

  static Duration Function() _elapsedClock() {
    final clock = Stopwatch()..start();
    return () => clock.elapsed;
  }

  static const _startedKey = 'uts.maintenance.started';
  final Duration Function() elapsed;
  final _events = StreamController<MaintenanceRejection>.broadcast(sync: true);
  final _retryAt = <(String, String), Duration>{};
  Duration? _ignoreBefore;

  Stream<MaintenanceRejection> get rejections => _events.stream;

  void confirmOpen() {
    _ignoreBefore = elapsed() + const Duration(seconds: 5);
  }

  DioException? prepare(RequestOptions request) {
    if (!_isApiUri(request.uri, request)) return null;
    final now = elapsed();
    request.extra[_startedKey] = now;
    if (_checksOwnRetry(request)) return null;
    final remaining = (_retryAt[_operation(request)] ?? now) - now;
    if (remaining <= Duration.zero) return null;
    final seconds = (remaining.inMicroseconds / Duration.microsecondsPerSecond)
        .ceil();
    return DioException.badResponse(
      statusCode: 503,
      requestOptions: request,
      response: Response<Object?>(
        requestOptions: request,
        statusCode: 503,
        headers: Headers.fromMap({
          'retry-after': ['$seconds'],
        }),
        data: const {
          'details': {'code': 'maintenance'},
        },
      ),
    );
  }

  void observe(Response<dynamic>? response, {ApiErrorDetails? details}) {
    if (response?.statusCode != 503 || _events.isClosed) return;
    final reply = response!;
    final request = reply.requestOptions;
    final started = request.extra[_startedKey] as Duration?;
    if (started == null || !_isApiUri(reply.realUri, request)) {
      return;
    }
    details ??= ApiErrorDetails(reply.data, reply.headers);
    if (details.code != 'maintenance') return;
    if (_ignoreBefore case final fence? when started <= fence) return;

    final retryAfter = details.retryAfter;
    if (retryAfter != null && retryAfter > 0 && !_checksOwnRetry(request)) {
      final now = elapsed();
      _retryAt.removeWhere((_, until) => until <= now);
      final operation = _operation(request);
      final retryAt = now + Duration(seconds: retryAfter);
      if (retryAt > (_retryAt[operation] ?? now)) {
        if (_retryAt.length >= 128 && !_retryAt.containsKey(operation)) {
          _retryAt.remove(_retryAt.keys.first);
        }
        _retryAt[operation] = retryAt;
      }
    }
    final body = reply.data;
    final maintenance = body is Map ? body['maintenance'] : null;
    final metadata = body is Map ? body['details'] : null;
    final message = body is Map ? body['message'] : null;
    _events.add(
      MaintenanceRejection(
        (maintenance is Map ? parseApiUtcTime(maintenance['endsAt']) : null) ??
            (metadata is Map ? parseApiUtcTime(metadata['endsAt']) : null),
        message is String && message.trim().isNotEmpty ? message : null,
      ),
    );
  }

  (String, String) _operation(RequestOptions request) =>
      (request.method, request.uri.path);

  bool _checksOwnRetry(RequestOptions request) =>
      request.uri.path == appConfigPath || request.uri.path == _refreshPath;

  bool _isApiUri(Uri uri, RequestOptions request) {
    final base = Uri.parse(request.baseUrl);
    return (base.scheme == 'https' || base.scheme == 'http') &&
        uri.scheme == base.scheme &&
        uri.host == base.host &&
        uri.port == base.port;
  }

  void dispose() => unawaited(_events.close());
}
