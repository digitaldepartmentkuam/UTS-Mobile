import '../../../core/network/api_handler.dart';
import '../../../core/network/session_coordinator.dart';
import '../domain/support_models.dart';
import '../domain/support_repository.dart';

/// Protected [ApiHandler]-репозиторий чата поддержки (сторона человека).
///
/// Использует `/api/notifications/support/me/**`: только эти пути открыты токену
/// приложения (рабочее место оператора — `support/admin` — приложению недоступно).
/// Не создаёт собственный Dio.
class ApiSupportRepository implements SupportRepository {
  const ApiSupportRepository(this._handler);
  final ApiHandler _handler;

  static const _base = '/api/notifications/support/me';

  @override
  Future<SupportState> state({required String lang}) => _guard(() async {
    final envelope = await _handler.getData<SupportState>(
      '$_base/state',
      queryParameters: {'lang': lang},
      options: protectedSessionOptions,
      decode: (data) => SupportState.fromJson(_map(data)),
    );
    return envelope.data;
  });

  @override
  Future<SupportThread> thread({String? afterIdEnc, int? limit}) =>
      _guard(() async {
        final envelope = await _handler.getData<SupportThread>(
          '$_base/thread',
          queryParameters: {'after': ?afterIdEnc, 'limit': ?limit},
          options: protectedSessionOptions,
          decode: (data) => SupportThread.fromJson(_map(data)),
        );
        return envelope.data;
      });

  @override
  Future<SupportSendResult> send({
    required String text,
    required String clientId,
    required String lang,
  }) => _guard(() async {
    final envelope = await _handler.postData<SupportSendResult>(
      '$_base/send',
      queryParameters: {'lang': lang},
      data: {'text': text, 'clientId': clientId, 'channel': 'mobile'},
      options: protectedSessionOptions,
      decode: (data) => SupportSendResult.fromJson(_map(data)),
    );
    return envelope.data;
  });

  @override
  Future<int> read({String? upToIdEnc}) => _guard(() async {
    final envelope = await _handler.postData<int>(
      '$_base/read',
      // The service refuses an empty body, so «everything» is an empty object.
      data: {'upToEnc': ?upToIdEnc},
      options: protectedSessionOptions,
      decode: (data) => data is int ? data : 0,
    );
    return envelope.data;
  });

  @override
  Future<void> close() => _guard(() async {
    await _handler.postData<Object?>(
      '$_base/close',
      data: const <String, dynamic>{},
      options: protectedSessionOptions,
      decode: (data) => data,
      allowNullData: true,
    );
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiTransportException catch (error) {
      throw _transportFailure(error);
    } on ApiEnvelopeException catch (error) {
      throw _failureFor(
        error.details.code,
        error.statusCode,
        error.details.retryAfter,
      );
    } on FormatException {
      throw const SupportFailure(kind: SupportFailureKind.invalid);
    }
  }

  SupportFailure _transportFailure(ApiTransportException error) {
    final status = error.statusCode;
    final details = error.details;
    if (error.kind == ApiTransportFailureKind.invalidResponse) {
      return SupportFailure(
        kind: SupportFailureKind.invalid,
        statusCode: status,
      );
    }
    if (status == null) {
      return const SupportFailure(kind: SupportFailureKind.network);
    }
    return _failureFor(details.code, status, details.retryAfter);
  }

  /// Server refusals carry `details.code` (the web and the app phrase them in the
  /// reader's language); anything else is told apart by the HTTP status.
  SupportFailure _failureFor(String? code, int? status, int? retryAfter) {
    final kind = switch (code) {
      'support_disabled' => SupportFailureKind.disabled,
      'rate_limited' => SupportFailureKind.rateLimited,
      'message_empty' ||
      'message_too_long' ||
      'bad_client_id' => SupportFailureKind.invalidText,
      'sign_in_required' => SupportFailureKind.forbidden,
      _ => switch (status) {
        401 => SupportFailureKind.unauthorized,
        403 => SupportFailureKind.forbidden,
        429 => SupportFailureKind.rateLimited,
        final s? when s >= 500 => SupportFailureKind.network,
        _ => SupportFailureKind.invalid,
      },
    };
    return SupportFailure(
      kind: kind,
      statusCode: status,
      code: code,
      retryAfter: retryAfter == null ? null : Duration(seconds: retryAfter),
    );
  }

  static Map<String, dynamic> _map(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const FormatException('Expected an object');
  }
}
