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
  storageFailure,
  unconfirmedSession,
  loginUncertain,
  clientInvalid,
  passwordChangeRequired,
  activationRequired,
  refreshSuperseded,
  passwordWrong,
  mobileSignInUnavailable,
  recoveryRequired,
  badSessionId,
  sessionNotFound,
  accountNotFound,
  unknown,
}

/// Типизированная ошибка авторизации.
class AuthFailure implements Exception {
  const AuthFailure(
    this.type, {
    this.message,
    this.statusCode,
    this.code,
    this.retryAfter,
    this.field,
  });

  final AuthFailureType type;
  final String? message;
  final int? statusCode;
  final String? code;
  final int? retryAfter;
  final String? field;
}

class AuthLoginProfileSyncFailure implements Exception {
  const AuthLoginProfileSyncFailure(this.failure);

  final AuthFailure failure;
}
