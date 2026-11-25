// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'UTS Mobile';

  @override
  String get applicant => 'Applicant';

  @override
  String get student => 'Student';

  @override
  String get tuitionTitle => 'Tuition fees';

  @override
  String get academicYear => 'Academic year';

  @override
  String get perYear => 'per year';

  @override
  String get demoData => 'Demo data';

  @override
  String get demoWarning => 'Prices are for testing purposes only.';

  @override
  String get tuitionUnavailable => 'Tuition fees are not published yet';

  @override
  String get retry => 'Retry';

  @override
  String get authCheckingSession => 'Checking the server session…';

  @override
  String get authProfileSyncing => 'Loading profile data…';

  @override
  String get authProfileSyncUnavailable =>
      'You are signed in, but profile data is temporarily unavailable.';

  @override
  String get authCancelLogin => 'Cancel sign-in';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get quickSettingsTitle => 'Quick settings';

  @override
  String get appLanguage => 'App language';

  @override
  String get admissionBannerLabel => 'UNIVERSITY ADMISSIONS';

  @override
  String get admissionBannerTitle => 'Your journey starts here';

  @override
  String get admissionBannerDescription =>
      'Everything future students need in one app.';

  @override
  String get admissionSection => 'Admissions';

  @override
  String get programsTitle => 'Educational programs';

  @override
  String get programsSubtitle => 'Programs and fields of study';

  @override
  String get tuitionSubtitle => 'Tuition information';

  @override
  String get calendarTitle => 'Admission calendar';

  @override
  String get calendarSubtitle => 'Important dates';

  @override
  String get documentsTitle => 'Documents';

  @override
  String get documentsSubtitle => 'Required admission documents';

  @override
  String get dormitoryTitle => 'Dormitory';

  @override
  String get dormitorySubtitle => 'Accommodation and housing';

  @override
  String get contactsTitle => 'Contacts';

  @override
  String get contactsSubtitle => 'Admissions office';

  @override
  String get admissionInfo =>
      'Admission information will be updated when official university data becomes available.';

  @override
  String get tuitionSearch => 'Search educational programs';

  @override
  String get tuitionDemoWarning =>
      'Demo prices. These are not official tuition fees.';

  @override
  String get tuitionDataSource => 'Data source';

  @override
  String get tuitionApiUnavailable => 'Tuition API is not connected yet';

  @override
  String get tuitionNoResults => 'No programs found';

  @override
  String get tuitionYear => 'Academic year';

  @override
  String get calendarDemoWarning =>
      'Demo events. These dates are not official admissions deadlines.';

  @override
  String get calendarApiUnavailable =>
      'The server calendar is not connected yet. Official dates have not been published.';

  @override
  String get calendarLoadError => 'Could not load the calendar';

  @override
  String get calendarPreviousMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get calendarChooseMonth => 'Choose a date, month and year';

  @override
  String get calendarEventsForDay => 'Events for the day';

  @override
  String get calendarNoEvents => 'There are no events on the selected day';

  @override
  String get calendarUpcoming => 'Upcoming events';

  @override
  String get calendarNoUpcoming => 'There are no upcoming events';

  @override
  String get calendarLocation => 'Location';

  @override
  String get calendarClose => 'Close';

  @override
  String get mobileSessionsTitle => 'Active mobile sessions';

  @override
  String get mobileSessionsRetry => 'Try again';

  @override
  String get mobileSessionsEmpty => 'No active sessions';

  @override
  String get mobileSessionsLogoutOthers => 'Sign out on other devices';

  @override
  String get mobileSessionsLogoutAll => 'Sign out on all devices';

  @override
  String get mobileSessionsPassword => 'Current password';

  @override
  String get mobileSessionsConfirm => 'Confirm';

  @override
  String get mobileSessionsCurrent => 'This device';

  @override
  String get mobileSessionsRevoke => 'Revoke session';

  @override
  String get mobileSessionsActionFailed => 'Could not update sessions';

  @override
  String get calendarTypeDocuments => 'Document submission';

  @override
  String get calendarTypeExam => 'Entrance assessments';

  @override
  String get calendarTypeConsultation => 'Consultation';

  @override
  String get calendarTypeResults => 'Results publication';

  @override
  String get calendarTypeOther => 'Other event';

  @override
  String get levelBachelor => 'Bachelor\'s';

  @override
  String get levelMaster => 'Master\'s';

  @override
  String get levelDoctorate => 'Doctorate';

  @override
  String get documentsActualityWarning =>
      'The list is based on university-published PDFs. Confirm it for the current admissions campaign. An electronic copy does not replace an original.';

  @override
  String documentsProgress(int prepared, int total) {
    return 'Prepared: $prepared of $total';
  }

  @override
  String get documentsOpenOriginal => 'Open original PDF';

  @override
  String get documentsDetails => 'Detailed requirements';

  @override
  String get requirementRequired => 'Required';

  @override
  String get requirementConditional => 'If applicable / conditional';

  @override
  String get requirementUnspecified => 'To be confirmed';

  @override
  String get documentsOriginalRequired => 'Original required';

  @override
  String documentsCopies(int count) {
    return 'Copies: $count';
  }

  @override
  String get documentsSeeOriginal => 'See the original list';

  @override
  String get documentsOriginalTitle => 'Original list';

  @override
  String get documentsPdfError =>
      'The PDF could not be verified. Retry or open the original link.';

  @override
  String get documentsPdfReady =>
      'The PDF was verified. Open it in the in-app browser for zooming and page scrolling.';

  @override
  String get documentsViewInApp => 'Open in app';

  @override
  String get documentsOpenBrowser => 'Open in browser';

  @override
  String get applicationSectionTitle => 'Preliminary document review';

  @override
  String get applicationSectionSubtitle =>
      'Demo application without server submission';

  @override
  String get applicationEntryTitle => 'Document submission';

  @override
  String get applicationEntrySubtitle =>
      'Submit, check an application, and view required documents';

  @override
  String get applicationSectionDescription =>
      'This section is intended for a preliminary document review by the admissions office.';

  @override
  String get applicationReleaseUnavailable =>
      'Application submission and access are currently unavailable because the university service is not connected yet.';

  @override
  String get applicationDemoWarning =>
      'Demo mode: do not enter real personal data. Nothing is sent to the university.';

  @override
  String get applicationCreate => 'Submit documents';

  @override
  String get applicationCheck => 'Check application';

  @override
  String get applicationNext => 'Next';

  @override
  String get applicationBack => 'Back';

  @override
  String get applicationStepProgram => 'Level and program';

  @override
  String get applicationStepProfile => 'Profile';

  @override
  String get applicationStepDocuments => 'Documents';

  @override
  String get applicationStepReview => 'Review';

  @override
  String get applicationLevel => 'Education level';

  @override
  String get applicationProgram => 'Educational program';

  @override
  String get applicationDemoPrograms =>
      'Demo programs: the API does not classify programs by level yet';

  @override
  String get applicationPersonalWarning =>
      'Do not use real personal data; this form works only in memory.';

  @override
  String get applicationLastName => 'Last name';

  @override
  String get applicationFirstName => 'First name';

  @override
  String get applicationMiddleName => 'Middle name (optional)';

  @override
  String get applicationPhone => 'Phone';

  @override
  String get applicationEmail => 'Email (optional)';

  @override
  String get applicationRequired => 'Complete the required field';

  @override
  String get applicationInvalidEmail => 'Enter a valid email';

  @override
  String get applicationFakeFilesWarning =>
      'Attachments are simulated using fictional file names only.';

  @override
  String get applicationNoAttachment => 'No demo attachment';

  @override
  String get applicationAttachDemo => 'Attach demo file';

  @override
  String get applicationRemoveAttachment => 'Remove demo file';

  @override
  String get applicationApplicant => 'Applicant';

  @override
  String applicationAttachedCount(int count, int total) {
    return 'Attached: $count of $total';
  }

  @override
  String get applicationSubmit => 'Submit for preliminary review';

  @override
  String get applicationCreated => 'Demo application created';

  @override
  String get applicationNumber => 'Application number';

  @override
  String get applicationAccessCode => 'Secret code';

  @override
  String get applicationSaveCode =>
      'Save the number and code. These demo credentials disappear after app restart.';

  @override
  String get applicationMemoryWarning =>
      'Demo applications exist only in memory and disappear after restart. The secret code is not saved.';

  @override
  String get applicationAccessDenied => 'Incorrect number or secret code';

  @override
  String get applicationNotFound =>
      'Application not found, or the number and secret code do not match';

  @override
  String get applicationChecking => 'Checking…';

  @override
  String get applicationShowCode => 'Show secret code';

  @override
  String get applicationHideCode => 'Hide secret code';

  @override
  String get applicationRecentTitle => 'Recently opened applications';

  @override
  String get applicationRecentEmpty =>
      'Applications you access during this session will appear here.';

  @override
  String get applicationOpen => 'Open application';

  @override
  String get applicationCreatedAt => 'Created';

  @override
  String get applicationStatus => 'Status';

  @override
  String get applicationHistory => 'Status history';

  @override
  String get applicationDocumentsTitle => 'Required documents';

  @override
  String get applicationDocumentsDescription =>
      'Bachelor\'s, master\'s, doctorate';

  @override
  String get applicationDocumentsOpen => 'View list';

  @override
  String get applicationPreApprovedNotice =>
      'Preliminary review passed. This is not university admission.';

  @override
  String get applicationReplaceDemo => 'Replace demo attachment';

  @override
  String get applicationResubmit => 'Resubmit corrections';

  @override
  String get applicationDebugStatus => 'Debug: change status';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusSubmitted => 'Submitted';

  @override
  String get statusUnderReview => 'Under review';

  @override
  String get statusRevisionRequired => 'Revision required';

  @override
  String get statusPreApproved => 'Pre-approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get demoProgramBachelor => 'Demo: bachelor\'s program';

  @override
  String get demoProgramMaster => 'Demo: master\'s program';

  @override
  String get demoProgramDoctorate => 'Demo: doctorate program';

  @override
  String get applicationAddress => 'Residential address';

  @override
  String get applicationStudyMode => 'Mode of study';

  @override
  String get applicationFundingType => 'Funding type';

  @override
  String get applicationFullTime => 'Full-time';

  @override
  String get applicationPartTime => 'Part-time';

  @override
  String get applicationGrant => 'Scholarship grant';

  @override
  String get applicationPaid => 'Tuition-funded';

  @override
  String get applicationPreview => 'Preview application';

  @override
  String get attendanceTitle => 'Attendance';

  @override
  String get attendanceScanQr => 'Scan QR';

  @override
  String get attendancePinLabel => 'Four-digit code';

  @override
  String get attendanceCheckin => 'Check in';

  @override
  String get attendanceMarked => 'Attendance marked';

  @override
  String get attendanceNotMarked => 'Not marked';

  @override
  String get attendanceCodeNotYet => 'Code entry is not open yet';

  @override
  String get attendanceCodeClosed => 'Code check-in has closed';

  @override
  String get attendanceCodeOff => 'Code check-in is disabled';

  @override
  String get attendanceUnavailable => 'Attendance check-in is unavailable';

  @override
  String attendanceSeconds(int seconds) {
    return 'Changes in $seconds sec.';
  }

  @override
  String get attendanceCameraPermission =>
      'Camera access is unavailable. Allow it in device settings.';

  @override
  String get attendanceInvalidQr =>
      'This QR does not belong to the lesson or uses an untrusted address.';

  @override
  String get attendanceSending => 'Submitting attendance…';

  @override
  String get attendancePresent => 'Attendance marked successfully';

  @override
  String get attendanceLate => 'Late attendance recorded';

  @override
  String get attendanceAlready => 'Attendance was already marked';

  @override
  String get attendanceAlreadyTeacher =>
      'Attendance was already marked by the teacher';

  @override
  String get attendanceCorrected => 'Attendance status corrected';

  @override
  String get attendanceBadRequest =>
      'The code or QR is invalid, or the check-in window is closed.';

  @override
  String get attendanceUnauthorized => 'Please sign in again.';

  @override
  String get attendanceForbidden =>
      'You do not have access to attendance check-in.';

  @override
  String get attendanceRateLimited => 'Too many attempts. Try again later.';

  @override
  String get attendanceServerError => 'The server is temporarily unavailable.';

  @override
  String get attendanceNetworkError => 'Could not connect to the server.';

  @override
  String get attendanceClose => 'Close scanner';

  @override
  String get scheduleTitle => 'Schedule';

  @override
  String get scheduleCurrentWeek => 'Current week';

  @override
  String get scheduleDetails => 'Lesson details';

  @override
  String get scheduleLoading => 'Loading schedule…';

  @override
  String get scheduleNoLessons => 'No lessons';

  @override
  String get scheduleViewByDay => 'By day';

  @override
  String get scheduleViewWeekList => 'List';

  @override
  String get scheduleNoLessonsWeek => 'No lessons this week';

  @override
  String get scheduleNoLessonsWeekMessage =>
      'There are no lessons in the selected academic week.';

  @override
  String get scheduleSemester => 'Semester';

  @override
  String scheduleAcademicWeek(int week) {
    return 'Academic week $week';
  }

  @override
  String scheduleLessonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons',
      one: '$count lesson',
    );
    return '$_temp0';
  }

  @override
  String get scheduleInvalidWeekTitle => 'Could not confirm an empty week';

  @override
  String get scheduleInvalidWeekMessage =>
      'Some schedule dates or group assignments contain invalid data.';

  @override
  String get studentHomeTab => 'Home';

  @override
  String get studentProfile => 'Profile';

  @override
  String get studentGreeting => 'Hello';

  @override
  String get studentUpcomingLessons => 'Upcoming lessons';

  @override
  String get studentOpenSchedule => 'Open schedule';

  @override
  String get studentScheduleUnavailable =>
      'Schedule is temporarily unavailable';

  @override
  String get studentNoUpcomingLessons => 'No upcoming lessons';

  @override
  String get studentLesson => 'Lesson';

  @override
  String get studentUniversityServices => 'University services';

  @override
  String get studentScheduleServiceSubtitle => 'Classes and academic weeks';

  @override
  String get studentMyAttendance => 'My attendance';

  @override
  String get studentAttendanceServiceSubtitle => 'Statistics and history';

  @override
  String get studentPersonalInfo => 'Personal information';

  @override
  String get studentFullName => 'Full name';

  @override
  String get studentGroup => 'Study group';

  @override
  String get studentSettings => 'Settings';

  @override
  String get studentSecurity => 'Security';

  @override
  String get studentServerSession => 'Server authorization';

  @override
  String get studentServerSessionDescription =>
      'Access is confirmed by a secure server session';

  @override
  String get studentLogout => 'Sign out';

  @override
  String get studentLogoutConfirm => 'Sign out of the student account?';

  @override
  String get profilePhotoChange => 'Change photo';

  @override
  String get profilePhotoChooseGallery => 'Choose from gallery';

  @override
  String get profilePhotoTakePhoto => 'Take a photo';

  @override
  String get profilePhotoDelete => 'Delete photo';

  @override
  String get profilePhotoDeleteConfirm => 'Delete your profile photo?';

  @override
  String get profilePhotoUpdated => 'Photo updated';

  @override
  String get profilePhotoDeleted => 'Photo deleted';

  @override
  String get profilePhotoUploadFailed => 'Could not upload the photo';

  @override
  String get profilePhotoRejected => 'Photo rejected';

  @override
  String get profilePhotoRejectionReason => 'Rejection reason';

  @override
  String get profilePhotoInvalidFile => 'Choose a JPEG, PNG or WebP image.';

  @override
  String get profilePhotoTooLarge => 'The photo file is too large.';

  @override
  String get profilePhotoNoAccess =>
      'You do not have access to change the photo.';

  @override
  String get profilePhotoTimeout =>
      'Photo verification took too long. Try again.';

  @override
  String get profilePhotoReplacementRequired =>
      'Your profile photo must be replaced';

  @override
  String get profileEditData => 'Edit profile data';

  @override
  String get profileUsername => 'Username';

  @override
  String get profilePhone => 'Phone';

  @override
  String get profilePhoneEmptyHint => 'Leave empty to keep the current number';

  @override
  String get profileUsernameTooShort =>
      'Username must contain at least four characters';

  @override
  String get profileUsernameInvalid =>
      'Use Latin letters, digits, dot, underscore or hyphen';

  @override
  String get profilePhoneInvalid => 'Enter the number as +7XXXXXXXXXX';

  @override
  String get profileNoChanges => 'No changes';

  @override
  String get profileSave => 'Save';

  @override
  String get profileDataUpdated => 'Profile data updated';

  @override
  String get profileChangePassword => 'Change password';

  @override
  String get profileCurrentPassword => 'Current password';

  @override
  String get profileNewPassword => 'New password';

  @override
  String get profileConfirmPassword => 'Confirm new password';

  @override
  String get profileCurrentPasswordRequired => 'Enter your current password';

  @override
  String get profilePasswordTooShort =>
      'Password must contain at least six characters';

  @override
  String get profilePasswordsDoNotMatch => 'Passwords do not match';

  @override
  String get profilePasswordChanged => 'Password changed';

  @override
  String get profileInvalidCurrentPassword => 'Current password is incorrect';

  @override
  String get profileUsernameTaken => 'This username is already taken';

  @override
  String get profileSessionEnded => 'Your session ended. Sign in again.';

  @override
  String get profileUpdateForbidden =>
      'You do not have access to update the profile';

  @override
  String get profileUpdateRateLimited => 'Too many attempts. Try again later.';

  @override
  String get profileUpdateTimeout =>
      'The server did not respond in time. Try again.';

  @override
  String get profileUpdateConnection => 'Could not connect to the UTS server';

  @override
  String get profileUpdateServer => 'The server is temporarily unavailable';

  @override
  String get profileUpdateFailed => 'Could not update the profile';

  @override
  String get profileUpdateSavedPendingSync =>
      'Your change was saved, but the profile could not be refreshed yet.';

  @override
  String get profileRetrySync => 'Retry refresh';

  @override
  String get scheduleLessonsTab => 'Lessons';

  @override
  String get attendanceOverall => 'Overall statistics';

  @override
  String get attendanceRate => 'Attendance';

  @override
  String get attendanceRateWithExcused => 'Including excused';

  @override
  String get attendanceMarkedCount => 'Marks';

  @override
  String get attendancePresentCount => 'Present';

  @override
  String get attendanceLateCount => 'Late';

  @override
  String get attendanceAbsentCount => 'Absent';

  @override
  String get attendanceExcusedCount => 'Excused';

  @override
  String get attendanceMadeUpCount => 'Made up';

  @override
  String get attendanceBySubject => 'By subject';

  @override
  String get attendanceHistory => 'History';

  @override
  String get attendanceNoSubjectStats => 'No subject statistics yet';

  @override
  String get attendanceNoHistory => 'Absence history is empty';

  @override
  String get attendanceUnknownSubject => 'Subject name unavailable';

  @override
  String get attendanceReferencesPartial =>
      'Some subject names are temporarily unavailable.';

  @override
  String get attendanceEmptyTitle => 'No statistics yet';

  @override
  String get attendanceEmptyMessage =>
      'Attendance will appear here after marks are recorded.';

  @override
  String get attendanceSummaryUnauthorized =>
      'Your session expired. Sign in again.';

  @override
  String get attendanceSummaryForbidden =>
      'You do not have access to attendance statistics.';

  @override
  String get attendanceSummaryInvalid => 'The server returned invalid data.';

  @override
  String get attendanceSummaryNetwork =>
      'Could not load statistics. Check your connection.';

  @override
  String get attendanceStatusAbsent => 'Absent';

  @override
  String get attendanceStatusLate => 'Late';

  @override
  String get attendanceStatusExcused => 'Excused';

  @override
  String get attendanceStatusPresent => 'Present';

  @override
  String get attendanceStatusUnknown => 'Unknown status';

  @override
  String get attendanceMadeUp => 'Made up';

  @override
  String attendanceWeek(int week) {
    return 'Week $week';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications yet';

  @override
  String get notificationsEmptyUnread => 'No unread notifications';

  @override
  String get notificationsEmptyConfirm => 'Nothing needs your acknowledgement';

  @override
  String get notificationsLoadError => 'Could not load notifications';

  @override
  String get notificationsRetry => 'Retry';

  @override
  String get notificationsFilterAll => 'All';

  @override
  String get notificationsFilterUnread => 'Unread';

  @override
  String get notificationsFilterConfirm => 'To acknowledge';

  @override
  String get notificationsAllSections => 'All sections';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsConfirm => 'Acknowledge';

  @override
  String get notificationsConfirmed => 'You acknowledged this';

  @override
  String get notificationsConfirmFailed =>
      'Could not confirm. Please try again.';

  @override
  String get notificationsEmergency => 'Emergency';

  @override
  String notificationsCollapsed(int count) {
    return 'Similar: $count';
  }

  @override
  String notificationsFrom(String sender) {
    return 'From: $sender';
  }

  @override
  String get notificationsOpen => 'Open';

  @override
  String get notificationsSettings => 'Notification settings';

  @override
  String get notificationsSettingsSubtitle => 'Sections, push, quiet hours';

  @override
  String notificationsUnreadBadge(int count) {
    return 'Unread: $count';
  }

  @override
  String get notificationSettingsSections => 'Sections';

  @override
  String get notificationSettingsSectionsHint =>
      'A switched-off section sends no notifications. Important notices and anything about your account cannot be switched off.';

  @override
  String get notificationSettingsPush => 'Push notifications';

  @override
  String get notificationSettingsPushHint =>
      'Notifications arrive on this phone even when the app is closed.';

  @override
  String get notificationSettingsThisDevice => 'On this device';

  @override
  String get notificationSettingsCheck => 'Check';

  @override
  String notificationSettingsDevices(int count) {
    return 'Connected devices: $count';
  }

  @override
  String get notificationSettingsPushInstant => 'Right away';

  @override
  String notificationSettingsPushDigest(String hour) {
    return 'Evening digest, at $hour';
  }

  @override
  String get notificationSettingsPushOff => 'Do not send push';

  @override
  String get notificationSettingsQuietHours => 'Quiet hours';

  @override
  String get notificationSettingsQuietHint =>
      'No pushes arrive during this time; one summary comes in the morning. Emergency alerts always arrive.';

  @override
  String get notificationSettingsQuietFrom => 'From';

  @override
  String get notificationSettingsQuietTo => 'To';

  @override
  String get notificationSettingsPermissionDenied =>
      'Notifications are blocked in the phone settings. Allow them for the app to receive push.';

  @override
  String get notificationSettingsUnavailable =>
      'Push notifications are unavailable on this device. The notification list works as usual.';

  @override
  String get notificationSettingsTestSent => 'Test notification sent';

  @override
  String get notificationSettingsTestFailed => 'No device accepted the push';

  @override
  String get notificationSettingsSaveFailed => 'Could not save the settings';

  @override
  String get notificationSettingsLoadFailed => 'Could not load the settings';

  @override
  String get notificationCategoryAnnouncements => 'Announcements';

  @override
  String get notificationCategoryEvents => 'Events';

  @override
  String get notificationCategoryClubs => 'Clubs';

  @override
  String get notificationCategoryTesting => 'Tests';

  @override
  String get notificationCategoryTasks => 'Make-up work';

  @override
  String get notificationCategoryVlectures => 'Video lectures';

  @override
  String get notificationCategorySyllabus => 'Syllabi';

  @override
  String get notificationCategoryTimetable => 'Timetable';

  @override
  String get notificationCategoryKpi => 'KPI';

  @override
  String get notificationCategoryAccount => 'Account';

  @override
  String get notificationCategoryBanners => 'Banners';

  @override
  String get notificationCategoryStudents => 'Students';

  @override
  String get notificationCategoryActivity => 'Activity';

  @override
  String get notificationSettingsOpenSettings => 'Open settings';
}
