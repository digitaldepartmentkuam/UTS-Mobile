abstract final class AppStorageKeys {
  static const locale = 'app_locale';
  static const apiEnvironment = 'uts.mobile.api_environment.v1';
  static const environmentMigrationPending =
      'uts.mobile.environment_migration_pending.v1';
  static const dashboardServiceSlots = 'dashboard-service-slots-v1';
  static const admissionChecklistPrefix = 'admission_checklist_';

  /// Выбор «push на этом телефоне», отдельно от системного разрешения.
  static const pushEnabled = 'notifications_push_enabled';

  /// Отметка установки: не сбрасывается при выходе или смене роли.
  static const pushPermissionRequested =
      'notifications_permission_requested_v1';
}
