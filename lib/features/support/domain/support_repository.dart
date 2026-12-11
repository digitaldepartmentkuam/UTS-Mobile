import 'support_models.dart';

/// Чат со службой поддержки: сторона человека (студента или абитуриента).
///
/// Все вызовы относятся к учётной записи владельца токена: сервер не принимает
/// идентификатор человека из запроса. Правила — лимиты, часы, автоответ,
/// кто и когда отвечает — принадлежат серверу, приложение их не дублирует.
abstract interface class SupportRepository {
  Future<SupportState> state({required String lang});

  /// Последнее обращение. Без [afterIdEnc] — последняя страница; с ним —
  /// только строки новее указанной (так устроен опрос).
  Future<SupportThread> thread({String? afterIdEnc, int? limit});

  /// Строка колл-центру. Повтор с тем же [clientId] принимается один раз.
  Future<SupportSendResult> send({
    required String text,
    required String clientId,
    required String lang,
  });

  /// Человек видел всё до [upToIdEnc] (или всю переписку). Возвращает остаток непрочитанного.
  Future<int> read({String? upToIdEnc});

  /// Человек завершает активное обращение.
  Future<void> close();
}

enum SupportFailureKind {
  /// Нет связи или сервер недоступен.
  network,

  /// Нужно войти заново.
  unauthorized,

  /// Токену приложения сюда нельзя или нет учётной записи (`not_for_app`).
  forbidden,

  /// Чат выключен в настройках колл-центра.
  disabled,

  /// Слишком часто: см. [SupportFailure.retryAfter].
  rateLimited,

  /// Пустая строка или длиннее лимита.
  invalidText,

  /// Ответ не похож на ожидаемый или сервер отказал иначе.
  invalid,
}

/// Типизированная ошибка для безопасного состояния экрана.
class SupportFailure implements Exception {
  const SupportFailure({
    required this.kind,
    this.statusCode,
    this.code,
    this.retryAfter,
  });

  final SupportFailureKind kind;
  final int? statusCode;

  /// Код отказа сервера (`support_disabled`, `rate_limited`, …), если он есть.
  final String? code;
  final Duration? retryAfter;

  @override
  String toString() => 'SupportFailure($kind, $statusCode, $code)';
}
