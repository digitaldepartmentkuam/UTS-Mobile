import 'dart:math';
import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/config/app_config.dart';

import 'session_coordinator.dart';
import 'token_store.dart';
import 'api_handler.dart';
import 'maintenance_http.dart';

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
  unconfirmedUnauthorized,
  loginUncertain,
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
    DateTime Function()? now,
    this._maintenanceHttp,
  }) : tokenStore = tokenStore ?? SecureTokenStore.forCurrentEnvironment(),
       coordinator = coordinator ?? SessionCoordinator.process,
       _refreshDio = refreshDio ?? Dio(_baseOptions()),
       _now = now ?? _utcNow,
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
  final DateTime Function() _now;
  final MaintenanceHttp? _maintenanceHttp;
  static DateTime _utcNow() => DateTime.now().toUtc();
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
    baseUrl: AppConfig.endpoints.api.origin,
    followRedirects: false,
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

  Future<TokenRecord?> markLoginPending() =>
      coordinator.runStorage<TokenRecord?>(generation, () async {
        final record = await tokenStore.readRecord();
        if (_isCurrent && record != null && !record.loginPending) {
          await tokenStore.writeRecord(record.withLoginPending(true));
        }
        return record;
      });

  Future<void> restoreRejectedLogin(TokenRecord? previous) async {
    if (previous == null || previous.loginPending) return;
    await coordinator.runStorage(generation, () async {
      final current = await tokenStore.readRecord();
      if (_isCurrent &&
          current?.loginPending == true &&
          current?.version == previous.version &&
          current?.refreshToken == previous.refreshToken) {
        await tokenStore.writeRecord(previous);
      }
    });
  }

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
      if (!_isApiRequest(options)) {
        handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.cancel,
            error: 'Untrusted API request origin',
          ),
        );
        return;
      }
      options.followRedirects = false;
      options.extra[sessionGenerationExtraKey] = generation;
      final policy = options.extra[sessionPolicyExtraKey];
      if (policy == SessionRequestPolicy.public) {
        options.headers.removeWhere((key, _) {
          final name = key.toLowerCase();
          return name == 'authorization' || name == 'cookie';
        });
      }
      final maintenanceBlock = _maintenanceHttp?.prepare(options);
      if (maintenanceBlock != null) {
        handler.reject(maintenanceBlock);
        return;
      }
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
      _maintenanceHttp?.observe(response);
      handler.next(response);
    },
    onError: (error, handler) async {
      final request = error.requestOptions;
      final policy = request.extra[sessionPolicyExtraKey];
      if (error.response?.data is ResponseBody) {
        error = await readApiStreamError(error);
      }
      if (_isCurrent) _maintenanceHttp?.observe(error.response);
      if (!_isCurrent ||
          error.response?.statusCode != 401 ||
          (policy != SessionRequestPolicy.protected &&
              policy != SessionRequestPolicy.logout)) {
        handler.next(error);
        return;
      }
      final code = ApiErrorDetails(error.response?.data).code;
      final latest = _activeTokens[_context];
      if (latest != null) _accessToken = latest.accessToken;
      final usedToken = request.headers['Authorization'];
      final obsolete = hasAccessToken && usedToken != 'Bearer $_accessToken';
      if (code == 'session_ended') {
        // Access rotation does not change the server session in this generation.
        coordinator.reportUnauthorized(generation);
        handler.next(error);
        return;
      }
      if (request.extra['uts.auth.retried'] == true) {
        if (obsolete) {
          handler.reject(_staleRequest(request));
        } else {
          handler.next(error);
        }
        return;
      }
      final result = obsolete
          ? RefreshResult(RefreshStatus.success, tokens: latest)
          : await refreshAccessToken(
              rejectedAuthorization: usedToken is String ? usedToken : null,
            );
      if (!_isCurrent) {
        handler.reject(_staleRequest(request));
        return;
      }
      if (request.extra[sessionNoAuthReplayExtraKey] == true) {
        // Preserve the refresh result, while recording that the operation
        // itself received a definitive 401 and was never replayed.
        handler.next(
          DioException(
            requestOptions: request,
            type: result.error?.type ?? error.type,
            response:
                result.isSuccess || result.status == RefreshStatus.noSession
                ? error.response
                : result.error?.response,
            error: result,
          ),
        );
        return;
      }
      if (!result.isSuccess || !hasAccessToken) {
        handler.next(
          DioException(
            requestOptions: request,
            type: result.error?.type ?? DioExceptionType.unknown,
            response: result.error?.response,
            error: result,
          ),
        );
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

  static bool _isApiRequest(RequestOptions options) {
    final api = AppConfig.endpoints.api;
    try {
      final uri = options.uri;
      return uri.scheme == api.scheme &&
          uri.host == api.host &&
          uri.port == api.port &&
          !uri.authority.contains('@');
    } on FormatException {
      return false;
    }
  }

  Future<RefreshResult> restoreAccessToken() async {
    try {
      final record = await readTokens();
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      if (record == null) return const RefreshResult(RefreshStatus.noSession);
      if (record.loginPending) {
        return const RefreshResult(RefreshStatus.loginUncertain);
      }
      if (!_pendingCommits.containsKey(_context) &&
          record.refreshExpiresAt?.isAfter(_now()) == false) {
        return await _expireIfCurrent(record);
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

  Future<RefreshResult> refreshAccessToken({
    String? rejectedAuthorization,
  }) async {
    if (!_isCurrent) {
      return const RefreshResult(RefreshStatus.stale);
    }
    final key = _context;
    final future = _flights.putIfAbsent(
      key,
      () => _refreshOnce(rejectedAuthorization),
    );
    try {
      final result = await future;
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      if (result.isSuccess) {
        final current = await readTokens();
        if (!_isCurrent ||
            current?.loginPending == true ||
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

  RefreshResult _expired([DioException? error]) {
    coordinator.reportUnauthorized(generation);
    return RefreshResult(RefreshStatus.expired, error: error);
  }

  Future<RefreshResult> _expireIfCurrent(
    TokenRecord old, [
    DioException? error,
  ]) async {
    final result = await coordinator.runStorage(generation, () async {
      final current = await tokenStore.readRecord();
      if (!_isCurrent || current == null || current.loginPending) {
        return const RefreshResult(RefreshStatus.stale);
      }
      if (current.version != old.version ||
          current.refreshToken != old.refreshToken) {
        return current.hasUsableAccess
            ? RefreshResult(RefreshStatus.success, tokens: current)
            : RefreshResult(RefreshStatus.superseded, error: error);
      }
      return _expired(error);
    });
    return result ?? const RefreshResult(RefreshStatus.stale);
  }

  Future<void> _restoreJournal(
    TokenRecord journal,
    TokenRecord previous,
  ) async {
    await coordinator.runStorage(generation, () async {
      final current = await tokenStore.readRecord();
      if (coordinator.isCurrent(generation) &&
          current?.version == journal.version &&
          current?.refreshToken == journal.refreshToken &&
          current?.loginPending == false &&
          current?.pendingSince == journal.pendingSince &&
          current?.recoveryAttempted == journal.recoveryAttempted) {
        await tokenStore.writeRecord(previous);
      }
    });
  }

  Future<RefreshResult> _commit(TokenRecord old, TokenRecord next) async {
    final saved = await coordinator.runStorage<TokenRecord>(
      generation,
      () async {
        final current = await tokenStore.readRecord();
        if (current == null || current.loginPending) return old;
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

  Future<RefreshResult> _refreshOnce(String? rejectedAuthorization) async {
    try {
      final old = await readTokens();
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      if (old == null) return const RefreshResult(RefreshStatus.noSession);
      if (old.loginPending) {
        return const RefreshResult(RefreshStatus.loginUncertain);
      }
      final pending = _pendingCommits[_context];
      if (pending != null) return await _commit(pending.$1, pending.$2);
      if (old.refreshExpiresAt != null &&
          !old.refreshExpiresAt!.isAfter(_now())) {
        return await _expireIfCurrent(old);
      }
      if (rejectedAuthorization != null &&
          old.pendingSince == null &&
          old.hasUsableAccess &&
          rejectedAuthorization != 'Bearer ${old.accessToken}') {
        return RefreshResult(RefreshStatus.success, tokens: old);
      }
      if (_notBefore[_context]?.isAfter(_now()) == true) {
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
    final elapsed = _now().difference(since);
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
    final started = old.pendingSince ?? _now();
    final journal = old.pending(started, attempted: recovering);
    // Never send a rotating credential before the uncertainty marker is durable.
    final saved = await coordinator.runStorage<TokenRecord?>(
      generation,
      () async {
        final current = await tokenStore.readRecord();
        if (current == null ||
            current.refreshToken != old.refreshToken ||
            current.version != old.version ||
            current.pendingSince != old.pendingSince ||
            current.recoveryAttempted != old.recoveryAttempted ||
            current.loginPending) {
          return current;
        }
        await tokenStore.writeRecord(journal);
        return journal;
      },
    );
    if (!_isCurrent) {
      if (identical(saved, journal) && coordinator.isCurrent(generation)) {
        await _restoreJournal(journal, old);
      }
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
                .difference(_now())
          : const Duration(seconds: 45);
      if (budget <= Duration.zero) {
        await _restoreJournal(journal, old);
        return const RefreshResult(RefreshStatus.recoveryRequired);
      }
      final timeout = Duration(milliseconds: min(15000, budget.inMilliseconds));
      final cancel = CancelToken();
      final request =
          Options(
              method: 'POST',
              followRedirects: false,
              sendTimeout: timeout,
              receiveTimeout: timeout,
            ).compose(
              _refreshDio.options.copyWith(
                baseUrl: AppConfig.endpoints.api.origin,
              ),
              '/api/auth/mobile/refresh',
              data: {'refreshToken': old.refreshToken},
              cancelToken: cancel,
            )
            ..connectTimeout = timeout;
      _maintenanceHttp?.prepare(request);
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
      final TokenRecord next;
      try {
        next = TokenRecord.fromResponse(response.data)
            .atVersion(old.version + 1);
      } on FormatException {
        return const RefreshResult(RefreshStatus.invalidResponse);
      } on TypeError {
        return const RefreshResult(RefreshStatus.invalidResponse);
      }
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
      final status = error.response?.statusCode;
      _maintenanceHttp?.observe(error.response, details: details);
      if (status == 401) {
        if (code == 'refresh_invalid' || code == 'session_ended') {
          return _expireIfCurrent(old, error);
        }
        return RefreshResult(
          RefreshStatus.unconfirmedUnauthorized,
          error: error,
        );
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
        await _restoreJournal(journal, old.pending(started, attempted: true));
        return RefreshResult(RefreshStatus.superseded, error: error);
      }
      if (requestWasNotSent(_refreshDio, error)) {
        await _restoreJournal(journal, old);
        return RefreshResult(RefreshStatus.temporary, error: error);
      }
      if (error.error is FormatException || error.error is TypeError) {
        return const RefreshResult(RefreshStatus.invalidResponse);
      }
      final throttled = status == 429;
      final unavailable = status == 503 && code == 'mobile_signin_unavailable';
      final maintenance = status == 503 && code == 'maintenance';
      if (!throttled && !unavailable && !maintenance) {
        if (error.type != DioExceptionType.connectionError &&
            error.type != DioExceptionType.cancel &&
            _canRecover(journal)) {
          return _sendRefresh(journal, supersededRetry: supersededRetry);
        }
        if (error.type == DioExceptionType.connectionError &&
            _canRecover(journal)) {
          return RefreshResult(RefreshStatus.temporary, error: error);
        }
        return RefreshResult(RefreshStatus.recoveryRequired, error: error);
      }
      // A definitive refusal of this request says nothing about an older one.
      if (!recovering &&
          (unavailable || maintenance || code == 'too_many_attempts')) {
        await _restoreJournal(journal, old);
      }
      if (!_isCurrent) {
        return const RefreshResult(RefreshStatus.stale);
      }
      final failures = (_failures[_context] ?? 0) + 1;
      _failures[_context] = failures;
      _notBefore[_context] = _now().add(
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

  static void _evict(
    (Object, SessionCoordinator, int) key, {
    bool keepFlight = false,
  }) {
    if (!keepFlight) _flights.remove(key);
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
      // Keep the flight fenced until it can finish or undo a pre-send journal.
      _evict(_context, keepFlight: coordinator.isCurrent(generation));
    } else {
      _clients[_context] = count;
    }
    dio.close(force: true);
    _refreshDio.close(force: true);
  }
}
