/// Причина, по которой сервер не принял или не отдал анкету.
enum PersonCardFailureType {
  tooManyRelatives,
  relativeChanged,
  unauthorized,
  forbidden,
  notFound,
  invalid,
  iinInvalid,
  iinMismatch,
  iinTaken,
  locked,
  tooManyNotes,
  dataKeyUnavailable,
  timeout,
  connection,
  server,
  invalidResponse,
  unknown,
}

class PersonCardFailure implements Exception {
  const PersonCardFailure(
    this.type, {
    this.message,
    this.fields = const {},
    this.differs = const [],
  });

  final PersonCardFailureType type;
  final String? message;

  /// Поля, которые сервер отверг (`card_invalid`): имя поля → причина.
  final Map<String, String> fields;

  /// Какие поля не сходятся с ИИН (`card_iin_mismatch`): `birthDate`, `sex`.
  final List<String> differs;

  @override
  String toString() => 'PersonCardFailure($type, $message)';
}
