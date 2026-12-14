abstract final class AppStorageKeys {
  static const locale = 'app_locale';

  /// Выбор «push на этом телефоне», отдельно от системного разрешения.
  static const pushEnabled = 'notifications_push_enabled';

  /// Отметка установки: не сбрасывается при выходе или смене роли.
  static const pushPermissionRequested =
      'notifications_permission_requested_v1';
}
