/// Категории отказов оценок студента. UI выбирает по ним текст.
enum GradesFailureKind {
  /// `not_student`: вошёл не студент.
  notStudent,

  /// `journal_not_found`: такой дисциплины или семестра у студента нет.
  notFound,

  /// `timetable_unavailable`, `roster_unavailable`, `security_unavailable`
  /// и другие 503: повторить позже.
  temporarilyUnavailable,

  /// `server_error` и прочие 5xx.
  server,

  /// `not_for_app`: адрес закрыт приложению на этом сервере.
  notForApp,

  /// HTTP 401: сессию завершает общий поток.
  unauthorized,

  /// HTTP 403 без известного кода.
  forbidden,
  network,
  timeout,
  invalidResponse,
  unknown,
}

/// Ошибка оценок в терминах фичи. Тела ответов, токены и cookie сюда не попадают.
class GradesFailure implements Exception {
  const GradesFailure(this.kind, {this.statusCode, this.code});

  final GradesFailureKind kind;
  final int? statusCode;

  /// `details.code` ответа сервера.
  final String? code;

  /// Выбирает категорию: сначала по `details.code`, затем по статусу HTTP.
  static GradesFailureKind classify(int? status, String? code) {
    switch (code) {
      case 'not_student':
        return GradesFailureKind.notStudent;
      case 'journal_not_found':
        return GradesFailureKind.notFound;
      case 'timetable_unavailable' ||
          'roster_unavailable' ||
          'security_unavailable' ||
          'attendance_unavailable' ||
          'makeups_unavailable':
        return GradesFailureKind.temporarilyUnavailable;
      case 'server_error':
        return GradesFailureKind.server;
      case 'not_for_app':
        return GradesFailureKind.notForApp;
    }
    return switch (status) {
      401 => GradesFailureKind.unauthorized,
      403 => GradesFailureKind.forbidden,
      404 => GradesFailureKind.notFound,
      503 => GradesFailureKind.temporarilyUnavailable,
      final int value when value >= 500 => GradesFailureKind.server,
      _ => GradesFailureKind.unknown,
    };
  }

  @override
  String toString() =>
      'GradesFailure(${kind.name}, status: $statusCode, code: $code)';
}
