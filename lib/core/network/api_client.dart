import 'dart:math';
import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/config/app_config.dart';

import 'session_coordinator.dart';
import 'token_store.dart';
import 'api_handler.dart';

enum RefreshStatus {
  success,
  expired,
  temporary,
  superseded,
  recoveryRequired,
  stale,
  noSession,
  invalidResponse,
  storageFailure,
}

class RefreshResult {
  const RefreshResult(this.status, {this.tokens, this.error});
  final RefreshStatus status;
  final TokenRecord? tokens;
  final DioException? error;
  bool get isSuccess => status == RefreshStatus.success;
}

/// The existing transport owns rotation; coordination is shared across clients.
class ApiClient {
  ApiClient({
    TokenStore? tokenStore,
    SessionCoordinator? coordinator,
    Dio? refreshDio,
    Duration? repeatWindow,
  }) : tokenStore = tokenStore ?? SecureTokenStore(),
       coordinator = coordinator ?? SessionCoordinator.process,
       _refreshDio = refreshDio ?? Dio(_baseOptions()),
       repeatWindow =
           repeatWindow ??
           const Duration(seconds: AppConfig.refreshRepeatSeconds) {
    generation = this.coordinator.generation;
    dio = Dio(_baseOptions());
    dio.interceptors.add(_authInterceptor());
    _clients[_context] = (_clients[_context] ?? 0) + 1;
    _generationSubscription = this.coordinator.generations.listen((_) {
      if (!_isCurrent) {
        _accessToken = null;
        _evict(_context);
        unawaited(_generationSubscription.cancel());
      }
    });
  }

  late final Dio dio;
  final Dio _refreshDio;
  final TokenStore tokenStore;
  final SessionCoordinator coordinator;
  final Duration repeatWindow;
  late final int generation;
  String? _accessToken;
  int? _clearGeneration;
  bool _clearCompleted = false;
  bool _disposed = false;
  bool get _isCurrent => !_disposed && coordinator.isCurrent(generation);
  late final StreamSubscription<int> _generationSubscription;
  (Object, SessionCoordinator, int) get _context =>
      (tokenStore.scope, coordinator, generation);
  static final Map<(Object, SessionCoordinator, int), Future<RefreshResult>>
  _flights = {};
  static final Map<
    (Object, SessionCoordinator, int),
    (TokenRecord, TokenRecord)
  >
  _pendingCommits = {};
  static final Map<(Object, SessionCoordinator, int), DateTime> _notBefore = {};
  static final Map<(Object, SessionCoordinator, int), int> _failures = {};
  static final Map<(Object, SessionCoordinator, int), DioException>
  _deferredErrors = {};
  static final Map<(Object, SessionCoordinator, int), TokenRecord>
  _activeTokens = {};

  void _useRecord(TokenRecord record) {
    if (!_isCurrent) return;
    _activeTokens[_context] = record;
    setAccessToken(record.accessToken);
  }

