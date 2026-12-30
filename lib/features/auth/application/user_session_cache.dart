import 'package:flutter_application_1/features/student/attendance/application/attendance_action_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import '../../admissions/documents/data/applicant_contract.dart';
import '../../notifications/application/notifications_providers.dart';
import 'mobile_sessions_provider.dart';
import '../../support/application/support_providers.dart';
import '../../admissions/account/application/applicant_self_provider.dart';
import '../../student/academic_calendar/application/academic_calendar_controller.dart';
import '../../student/academic_calendar/application/academic_calendar_repository_provider.dart';

import '../../student/attendance/application/attendance_summary_provider.dart';
import '../../student/attestation/application/grades_providers.dart';
import '../../student/documents/application/documents_providers.dart';
import '../../student/documents/application/signing_controller.dart';
import '../../student/profile/application/person_card_controller.dart';
import '../../student/profile/application/profile_photo_controller.dart';
import '../../student/remote_courses/application/remote_courses_providers.dart';
import '../../student/remote_courses/application/remote_work_controller.dart';
import '../../student/schedule/application/schedule_controller.dart';
import '../../student/schedule/application/schedule_references_controller.dart';
import '../../student/syllabus/application/syllabus_providers.dart';
import '../../student/teacher_rating/application/teacher_rating_controller.dart';

void invalidateUserSessionCache(Ref ref) {
  unawaited(ApplicantContractRepository.clearCache().catchError((Object _) {}));
  ref.invalidate(applicantContractProvider);
  ref.invalidate(supportStateProvider);
  ref.invalidate(supportChatProvider);
  ref.invalidate(applicantSelfProvider);
  ref.invalidate(calendarYearsProvider);
  ref.invalidate(calendarTypesProvider);
  ref.invalidate(calendarSelectionProvider);
  ref.invalidate(academicCalendarProvider);
  ref.invalidate(academicCalendarRepositoryProvider);
  ref.invalidate(mobileSessionsProvider);
  ref.invalidate(scheduleProvider);
  ref.invalidate(currentScheduleProvider);
  ref.invalidate(scheduleReferencesProvider);
  ref.invalidate(attendanceStatusProvider);
  ref.invalidate(confirmedAttendanceProvider);
  ref.invalidate(attendanceActionProvider);
  ref.invalidate(attendanceLocationProgressProvider);
  ref.invalidate(myAttendanceSummaryProvider);
  ref.invalidate(attestationProvider);
  ref.invalidate(gradeJournalProvider);
  ref.invalidate(gradesRepositoryProvider);
  unawaited(
    ref.read(documentFilesProvider).clear().catchError((Object _) {}),
  );
  ref.invalidate(documentsSummaryProvider);
  ref.invalidate(documentServicesProvider);
  ref.invalidate(serviceFormProvider);
  ref.invalidate(documentSectionProvider);
  ref.invalidate(documentProvider);
  ref.invalidate(ecpStateProvider);
  // Only memory: the operation itself is kept on the device per account.
  ref.invalidate(signingProvider);
  ref.invalidate(documentsRepositoryProvider);
  ref.invalidate(profilePhotoBytesProvider);
  ref.invalidate(profilePhotoRequirementProvider);
  ref.invalidate(profilePhotoControllerProvider);
  ref.invalidate(inboxProvider);
  ref.invalidate(unreadCountProvider);
  ref.invalidate(notificationPrefsProvider);
  ref.invalidate(incomingPushProvider);
  ref.invalidate(notificationNavigationProvider);
  ref.invalidate(personCardProvider);
  ref.invalidate(cardListsProvider);
  ref.invalidate(syllabusListProvider);
  ref.invalidate(curriculumProvider);
  ref.invalidate(syllabusDetailsProvider);
  ref.invalidate(teacherRatingsProvider);
  ref.invalidate(remoteCoursesProvider);
  ref.invalidate(remoteSubjectNamesProvider);
  ref.invalidate(remoteWorkProvider);
  ref.invalidate(remoteWorkControllerProvider);
  ref.invalidate(remoteUploadRulesProvider);
  ref.invalidate(remoteCoursesRepositoryProvider);
}
