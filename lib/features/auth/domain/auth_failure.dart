/// Контекстная классификация ошибок только auth feature.
enum AuthFailureType {
  invalidRequest,
  invalidCredentials,
  sessionExpired,
  forbidden,
  routeUnavailable,
  rateLimited,
  server,
  timeout,
  connection,
  tls,
  invalidResponse,
  unknown,
}

/// Ошибка auth endpoint с безопасным сообщением и исходным HTTP status.
class AuthFailure implements Exception {
  const AuthFailure(this.type, {this.message, this.statusCode});

  final AuthFailureType type;
  final String? message;
  final int? statusCode;
}

class AuthLoginProfileSyncFailure implements Exception {
  const AuthLoginProfileSyncFailure(this.failure);

  final AuthFailure failure;
}