  static BaseOptions _baseOptions() => BaseOptions(
    baseUrl: AppConfig.apiBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 15),
    headers: const {'Accept': 'application/json'},
  );

  void setAccessToken(String token) {
    if (!_isCurrent) return;
    if (token.isEmpty) throw ArgumentError('Empty access token');
    _accessToken = token;
  }

  bool get hasAccessToken => _accessToken?.isNotEmpty == true;

  Future<TokenRecord?> readTokens() =>
      coordinator.runStorage<TokenRecord?>(generation, tokenStore.readRecord);
  Future<bool> hasRefreshToken() async =>
      (await readTokens())?.refreshToken.isNotEmpty == true && _isCurrent;

  Future<void> acceptTokens({
    required String accessToken,
    required String refreshToken,
    TokenRecord? record,
  }) async {
    final old = await readTokens();
    if (!_isCurrent) return;
    final next =
        (record ??
                TokenRecord(
                  accessToken: accessToken,
                  refreshToken: refreshToken,
                ))
            .atVersion((old?.version ?? 0) + 1);
    await coordinator.runStorage(
      generation,
      () => tokenStore.beginSession(next),
    );
    if (!_isCurrent) return;
    _pendingCommits.remove(_context);
    _notBefore.remove(_context);
    _deferredErrors.remove(_context);
    _useRecord(next);
  }

  Interceptor _authInterceptor() => InterceptorsWrapper(
    onRequest: (options, handler) {
      if (!_isCurrent) {
        handler.reject(_staleRequest(options));
        return;
      }
      options.extra[sessionGenerationExtraKey] = generation;
      final policy = options.extra[sessionPolicyExtraKey];
      if (policy == SessionRequestPolicy.protected ||
          policy == SessionRequestPolicy.logout) {
        final active = _activeTokens[_context];
        if (active != null) {
          _accessToken = active.accessToken;
        }
        if (hasAccessToken) {
          options.headers['Authorization'] = 'Bearer $_accessToken';
        }
      }
      handler.next(options);
    },
    onResponse: (response, handler) {
      if (!_isCurrent) {
        handler.reject(_staleRequest(response.requestOptions));
        return;
      }
      handler.next(response);
    },
    onError: (error, handler) async {
      final request = error.requestOptions;
      final policy = request.extra[sessionPolicyExtraKey];
      if (!_isCurrent ||
          error.response?.statusCode != 401 ||
          (policy != SessionRequestPolicy.protected &&
              policy != SessionRequestPolicy.logout)) {
        handler.next(error);
        return;
      }
      final code = ApiErrorDetails(error.response?.data).code;
      if (code == 'session_ended' || code == 'refresh_invalid') {
        coordinator.reportUnauthorized(generation);
        handler.next(error);
        return;
      }
      final latest = _activeTokens[_context];
      if (latest != null) _accessToken = latest.accessToken;
      final usedToken = request.headers['Authorization'];
      final obsolete = hasAccessToken && usedToken != 'Bearer $_accessToken';
      if (request.extra['uts.auth.retried'] == true) {
        if (obsolete) {
          handler.reject(_staleRequest(request));
        } else {
          coordinator.reportUnauthorized(generation);
          handler.next(error);
        }
        return;
      }
      final result = obsolete
          ? RefreshResult(RefreshStatus.success, tokens: latest)
          : await refreshAccessToken();
      if (!_isCurrent) {
        handler.reject(_staleRequest(request));
        return;
      }
      if (!result.isSuccess || !hasAccessToken) {
        if (result.status == RefreshStatus.expired ||
            result.status == RefreshStatus.noSession) {
          coordinator.reportUnauthorized(generation);
          handler.next(error);
        } else {
          handler.next(
            result.error?.copyWith(requestOptions: request) ??
                DioException(
                  requestOptions: request,
                  type: DioExceptionType.connectionError,
                  error: result,
                ),
          );
        }
        return;
      }
      final body = request.data;
      if (body is FormData &&
          request.extra[replayableMultipartExtraKey] != true) {
        handler.next(error);
        return;
      }
      try {
        handler.resolve(
          await dio.fetch<dynamic>(
            request.copyWith(
              data: body is FormData ? body.clone() : body,
              headers: {
                ...request.headers,
                'Authorization': 'Bearer $_accessToken',
              },
              extra: {...request.extra, 'uts.auth.retried': true},
            ),
          ),
        );
      } on DioException catch (retryError) {
        handler.next(retryError);
      }
    },
  );

  Future<RefreshResult> restoreAccessToken() async {
    try {
      final record = await readTokens();
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      if (record == null) return const RefreshResult(RefreshStatus.noSession);
      if (record.refreshExpiresAt?.isBefore(DateTime.now().toUtc()) == true) {
        return _expired();
      }
      if (record.pendingSince != null ||
          _pendingCommits.containsKey(_context)) {
        final recovery = await refreshAccessToken();
        if (recovery.isSuccess ||
            recovery.status == RefreshStatus.expired ||
            !record.hasUsableAccess) {
          return recovery;
        }
        // A temporary recovery failure does not invalidate an existing access JWT.
      }
      if (record.hasUsableAccess) {
        _useRecord(record);
        return RefreshResult(RefreshStatus.success, tokens: record);
      }
      return await refreshAccessToken();
    } catch (_) {
      return const RefreshResult(RefreshStatus.storageFailure);
    }
  }

  Future<RefreshResult> refreshAccessToken() async {
    if (!_isCurrent) {
      return const RefreshResult(RefreshStatus.stale);
    }
    final key = _context;
    final future = _flights.putIfAbsent(key, () => _refreshOnce());
    try {
      final result = await future;
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      if (result.isSuccess) {
        final current = await readTokens();
        if (!_isCurrent ||
            current?.refreshToken != result.tokens?.refreshToken ||
            current?.version != result.tokens?.version) {
          return const RefreshResult(RefreshStatus.stale);
        }
        _useRecord(result.tokens!);
      }
      return result;
    } catch (_) {
      return const RefreshResult(RefreshStatus.storageFailure);
    } finally {
      if (identical(_flights[key], future)) _flights.remove(key);
    }
  }

  RefreshResult _expired() {
    coordinator.reportUnauthorized(generation);
    return const RefreshResult(RefreshStatus.expired);
  }

  Future<RefreshResult> _commit(TokenRecord old, TokenRecord next) async {
    final saved = await coordinator.runStorage<TokenRecord>(
      generation,
      () async {
        final current = await tokenStore.readRecord();
        if (current == null) return old;
        if (current.refreshToken != old.refreshToken ||
            current.version != old.version) {
          return current;
        }
        await tokenStore.writeRecord(next);
        return next;
      },
    );
    if (!_isCurrent) {
      return const RefreshResult(RefreshStatus.stale);
    }
    if (saved == null || identical(saved, old)) {
      return const RefreshResult(RefreshStatus.stale);
    }
    _pendingCommits.remove(_context);
    _notBefore.remove(_context);
    _failures.remove(_context);
    _deferredErrors.remove(_context);
    return RefreshResult(RefreshStatus.success, tokens: saved);
  }

  Future<RefreshResult> _refreshOnce() async {
    try {
      final old = await readTokens();
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      if (old == null) return const RefreshResult(RefreshStatus.noSession);
      final pending = _pendingCommits[_context];
      if (pending != null) return await _commit(pending.$1, pending.$2);
      if (old.refreshExpiresAt != null &&
          !old.refreshExpiresAt!.isAfter(DateTime.now().toUtc())) {
        return _expired();
      }
      if (_notBefore[_context]?.isAfter(DateTime.now().toUtc()) == true) {
        return RefreshResult(
          RefreshStatus.temporary,
          error: _deferredErrors[_context],
        );
      }
      return await _sendRefresh(old, supersededRetry: false);
    } catch (_) {
      return const RefreshResult(RefreshStatus.storageFailure);
    }
  }

  bool _canRecover(TokenRecord record) {
    final since = record.pendingSince;
    if (since == null ||
        record.recoveryAttempted ||
        repeatWindow <= Duration.zero) {
      return false;
    }
    final elapsed = DateTime.now().toUtc().difference(since);
    return !elapsed.isNegative &&
        elapsed + const Duration(seconds: 2) < repeatWindow;
  }

  Future<RefreshResult> _sendRefresh(
    TokenRecord old, {
    required bool supersededRetry,
  }) async {
    final recovering = old.pendingSince != null;
    if (recovering && !_canRecover(old)) {
      return const RefreshResult(RefreshStatus.recoveryRequired);
    }
    final started = old.pendingSince ?? DateTime.now().toUtc();
    final journal = old.pending(started, attempted: recovering);
    // Never send a rotating credential before the uncertainty marker is durable.
    final saved = await coordinator.runStorage<TokenRecord?>(
      generation,
      () async {
        final current = await tokenStore.readRecord();
        if (current == null ||
            current.refreshToken != old.refreshToken ||
            current.version != old.version) {
          return current;
        }
        await tokenStore.writeRecord(journal);
        return journal;
      },
    );
    if (!_isCurrent) {
      return const RefreshResult(RefreshStatus.stale);
    }
    if (!identical(saved, journal)) {
      return saved?.hasUsableAccess == true
          ? RefreshResult(RefreshStatus.success, tokens: saved)
          : const RefreshResult(RefreshStatus.superseded);
    }
    try {
      // Recheck after durable journal I/O: it may have consumed the whole window.
      final budget = recovering
          ? started
                .add(repeatWindow)
                .subtract(const Duration(seconds: 2))
                .difference(DateTime.now().toUtc())
          : const Duration(seconds: 45);
      if (budget <= Duration.zero) {
        return const RefreshResult(RefreshStatus.recoveryRequired);
      }
      final timeout = Duration(milliseconds: min(15000, budget.inMilliseconds));
      final cancel = CancelToken();
      final request =
          Options(
              method: 'POST',
              sendTimeout: timeout,
              receiveTimeout: timeout,
            ).compose(
              _refreshDio.options,
              '/api/auth/mobile/refresh',
              data: {'refreshToken': old.refreshToken},
              cancelToken: cancel,
            )
            ..connectTimeout = timeout;
      final response = await _refreshDio
          .fetch<Map<String, dynamic>>(request)
          .timeout(
            budget,
            onTimeout: () {
              cancel.cancel('Refresh deadline exceeded');
              throw DioException(
                requestOptions: request,
                type: DioExceptionType.receiveTimeout,
                error: 'Refresh deadline exceeded',
              );
            },
          );
      final next = TokenRecord.fromResponse(response.data)
          .atVersion(old.version + 1);
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      _pendingCommits[_context] = (old, next);
      return await _commit(old, next);
    } on DioException catch (error) {
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      final details = ApiErrorDetails(
        error.response?.data,
        error.response?.headers,
      );
      final code = details.code;
      if (code == 'refresh_invalid' ||
          code == 'session_ended' ||
          error.response?.statusCode == 401) {
        return _expired();
      }
      if (error.response?.statusCode == 409 && code == 'refresh_superseded') {
        final newest = await readTokens();
        if (newest != null && newest.refreshToken != old.refreshToken) {
          if (newest.hasUsableAccess) {
            return RefreshResult(RefreshStatus.success, tokens: newest);
          }
          if (!supersededRetry) {
            return _sendRefresh(newest, supersededRetry: true);
          }
        }
        return RefreshResult(RefreshStatus.superseded, error: error);
      }
      if (error.response == null ||
          ((error.response?.statusCode ?? 0) >= 500 &&
              code != 'mobile_signin_unavailable')) {
        if (_canRecover(journal)) {
          return _sendRefresh(journal, supersededRetry: supersededRetry);
        }
        return RefreshResult(RefreshStatus.recoveryRequired, error: error);
      }
      // Throttle/unavailability responses retain credentials and defer retry.
      await coordinator.runStorage(generation, () async {
        final current = await tokenStore.readRecord();
        if (current?.refreshToken == old.refreshToken &&
            current?.version == old.version) {
          await tokenStore.writeRecord(old.atVersion(old.version));
        }
      });
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      final failures = (_failures[_context] ?? 0) + 1;
      _failures[_context] = failures;
      _notBefore[_context] = DateTime.now().toUtc().add(
        Duration(
          milliseconds: max(
            (details.retryAfter ?? 0) * 1000,
            min(30000, 1000 * (1 << min(failures - 1, 5))) +
                Random().nextInt(250),
          ),
        ),
      );
      _deferredErrors[_context] = error;
      return RefreshResult(RefreshStatus.temporary, error: error);
    } on FormatException {
      return const RefreshResult(RefreshStatus.invalidResponse);
    }
  }

  Future<bool> clearSession() async {
    _accessToken = null;
    if (_clearCompleted) return false;
    if (_clearGeneration != null && !coordinator.isCurrent(_clearGeneration!)) {
      return false;
    }
    final next = _clearGeneration ?? coordinator.advance(generation);
    if (next == null) return false;
    _clearGeneration = next;
    _evict(_context);
    await coordinator.runStorage(next, tokenStore.clearRefreshToken);
    _clearCompleted = true;
    return true;
  }

  DioException _staleRequest(RequestOptions request) => DioException(
    requestOptions: request,
    type: DioExceptionType.cancel,
    error: 'Expired session generation',
  );

  static final Map<(Object, SessionCoordinator, int), int> _clients = {};

  static void _evict((Object, SessionCoordinator, int) key) {
    _flights.remove(key);
    _pendingCommits.remove(key);
    _notBefore.remove(key);
    _failures.remove(key);
    _deferredErrors.remove(key);
    _activeTokens.remove(key);
    _clients.remove(key);
  }

  @visibleForTesting
  static int debugRetainedEntries(
    SessionCoordinator coordinator, {
    int? generation,
  }) {
    final keys = {
      ..._flights.keys,
      ..._pendingCommits.keys,
      ..._notBefore.keys,
      ..._failures.keys,
      ..._deferredErrors.keys,
      ..._activeTokens.keys,
      ..._clients.keys,
    };
    return keys
        .where(
          (key) =>
              identical(key.$2, coordinator) &&
              (generation == null || key.$3 == generation),
        )
        .length;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _accessToken = null;
    unawaited(_generationSubscription.cancel());
    final count = (_clients[_context] ?? 1) - 1;
    if (count <= 0) {
      _evict(_context);
    } else {
      _clients[_context] = count;
    }
    dio.close(force: true);
    _refreshDio.close(force: true);
  }
}
