/// Сообщение push, как его видит приложение.
///
/// Содержимое только подсказывает, куда перейти: данные уведомления всегда
/// перечитываются с сервера.
class PushMessage {
  const PushMessage({
    required this.title,
    required this.body,
    this.link,
    this.idEnc,
    this.urgent = false,
    this.tag,
  });

  final String title;
  final String body;
  final String? link;
  final String? idEnc;
  final bool urgent;
  final String? tag;
}

enum PushPermission { granted, denied, notDetermined }

/// Транспорт push на устройстве (Firebase Cloud Messaging для Android и iOS).
///
/// Вынесен в интерфейс, чтобы остальное приложение и тесты не зависели от
/// Firebase. Если Firebase на сборке не настроен, [initialize] возвращает
/// `false`, а приложение продолжает работать без push.
abstract interface class PushGateway {
  /// `true`, если Firebase настроен и готов. Повторные вызовы дёшевы.
  Future<bool> initialize();

  Future<PushPermission> permission();

  /// Показывает системный запрос на уведомления (если ещё не задавался).
  Future<PushPermission> requestPermission();

  /// Токен этого телефона; `null`, пока он недоступен.
  Future<String?> token();

  /// Удаляет токен на устройстве: старый токен перестаёт принимать push.
  Future<void> deleteToken();

  /// Открывает системные настройки приложения (когда уведомления запрещены).
  /// `false`, если открыть не удалось.
  Future<bool> openSystemSettings();

  /// Платформа для регистрации на сервере: `android` или `ios`.
  String get platform;

  Stream<String> get tokenRefreshes;

  /// Сообщения, пришедшие, пока приложение открыто.
  Stream<PushMessage> get foregroundMessages;

  /// Нажатие на уведомление, когда приложение было в фоне.
  Stream<PushMessage> get openedMessages;

  /// Уведомление, нажатием на которое запущено закрытое приложение.
  Future<PushMessage?> initialMessage();
}
