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

  factory MyAttendanceStatus.fromJson(Map<String, dynamic> json) =>
      MyAttendanceStatus(
        marked: json['marked'] == true,
        status: (json['status'] as num?)?.toInt(),
        source: (json['source'] as num?)?.toInt(),
        isMadeUp: json['isMadeUp'] == true,
        markedAt: DateTime.tryParse('${json['markedAt'] ?? ''}'),
        codeState: AttendanceCodeState.fromServer(json['codeState']),
        codeWindowMin: (json['codeWindowMin'] as num?)?.toInt() ?? 0,
        codeOpensAt: DateTime.tryParse('${json['codeOpensAt'] ?? ''}'),
        codeClosesAt: DateTime.tryParse('${json['codeClosesAt'] ?? ''}'),
        codeSecondsToChange: (json['codeSecondsToChange'] as num?)?.toInt(),
      );
}

/// Подтверждённый сервером результат QR/PIN check-in.
class CheckinResult {
  const CheckinResult({
    required this.status,
    required this.verdict,
    required this.previousStatus,
  });
  final int status;
  final CheckinVerdict verdict;
  final int? previousStatus;
  factory CheckinResult.fromJson(Map<String, dynamic> json) => CheckinResult(
    status: (json['status'] as num?)?.toInt() ?? -1,
    verdict: CheckinVerdict.fromServer(json['verdict']),
    previousStatus: (json['previousStatus'] as num?)?.toInt(),
  );
}

/// Контекстная ошибка attendance endpoint.
class AttendanceFailure implements Exception {
  const AttendanceFailure({
    required this.statusCode,
    this.serverCode,
    this.safeMessage,
  });
  final int? statusCode;
  final String? serverCode;
  final String? safeMessage;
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
    if (uri == null || !uri.hasScheme || uri.userInfo.isNotEmpty) return null;
    final sameOrigin =
        uri.scheme == trustedOrigin.scheme &&
        uri.host == trustedOrigin.host &&
        uri.port == trustedOrigin.port;
    final session = uri.queryParameters['s'];
    final token = uri.queryParameters['t'];
    if (!sameOrigin ||
        uri.path != '/checkin' ||
        session != expectedSessionId ||
        token == null ||
        token.isEmpty) {
      return null;
    }
    return AttendanceQrPayload(sessionIdEnc: session!, token: token);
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
