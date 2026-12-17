import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Dio's IO adapter produces these errors while opening the connection,
/// before adding the request body or closing the HTTP request to send it.
/// Call only for non-redirecting requests.
bool requestWasNotSent(Dio dio, DioException error) =>
    !error.requestOptions.followRedirects &&
    error.response == null &&
    dio.httpClientAdapter.runtimeType == IOHttpClientAdapter &&
    (error.type == DioExceptionType.connectionTimeout ||
        (error.type == DioExceptionType.connectionError &&
            error.error is SocketException));

/// Opt-in for multipart bodies whose files can create a fresh stream on clone.
const replayableMultipartExtraKey = 'uts.http.replayableMultipart';

/// Binary endpoints can return a JSON error before any document is received.
/// Preserve structured auth/maintenance details without buffering a file or
/// an unbounded proxy response.
Future<DioException> readApiStreamError(DioException error) async {
  final response = error.response;
  final body = response?.data;
  if (response == null || body is! ResponseBody) return error;
  final types = (response.headers[Headers.contentTypeHeader] ?? const [])
      .expand((value) => value.split(','))
      .map((value) => value.split(';').first.trim().toLowerCase())
      .toSet();
  final json =
      types.length == 1 &&
      (types.single == 'application/json' || types.single.endsWith('+json'));
  final bytes = <int>[];
  final timeout = response.requestOptions.receiveTimeout;
  final stream = timeout == null || timeout == Duration.zero
      ? body.stream
      : body.stream.timeout(timeout);
  Object? decoded;
  try {
    if (json) {
      var complete = true;
      await for (final chunk in stream) {
        if (bytes.length + chunk.length > 64 * 1024) {
          complete = false;
          break;
        }
        bytes.addAll(chunk);
      }
      if (complete && bytes.isNotEmpty) {
        decoded = jsonDecode(utf8.decode(bytes));
      }
    } else {
      await stream.listen(null).cancel();
    }
  } catch (_) {
    // Keep the original HTTP failure when the error body is incomplete.
  }
  return error.copyWith(
    response: Response<dynamic>(
      data: decoded,
      headers: response.headers,
      requestOptions: response.requestOptions,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      redirects: response.redirects,
      isRedirect: response.isRedirect,
      extra: response.extra,
    ),
  );
}

/// Parsed once for auth repositories and refresh transport.
class ApiErrorDetails {
  ApiErrorDetails(Object? body, [Headers? headers]) {
    final details = body is Map ? body['details'] : null;
    code = details is Map && details['code'] is String
        ? details['code'] as String
        : null;
    field = details is Map && details['field'] is String
        ? details['field'] as String
        : null;
    final bodyDelay = details is Map
        ? int.tryParse('${details['retryAfter']}')
        : null;
    final header = headers?.value('retry-after');
    var headerDelay = int.tryParse(header ?? '');
    if (header != null && headerDelay == null) {
      final match = RegExp(
        r'^[A-Za-z]{3}, (\d{2}) ([A-Za-z]{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$',
      ).firstMatch(header);
      if (match != null) {
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        final month = months.indexOf(match[2]!);
        if (month >= 0) {
          final date = DateTime.utc(
            int.parse(match[3]!),
            month + 1,
            int.parse(match[1]!),
            int.parse(match[4]!),
            int.parse(match[5]!),
            int.parse(match[6]!),
          );
          headerDelay =
              (date.difference(DateTime.now().toUtc()).inMilliseconds / 1000)
                  .ceil();
        }
      }
    }
    final delays = [
      if (bodyDelay != null && bodyDelay >= 0) bodyDelay,
      if (headerDelay != null && headerDelay >= 0) headerDelay,
    ];
    retryAfter = delays.isEmpty ? null : delays.reduce((a, b) => a > b ? a : b);
  }
  late final String? code;
  late final String? field;
  late final int? retryAfter;
}

/// Общая классификация сбоев, возникающих до получения корректного API-ответа.
enum ApiTransportFailureKind {
  timeout,
  connection,
  tls,
  cancelled,
  invalidResponse,
  http,
  unknown,
}

/// Инфраструктурная ошибка HTTP-вызова с сохранением исходного контекста Dio.
///
/// Репозитории должны преобразовывать её в собственные feature-specific ошибки.
/// В частности, значение [statusCode] нельзя интерпретировать одинаково для
/// login, protected-запросов и logout.
class ApiTransportException implements Exception {
  const ApiTransportException({
    required this.kind,
    this.statusCode,
    this.message,
    this.responseData,
    this.source,
  });

  final ApiTransportFailureKind kind;
  final int? statusCode;
  final String? message;

  /// Неизменённое тело HTTP-ошибки для feature-specific parsing.
  final Object? responseData;
  final DioException? source;
  ApiErrorDetails get details =>
      ApiErrorDetails(responseData, source?.response?.headers);
}

/// Серверный отказ внутри корректного JSON envelope.
///
/// Такой отказ отличается от HTTP/transport failure: сервер мог вернуть HTTP
/// 200, но явно указать `success: false`.
class ApiEnvelopeException implements Exception {
  const ApiEnvelopeException({
    this.statusCode,
    this.message,
    this.errors,
    this.requestId,
    this.responseData,
  });

  final int? statusCode;
  final String? message;
  final Object? errors;
  final String? requestId;
  final Object? responseData;
  ApiErrorDetails get details => ApiErrorDetails(responseData);
}

/// Проверенный результат стандартного UTS JSON envelope.
class ApiEnvelope<T> {
  const ApiEnvelope({
    required this.data,
    required this.statusCode,
    this.message,
    this.requestId,
  });

  final T data;
  final int statusCode;
  final String? message;
  final String? requestId;
}

