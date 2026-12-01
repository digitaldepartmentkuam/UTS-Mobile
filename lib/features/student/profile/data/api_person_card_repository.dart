import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/person_card.dart';

/// Причина, по которой сервер не принял или не отдал анкету.
enum PersonCardFailureType {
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

/// Анкета студента поверх `/api/auth/card/**` (см. PersonCardController на сервере).
///
/// Все запросы идут через [ApiHandler] и protected-политику сессии. Каждое
/// сохранение возвращает карточку целиком — её и отдаём наверх.
class ApiPersonCardRepository {
  ApiPersonCardRepository(this._handler);

  final ApiHandler _handler;

  Future<PersonCard> getMine() async =>
      PersonCard.fromJson(_map(await _send('/api/auth/card', 'GET')));

  Future<PersonCard> saveContacts(Map<String, Object?> body) async =>
      PersonCard.fromJson(
        _map(await _send('/api/auth/card/contacts', 'PUT', body: body)),
      );

  Future<PersonCard> savePersonal(Map<String, Object?> body) async =>
      PersonCard.fromJson(
        _map(await _send('/api/auth/card/personal', 'PUT', body: body)),
      );

  Future<PersonCard> saveDocument(Map<String, Object?> body) async =>
      PersonCard.fromJson(
        _map(await _send('/api/auth/card/document', 'PUT', body: body)),
      );

  /// `Needed` — «Нуждаюсь», `NotNeeded` — «Не нуждаюсь», null — «не указано».
  /// Значения передаются по имени enum; `Provided` ставит только учебный отдел.
  Future<PersonCard> saveDormitory(String? dormitoryNeed) async =>
      PersonCard.fromJson(
        _map(
          await _send(
            '/api/auth/card/dormitory',
            'PUT',
            body: {'dormitoryNeed': dormitoryNeed},
          ),
        ),
      );

  Future<PersonCard> writeNote(String text) async => PersonCard.fromJson(
    _map(await _send('/api/auth/card/notes', 'POST', body: {'text': text})),
  );

  /// Полный ИИН (`iin`) или номер документа (`documentNumber`).
  Future<String> reveal(String field) async {
    final value = _map(
      await _send('/api/auth/card/reveal', 'POST', body: {'field': field}),
    )['value'];
    if (value is! String || value.isEmpty) {
      throw const PersonCardFailure(PersonCardFailureType.invalidResponse);
    }
    return value;
  }

  Future<List<RefItem>> lists(List<String> kinds) async {
    final data = await _send(
      '/api/auth/card/lists',
      'GET',
      query: {'kinds': kinds.join(',')},
    );
    if (data is! List) {
      throw const PersonCardFailure(PersonCardFailureType.invalidResponse);
    }
    return data
        .whereType<Map>()
        .map((item) => RefItem.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<Object?> _send(
    String path,
    String method, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _handler.request<Object?>(
        path,
        method: method,
        data: body,
        queryParameters: query,
        options: protectedSessionOptions,
      );
      final envelope = response.data;
      if (envelope is! Map || envelope['success'] != true) {
        throw const PersonCardFailure(PersonCardFailureType.invalidResponse);
      }
      return envelope['data'];
    } on ApiTransportException catch (error) {
      throw _failureFor(error);
    }
  }

  Map<String, dynamic> _map(Object? value) {
    if (value is! Map) {
      throw const PersonCardFailure(PersonCardFailureType.invalidResponse);
    }
    return Map<String, dynamic>.from(value);
  }

  PersonCardFailure _failureFor(ApiTransportException error) {
    final body = error.responseData;
    final map = body is Map ? Map<String, dynamic>.from(body) : null;
    final details = map?['details'] is Map
        ? Map<String, dynamic>.from(map!['details'] as Map)
        : const <String, dynamic>{};
    final message = map?['message'] as String?;
    final fieldsRaw = details['fields'];
    final fields = fieldsRaw is Map
        ? {
            for (final entry in fieldsRaw.entries)
              entry.key.toString(): entry.value.toString(),
          }
        : const <String, String>{};
    final differs = details['differs'] is List
        ? (details['differs'] as List).whereType<String>().toList()
        : const <String>[];

    final byCode = switch (details['code']) {
      'card_locked' => PersonCardFailureType.locked,
      'card_invalid' => PersonCardFailureType.invalid,
      'card_iin_invalid' => PersonCardFailureType.iinInvalid,
      'card_iin_mismatch' => PersonCardFailureType.iinMismatch,
      'card_iin_taken' => PersonCardFailureType.iinTaken,
      'card_too_many_notes' => PersonCardFailureType.tooManyNotes,
      'card_out_of_reach' => PersonCardFailureType.forbidden,
      'data_key_unavailable' => PersonCardFailureType.dataKeyUnavailable,
      _ => null,
    };

    final type =
        byCode ??
        switch (error.statusCode) {
          400 => PersonCardFailureType.invalid,
          401 => PersonCardFailureType.unauthorized,
          403 => PersonCardFailureType.forbidden,
          404 => PersonCardFailureType.notFound,
          final status? when status >= 500 => PersonCardFailureType.server,
          _ => switch (error.kind) {
            ApiTransportFailureKind.timeout => PersonCardFailureType.timeout,
            ApiTransportFailureKind.connection ||
            ApiTransportFailureKind.tls => PersonCardFailureType.connection,
            ApiTransportFailureKind.invalidResponse =>
              PersonCardFailureType.invalidResponse,
            _ => PersonCardFailureType.unknown,
          },
        };

    return PersonCardFailure(
      type,
      message: message,
      fields: fields,
      differs: differs,
    );
  }
}
