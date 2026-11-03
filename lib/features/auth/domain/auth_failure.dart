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

class AuthFailure implements Exception {
  const AuthFailure(this.type, {this.message, this.statusCode});

  final AuthFailureType type;
  final String? message;
  final int? statusCode;
}
