/// Attendance check-in PIN; independent from the local AppLock PIN.
const attendancePinLength = 4;
final _attendancePinDigits = RegExp(r'^[0-9]+$');

bool isValidAttendancePin(String code) =>
    code.length == attendancePinLength && _attendancePinDigits.hasMatch(code);

/// Check-in API codes differ from AttendanceRecordStatus (summary/history).
enum AttendanceCheckinStatus {
  present(0),
  absent(1),
  late(2),
  excused(3),
  unknown(-1);

  const AttendanceCheckinStatus(this.serverValue);
  final int serverValue;

  static AttendanceCheckinStatus fromServer(Object? value) => value is int
      ? values.firstWhere(
          (status) => status.serverValue == value,
          orElse: () => unknown,
        )
      : unknown;
}

enum AttendanceFailureCode {
  deviceUnavailable('device_unavailable'),
  invalidResponse('invalid_response'),
  sharedPhone('shared_phone'),
  stale('stale'),
  badLink('bad_link'),
  badId('bad_id'),
  signin('signin'),
  notFound('not_found'),
  notOpen('not_open'),
  notYet('notyet'),
  over('over'),
  closed('closed'),
  off('off'),
  notStudent('not_student'),
  notInList('not_in_list'),
  digits('digits'),
  wrong('wrong'),
  locked('locked'),
  maintenance('maintenance'),
  notForApp('not_for_app'),
  badLocation('bad_location'),
  error('error'),
  unknown(null);

  const AttendanceFailureCode(this.serverCode);
  final String? serverCode;

  static AttendanceFailureCode fromServer(String code) => values.firstWhere(
    (value) => value.serverCode == code,
    orElse: () => unknown,
  );
}

/// Состояние доступности PIN/QR check-in для занятия.
enum AttendanceCodeState {
  open,
  notYet,
  closed,
  off,
  unavailable;

  static AttendanceCodeState fromServer(Object? value) => switch (value) {
    'open' => open,
    'notyet' => notYet,
    'closed' => closed,
    'off' => off,
    _ => unavailable,
  };
}

/// Нормализованный бизнес-результат попытки отметки посещаемости.
enum CheckinVerdict {
  present,
  late,
  already,
  alreadyTeacher,
  corrected,
  unknown;

  static CheckinVerdict fromServer(Object? value) => switch (value) {
    'present' => present,
    'late' => late,
    'already' => already,
    'already-teacher' => alreadyTeacher,
    'corrected' => corrected,
    _ => unknown,
  };
}

/// Текущий attendance status студента для конкретного занятия.
class MyAttendanceStatus {
  const MyAttendanceStatus({
    required this.marked,
    required this.status,
    required this.source,
    required this.isMadeUp,
    required this.markedAt,
    required this.codeState,
    required this.codeWindowMin,
    required this.codeOpensAt,
    required this.codeClosesAt,
    required this.codeSecondsToChange,
  });
  final bool marked;
  final int? status;
  final int? source;
  final bool isMadeUp;
  final DateTime? markedAt;
  final AttendanceCodeState codeState;
  final int codeWindowMin;
  final DateTime? codeOpensAt;
  final DateTime? codeClosesAt;
  final int? codeSecondsToChange;
}

/// Подтверждённый сервером результат QR/PIN check-in.
class CheckinResult {
  const CheckinResult({
    required this.status,
    required this.verdict,
    required this.previousStatus,
    this.askLocation = false,
  });
  final int status;
  final CheckinVerdict verdict;
  final int? previousStatus;
  final bool askLocation;
}

/// Контекстная ошибка attendance endpoint.
class AttendanceFailure implements Exception {
  const AttendanceFailure({
    required this.statusCode,
    this._serverCode,
    this._code,
    this.safeMessage,
    this.opensAt,
    this.closesAt,
    this.minutes,
    this.left,
    this.mayHaveCommitted = false,
    this.isRetryableCheckin = false,
    this.authorizationRefreshed = false,
    this.retryAt,
  });
  final int? statusCode;
  final String? _serverCode;
  final AttendanceFailureCode? _code;
  String? get serverCode => _serverCode ?? _code?.serverCode;
  AttendanceFailureCode? get code => _serverCode == null
      ? _code
      : AttendanceFailureCode.fromServer(_serverCode);
  final String? safeMessage;
  final bool mayHaveCommitted;
  final bool isRetryableCheckin;
  final bool authorizationRefreshed;
  final DateTime? retryAt;

  /// Campus wall clock yyyy-MM-dd HH:mm; never convert to device timezone.
  final String? opensAt;
  final String? closesAt;
  final int? minutes;
  final int? left;
}

/// Проверенный payload доверенной QR-ссылки без выполнения HTTP-запроса.
class AttendanceQrPayload {
  const AttendanceQrPayload({required this.sessionIdEnc, required this.token});
  final String sessionIdEnc;
  final String token;

  static AttendanceQrPayload? parse({
    required String raw,
    required Uri trustedOrigin,
    required String expectedSessionId,
  }) {
    final uri = Uri.tryParse(raw);
    if (uri == null) return null;
    return _parse(uri, trustedOrigin, expectedSessionId);
  }

  /// The external entry has no selected lesson. The server still checks
  /// that the token is live and belongs to the lesson.
  static AttendanceQrPayload? parseAppLink(
    Uri uri, {
    required Uri trustedOrigin,
  }) {
    if (uri.scheme != 'https' || uri.hasFragment || uri.path != '/checkin') {
      return null;
    }
    try {
      final params = uri.queryParametersAll;
      if (params.length != 2 ||
          params['s']?.length != 1 ||
          params['t']?.length != 1) {
        return null;
      }
      final payload = _parse(uri, trustedOrigin, null);
      if (payload == null ||
          payload.token.length != 16 ||
          !_qrTokenPattern.hasMatch(payload.token)) {
        return null;
      }
      return payload;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  static final _qrTokenPattern = RegExp(r'^[A-Za-z0-9_-]{16}$');

  static AttendanceQrPayload? _parse(
    Uri uri,
    Uri trustedOrigin,
    String? expectedSessionId,
  ) {
    if (!uri.hasScheme || uri.userInfo.isNotEmpty) return null;
    final sameOrigin =
        uri.scheme == trustedOrigin.scheme &&
        uri.host == trustedOrigin.host &&
        uri.port == trustedOrigin.port;
    final session = uri.queryParameters['s'];
    final token = uri.queryParameters['t'];
    if (!sameOrigin ||
        uri.path != '/checkin' ||
        session == null ||
        (expectedSessionId == null
            ? session.trim().isEmpty
            : session != expectedSessionId) ||
        token == null ||
        token.isEmpty) {
      return null;
    }
    return AttendanceQrPayload(sessionIdEnc: session, token: token);
  }
}

/// Помнит QR, который сервер уже принял или который не удалось разобрать,
/// чтобы камера не слала его снова. Отказ сервера сюда не попадает:
/// тот же код можно показать ещё раз.
class QrSubmissionGate {
  final Set<String> _seen = {};

  bool alreadyHandled(String raw) => _seen.contains(raw);

  void remember(String raw) => _seen.add(raw);
}