/// Выполняет инфраструктурную часть запросов через существующий [Dio].
///
/// Handler не создаёт Dio, не управляет cookie или поколениями сессий и не
/// выполняет retry. Переданные [Options] проходят через interceptor-ы
/// ApiClient, поэтому SessionRequestPolicy и generation fencing сохраняются.
class ApiHandler {
  bool wasNotSent(DioException error) => requestWasNotSent(_dio, error);
  const ApiHandler(this._dio);

  final Dio _dio;

  ApiTransportException classify(DioException error) =>
      _transportFailure(error);

  /// Выполняет запрос без навязывания JSON envelope.
  ///
  /// Используется также для binary response и endpoint-ов без body. [data]
  /// допускает JSON и [FormData]. Отменённые stale-запросы возвращаются как
  /// [ApiTransportFailureKind.cancelled], а не скрываются.
  Future<Response<T>> request<T>(
    String path, {
    required String method,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.request<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: (options ?? Options()).copyWith(method: method),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (error) {
      throw _transportFailure(error);
    }
  }

  /// Выполняет GET и разбирает стандартный UTS envelope.
  Future<ApiEnvelope<T>> getData<T>(
    String path, {
    required T Function(Object? data) decode,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool allowNullData = false,
  }) => _requestData(
    path,
    method: 'GET',
    decode: decode,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    allowNullData: allowNullData,
  );

  /// Выполняет POST и разбирает стандартный UTS envelope без auto-retry.
  Future<ApiEnvelope<T>> postData<T>(
    String path, {
    required T Function(Object? data) decode,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    bool allowNullData = false,
  }) => _requestData(
    path,
    method: 'POST',
    decode: decode,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    allowNullData: allowNullData,
  );

  /// Выполняет PUT и разбирает стандартный UTS envelope без auto-retry.
  Future<ApiEnvelope<T>> putData<T>(
    String path, {
    required T Function(Object? data) decode,
    required Object? data,
    Options? options,
    CancelToken? cancelToken,
  }) => _requestData(
    path,
    method: 'PUT',
    decode: decode,
    data: data,
    options: options,
    cancelToken: cancelToken,
    allowNullData: false,
  );

  /// Выполняет PATCH и разбирает стандартный UTS envelope без auto-retry.
  Future<ApiEnvelope<T>> patchData<T>(
    String path, {
    required T Function(Object? data) decode,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool allowNullData = false,
  }) => _requestData(
    path,
    method: 'PATCH',
    decode: decode,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    allowNullData: allowNullData,
  );

  /// Выполняет DELETE и разбирает стандартный UTS envelope без auto-retry.
  Future<ApiEnvelope<T>> deleteData<T>(
    String path, {
    required T Function(Object? data) decode,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool allowNullData = false,
  }) => _requestData(
    path,
    method: 'DELETE',
    decode: decode,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    allowNullData: allowNullData,
  );

  Future<ApiEnvelope<T>> _requestData<T>(
    String path, {
    required String method,
    required T Function(Object? data) decode,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    required bool allowNullData,
  }) async {
    final response = await request<Object?>(
      path,
      method: method,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
    );
    if (response.statusCode == 204 && allowNullData) {
      return ApiEnvelope(
        data: _decode(decode, null),
        statusCode: response.statusCode!,
      );
    }
    final body = response.data;
    if (body is! Map) throw _invalidResponse();
    final envelope = Map<String, dynamic>.from(body);
    final success = envelope['success'];
    if (success is! bool) throw _invalidResponse();
    final envelopeStatus = envelope['status'];
    final status = envelopeStatus is int
        ? envelopeStatus
        : response.statusCode ?? 0;
    if (!success) {
      throw ApiEnvelopeException(
        statusCode: status,
        message: _string(envelope['message']),
        errors: envelope['errors'],
        responseData: envelope,
        requestId: _string(envelope['requestId']),
      );
    }
    final value = envelope['data'];
    if (value == null && !allowNullData) throw _invalidResponse();
    return ApiEnvelope(
      data: _decode(decode, value),
      statusCode: status,
      message: _string(envelope['message']),
      requestId: _string(envelope['requestId']),
    );
  }

  T _decode<T>(T Function(Object? data) decode, Object? value) {
    try {
      return decode(value);
    } on ApiTransportException {
      rethrow;
    } catch (_) {
      throw _invalidResponse();
    }
  }

  ApiTransportException _invalidResponse() => const ApiTransportException(
    kind: ApiTransportFailureKind.invalidResponse,
  );

  ApiTransportException _transportFailure(DioException error) {
    final status = error.response?.statusCode;
    final responseData = error.response?.data;
    final message = responseData is Map
        ? _string(responseData['message'])
        : null;
    return ApiTransportException(
      kind: error.error is FormatException || error.error is TypeError
          ? ApiTransportFailureKind.invalidResponse
          : status != null
          ? ApiTransportFailureKind.http
          : switch (error.type) {
              DioExceptionType.connectionTimeout ||
              DioExceptionType.sendTimeout ||
              DioExceptionType.receiveTimeout =>
                ApiTransportFailureKind.timeout,
              DioExceptionType.badCertificate => ApiTransportFailureKind.tls,
              DioExceptionType.cancel => ApiTransportFailureKind.cancelled,
              DioExceptionType.connectionError =>
                _isTls(error)
                    ? ApiTransportFailureKind.tls
                    : ApiTransportFailureKind.connection,
              _ => ApiTransportFailureKind.unknown,
            },
      statusCode: status,
      message: message,
      responseData: responseData,
      source: error,
    );
  }

  bool _isTls(DioException error) {
    final text = '${error.error}'.toLowerCase();
    return text.contains('certificate') ||
        text.contains('handshake') ||
        text.contains('tls');
  }

  String? _string(Object? value) => value is String ? value : null;
}
