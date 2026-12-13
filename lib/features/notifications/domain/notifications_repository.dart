import 'notification_models.dart';

/// Входящие, настройки и регистрация телефона для push.
///
/// Все вызовы относятся к текущей учётной записи (сервер ограничивает данные
/// владельцем токена); правила отключения разделов, тихих часов и сводки
/// применяет сервер, приложение их не дублирует.
abstract interface class NotificationsRepository {
  Future<InboxPage> list({
    NotificationScope scope = NotificationScope.all,
    NotificationCategory? category,
    int page = 1,
    int pageSize = 30,
    required String lang,
  });

  Future<InboxCount> count();

  Future<void> markRead(List<String> idsEnc);

  Future<void> markAllRead({NotificationCategory? category});

  /// «Ознакомлен(а)» для объявления, которое этого требует.
  Future<void> confirm(String idEnc);

  Future<NotificationPrefs> getPrefs();

  Future<NotificationPrefs> savePrefs({
    Set<int>? muted,
    PushMode? pushMode,
    bool? quietEnabled,
    int? quietFrom,
    int? quietTo,
  });

  /// Регистрирует Firebase-токен этого телефона для текущей сессии.
  ///
  /// [deviceKey] — ключ установки, тот же, что при входе. [version] растёт с каждой
  /// регистрацией и снятием: сервер отбрасывает устаревшие (меньший номер).
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String deviceKey,
    required int version,
    required String locale,
    String? appVersion,
  });

  /// Снимает регистрацию этого телефона (выход или выключение push).
  Future<void> removeDevice(
    String token, {
    required String deviceKey,
    required int version,
  });

  /// Тестовый push на этот телефон. `false`, если сервер не нашёл регистрацию.
  Future<bool> sendTestPush();
}

enum NotificationsFailureKind { network, unauthorized, forbidden, invalid }

/// Типизированная ошибка для безопасного состояния UI.
class NotificationsFailure implements Exception {
  const NotificationsFailure({required this.kind, this.statusCode, this.code});
  final NotificationsFailureKind kind;
  final int? statusCode;

  /// Код отказа сервера (например `push_not_delivered`), если он есть.
  final String? code;
}
