import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/notification_models.dart';

/// UI groups only; server category IDs and preferences stay unchanged.
enum NotificationSettingsGroup {
  study,
  campus,
  account;

  String label(AppLocalizations l10n) => switch (this) {
    study => l10n.notificationGroupStudy,
    campus => l10n.notificationGroupCampus,
    account => l10n.notificationGroupAccount,
  };
}

NotificationSettingsGroup notificationSettingsGroup(int id) =>
    switch (NotificationCategory.fromId(id)) {
      NotificationCategory.testing ||
      NotificationCategory.tasks ||
      NotificationCategory.vlectures ||
      NotificationCategory.syllabus ||
      NotificationCategory.timetable ||
      NotificationCategory.documents ||
      NotificationCategory.kpi => NotificationSettingsGroup.study,
      NotificationCategory.account ||
      NotificationCategory.support => NotificationSettingsGroup.account,
      _ => NotificationSettingsGroup.campus,
    };

/// Compare instants; retain server order for notices with identical timestamps.
List<AppNotification> notificationsNewestFirst(List<AppNotification> items) {
  final indexed = items.indexed.toList()
    ..sort((a, b) {
      final time = b.$2.at.compareTo(a.$2.at);
      return time == 0 ? a.$1.compareTo(b.$1) : time;
    });
  return [for (final entry in indexed) entry.$2];
}

/// Название раздела уведомлений на языке приложения.
String notificationCategoryLabel(AppLocalizations l10n, int categoryId) =>
    switch (NotificationCategory.fromId(categoryId)) {
      NotificationCategory.announcements =>
        l10n.notificationCategoryAnnouncements,
      NotificationCategory.events => l10n.notificationCategoryEvents,
      NotificationCategory.clubs => l10n.notificationCategoryClubs,
      NotificationCategory.testing => l10n.notificationCategoryTesting,
      NotificationCategory.tasks => l10n.notificationCategoryTasks,
      NotificationCategory.vlectures => l10n.notificationCategoryVlectures,
      NotificationCategory.syllabus => l10n.notificationCategorySyllabus,
      NotificationCategory.timetable => l10n.notificationCategoryTimetable,
      NotificationCategory.kpi => l10n.notificationCategoryKpi,
      NotificationCategory.account => l10n.notificationCategoryAccount,
      NotificationCategory.banners => l10n.notificationCategoryBanners,
      NotificationCategory.students => l10n.notificationCategoryStudents,
      NotificationCategory.activity => l10n.notificationCategoryActivity,
      NotificationCategory.support => l10n.notificationCategorySupport,
      NotificationCategory.documents => l10n.documentsTitle,
      NotificationCategory.dormitories => l10n.dormitoryTitle,
      null => l10n.notificationsTitle,
    };

IconData notificationCategoryIcon(int categoryId) =>
    switch (NotificationCategory.fromId(categoryId)) {
      NotificationCategory.announcements => Icons.campaign_outlined,
      NotificationCategory.events => Icons.event_available_outlined,
      NotificationCategory.clubs => Icons.groups_outlined,
      NotificationCategory.testing => Icons.quiz_outlined,
      NotificationCategory.tasks => Icons.assignment_outlined,
      NotificationCategory.vlectures => Icons.play_circle_outline,
      NotificationCategory.syllabus => Icons.menu_book_outlined,
      NotificationCategory.timetable => Icons.calendar_month_outlined,
      NotificationCategory.kpi => Icons.bar_chart_outlined,
      NotificationCategory.account => Icons.person_outline,
      NotificationCategory.banners => Icons.image_outlined,
      NotificationCategory.students => Icons.emoji_events_outlined,
      NotificationCategory.activity => Icons.star_outline,
      NotificationCategory.support => Icons.support_agent_outlined,
      NotificationCategory.documents => Icons.description_outlined,
      NotificationCategory.dormitories => Icons.apartment_outlined,
      null => Icons.notifications_outlined,
    };
