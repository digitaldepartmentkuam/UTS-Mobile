/// Кто написал строку переписки. Совпадает с `SupportSender` сервера
/// (`0` — человек, `1` — колл-центр, `2` — система: автоответ).
enum SupportSender {
  person(0),
  operator(1),
  system(2);

  const SupportSender(this.id);
  final int id;

  static SupportSender fromId(int? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    throw const FormatException('Unknown sender');
  }
}

/// Где находится обращение: `0` ждёт колл-центр, `1` ждёт человека, `2` закрыто.
enum SupportStatus {
  open(0),
  pending(1),
  closed(2);

  const SupportStatus(this.id);
  final int id;

  static SupportStatus fromId(int? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    throw const FormatException('Unknown status');
  }
}

/// Состояние отправки собственной строки. Строки сервера всегда [sent].
enum SupportDelivery { sent, sending, failed }

/// Одна строка переписки.
///
/// Строка сервера имеет [idEnc]; только что написанная — [clientId] и ещё
/// не имеет `idEnc`, пока сервер её не подтвердит. Имени оператора приложение
/// не получает: колл-центр для человека — просто «Поддержка».
class SupportMessage {
  const SupportMessage({
    this.idEnc,
    this.clientId,
    required this.sender,
    required this.text,
    required this.at,
    this.delivery = SupportDelivery.sent,
  });

  final String? idEnc;
  final String? clientId;
  final SupportSender sender;
  final String text;
  final DateTime at;
  final SupportDelivery delivery;

  bool get isMine => sender == SupportSender.person;

  SupportMessage copyWith({SupportDelivery? delivery}) => SupportMessage(
    idEnc: idEnc,
    clientId: clientId,
    sender: sender,
    text: text,
    at: at,
    delivery: delivery ?? this.delivery,
  );

  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    final id = json['idEnc'];
    final text = json['text'];
    final at = json['at'];
    if (id is! String || id.isEmpty || text is! String || at is! String) {
      throw const FormatException('Invalid support message');
    }
    return SupportMessage(
      idEnc: id,
      sender: SupportSender.fromId(_int(json['kind'])),
      text: text,
      at: DateTime.parse(at),
    );
  }
}

/// Обращение человека. [unread] — строки колл-центра и системы, которых он не видел.
class SupportConversation {
  const SupportConversation({
    required this.idEnc,
    required this.status,
    required this.startedAt,
    required this.lastMessageAt,
    required this.unread,
  });

  final String idEnc;
  final SupportStatus status;
  final DateTime startedAt;
  final DateTime lastMessageAt;
  final int unread;

  bool get isClosed => status == SupportStatus.closed;

  SupportConversation copyWith({SupportStatus? status, int? unread}) =>
      SupportConversation(
        idEnc: idEnc,
        status: status ?? this.status,
        startedAt: startedAt,
        lastMessageAt: lastMessageAt,
        unread: unread ?? this.unread,
      );

  factory SupportConversation.fromJson(Map<String, dynamic> json) {
    final id = json['idEnc'];
    final started = json['startedAt'];
    final last = json['lastMessageAt'];
    if (id is! String || id.isEmpty || started is! String || last is! String) {
      throw const FormatException('Invalid support conversation');
    }
    return SupportConversation(
      idEnc: id,
      status: SupportStatus.fromId(_int(json['status'])),
      startedAt: DateTime.parse(started),
      lastMessageAt: DateTime.parse(last),
      unread: (_int(json['unread']) ?? 0).clamp(0, 1 << 20),
    );
  }
}

/// Что нужно экрану поддержки при открытии: включён ли чат, телефон и часы
/// колл-центра на языке человека и его последнее обращение.
class SupportState {
  const SupportState({
    required this.enabled,
    required this.callCenterPhone,
    required this.workingHours,
    required this.maxLength,
    this.conversation,
  });

  final bool enabled;
  final String callCenterPhone;
  final String workingHours;
  final int maxLength;
  final SupportConversation? conversation;

  int get unread => conversation?.unread ?? 0;

  factory SupportState.fromJson(Map<String, dynamic> json) {
    final conversation = json['conversation'];
    return SupportState(
      enabled: json['enabled'] != false,
      callCenterPhone: _text(json['callCenterPhone']),
      workingHours: _text(json['workingHours']),
      maxLength: (_int(json['maxLength']) ?? 2000).clamp(1, 1 << 16),
      conversation: conversation == null
          ? null
          : SupportConversation.fromJson(_map(conversation)),
    );
  }
}

/// Строки последнего обращения: при первом чтении — последняя страница, при
/// опросе — только новее переданной.
class SupportThread {
  const SupportThread({
    required this.messages,
    this.conversation,
    this.hasOlder = false,
  });

  final SupportConversation? conversation;
  final List<SupportMessage> messages;
  final bool hasOlder;

  factory SupportThread.fromJson(Map<String, dynamic> json) {
    final conversation = json['conversation'];
    final messages = json['messages'];
    if (messages is! List) throw const FormatException('Invalid thread');
    return SupportThread(
      conversation: conversation == null
          ? null
          : SupportConversation.fromJson(_map(conversation)),
      messages: [
        for (final item in messages) SupportMessage.fromJson(_map(item)),
      ],
      hasOlder: json['hasOlder'] == true,
    );
  }
}

/// Ответ на отправку. [duplicate] — этот `clientId` уже был принят раньше и
/// возвращена исходная строка (повтор после обрыва связи).
class SupportSendResult {
  const SupportSendResult({
    required this.message,
    required this.conversation,
    required this.duplicate,
  });

  final SupportMessage message;
  final SupportConversation conversation;
  final bool duplicate;

  factory SupportSendResult.fromJson(Map<String, dynamic> json) =>
      SupportSendResult(
        message: SupportMessage.fromJson(_map(json['message'])),
        conversation: SupportConversation.fromJson(_map(json['conversation'])),
        duplicate: json['duplicate'] == true,
      );
}

int? _int(Object? value) => value is int
    ? value
    : value is num
    ? value.toInt()
    : null;

String _text(Object? value) => value is String ? value.trim() : '';

Map<String, dynamic> _map(Object? data) {
  if (data is Map<String, dynamic>) return data;
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const FormatException('Expected an object');
}
