import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/notification_models.dart';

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
      null => Icons.notifications_outlined,
    };
