import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/application/notifications_providers.dart';
import '../../notifications/application/push_controller.dart';
import '../../student/attendance/application/attendance_summary_provider.dart';
import '../../student/profile/application/profile_photo_controller.dart';
import '../../student/schedule/application/schedule_controller.dart';
import '../../student/schedule/application/schedule_references_controller.dart';

void invalidateUserSessionCache(Ref ref) {
  ref.invalidate(scheduleProvider);
  ref.invalidate(scheduleReferencesProvider);
  ref.invalidate(attendanceStatusProvider);
  ref.invalidate(attendanceActionProvider);
  ref.invalidate(myAttendanceSummaryProvider);
  ref.invalidate(profilePhotoBytesProvider);
  ref.invalidate(profilePhotoRequirementProvider);
  ref.invalidate(profilePhotoControllerProvider);
  ref.invalidate(inboxProvider);
  ref.invalidate(unreadCountProvider);
  ref.invalidate(notificationPrefsProvider);
  ref.invalidate(incomingPushProvider);
  ref.invalidate(notificationNavigationProvider);
}
