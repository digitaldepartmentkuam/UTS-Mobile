/// Категории сбоев загрузки силлабусов. UI выбирает по ним текст для пользователя.
enum SyllabusFailureKind {
  /// HTTP 401 на protected-запросе: сессия недействительна.
  unauthorized,

  /// HTTP 403: нет прав на этот силлабус.
  forbidden,

  /// HTTP 404.
  notFound,

  /// HTTP 5xx.
  server,

  /// Сервер отказал в корректном конверте (`success: false` или другой 4xx).
  rejected,
  network,
  timeout,
  cancelled,

  /// Ответ пришёл, но его форма или данные невалидны.
  invalidResponse,
  unknown,
}

/// Ошибка загрузки силлабуса в терминах фичи. Содержит только нечувствительная
/// техническая информация: токены, cookie и тела ответов сюда не попадают.
class SyllabusFailure implements Exception {
  const SyllabusFailure(
    this.kind, {
    this.statusCode,
    this.requestId,
    this.serverMessage,
  });

  final SyllabusFailureKind kind;
  final int? statusCode;
  final String? requestId;

  /// Сообщение сервера. Показывается пользователю только для `rejected`.
  final String? serverMessage;

  @override
  String toString() =>
      'SyllabusFailure(${kind.name}, status: $statusCode, requestId: $requestId)';
}
