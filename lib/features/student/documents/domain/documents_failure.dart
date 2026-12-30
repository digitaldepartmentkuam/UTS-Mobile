/// Категории отказов раздела «Документы». UI выбирает по ним текст.
enum DocumentsFailureKind {
  formIncomplete,
  profileIncomplete,
  signingUnavailable,
  ecpNotBound,
  ecpRejected,
  operationNotFound,
  cardNotReady,
  alreadySigned,
  notYourTurn,
  documentClosed,
  documentComplete,
  documentChanged,
  fileMissing,
  reasonRequired,
  requestClosed,
  requestExists,
  requestPending,
  requestTooMany,
  templateMissing,
  rateLimited,
  notFound,
  notStudent,
  notForApp,
  forbidden,

  /// Соседний сервис не отвечает: повторить позже.
  unavailable,
  server,

  /// HTTP 401: сессию завершает общий поток.
  unauthorized,
  network,
  timeout,
  invalidResponse,
  unknown,
}

/// Отказ в терминах фичи. Тела ответов и токены сюда не попадают.
class DocumentsFailure implements Exception {
  const DocumentsFailure(
    this.kind, {
    this.statusCode,
    this.code,
    this.messages = const [],
  });

  final DocumentsFailureKind kind;
  final int? statusCode;

  /// `details.code` ответа сервера.
  final String? code;

  /// Что исправить в форме: текст сервера, по-русски. Только для
  /// [DocumentsFailureKind.formIncomplete] и
  /// [DocumentsFailureKind.profileIncomplete].
  final List<String> messages;

  /// Документ на экране устарел: его нужно перечитать.
  bool get isStale => switch (kind) {
    DocumentsFailureKind.alreadySigned ||
    DocumentsFailureKind.notYourTurn ||
    DocumentsFailureKind.documentClosed ||
    DocumentsFailureKind.documentComplete => true,
    _ => false,
  };

  /// Запрос мог дойти до сервера, хотя ответа нет.
  bool get isUncertain => switch (kind) {
    DocumentsFailureKind.timeout ||
    DocumentsFailureKind.invalidResponse => true,
    DocumentsFailureKind.unknown => statusCode == null,
    _ => false,
  };

  static const _byCode = {
    'form_incomplete': DocumentsFailureKind.formIncomplete,
    'author_incomplete': DocumentsFailureKind.profileIncomplete,
    'signing_unavailable': DocumentsFailureKind.signingUnavailable,
    'ecp_unavailable': DocumentsFailureKind.signingUnavailable,
    'ecp_not_bound': DocumentsFailureKind.ecpNotBound,
    'ecp_rejected': DocumentsFailureKind.ecpRejected,
    'operation_not_found': DocumentsFailureKind.operationNotFound,
    'card_not_ready': DocumentsFailureKind.cardNotReady,
    'already_signed': DocumentsFailureKind.alreadySigned,
    'not_your_turn': DocumentsFailureKind.notYourTurn,
    'document_closed': DocumentsFailureKind.documentClosed,
    'document_complete': DocumentsFailureKind.documentComplete,
    'document_changed': DocumentsFailureKind.documentChanged,
    'file_missing': DocumentsFailureKind.fileMissing,
    'reason_required': DocumentsFailureKind.reasonRequired,
    'request_reason': DocumentsFailureKind.reasonRequired,
    'request_closed': DocumentsFailureKind.requestClosed,
    'request_exists': DocumentsFailureKind.requestExists,
    'request_pending': DocumentsFailureKind.requestPending,
    'request_too_many': DocumentsFailureKind.requestTooMany,
    'template_missing': DocumentsFailureKind.templateMissing,
    'rate_limited': DocumentsFailureKind.rateLimited,
    'not_found': DocumentsFailureKind.notFound,
    'journal_not_found': DocumentsFailureKind.notFound,
    'not_student': DocumentsFailureKind.notStudent,
    'not_for_app': DocumentsFailureKind.notForApp,
    'forbidden': DocumentsFailureKind.forbidden,
    'unavailable': DocumentsFailureKind.unavailable,
    'documents_unavailable': DocumentsFailureKind.unavailable,
    'timetable_unavailable': DocumentsFailureKind.unavailable,
    'roster_unavailable': DocumentsFailureKind.unavailable,
    'security_unavailable': DocumentsFailureKind.unavailable,
    'error': DocumentsFailureKind.server,
    'server_error': DocumentsFailureKind.server,
  };

  /// Сначала по `details.code`, затем по статусу HTTP.
  static DocumentsFailureKind classify(int? status, String? code) =>
      _byCode[code] ??
      switch (status) {
        401 => DocumentsFailureKind.unauthorized,
        403 => DocumentsFailureKind.forbidden,
        404 => DocumentsFailureKind.notFound,
        429 => DocumentsFailureKind.rateLimited,
        503 => DocumentsFailureKind.unavailable,
        final int value when value >= 500 => DocumentsFailureKind.server,
        _ => DocumentsFailureKind.unknown,
      };

  @override
  String toString() =>
      'DocumentsFailure(${kind.name}, status: $statusCode, code: $code)';
}

/// Другая подпись ещё не закончена: вторую начинать нельзя.
class SigningBusy implements Exception {
  const SigningBusy();
}
