// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get notificationGroupStudy => 'Study';

  @override
  String get notificationGroupCampus => 'Campus life';

  @override
  String get notificationGroupAccount => 'Account and support';

  @override
  String get notificationAlwaysOn => 'Always enabled';

  @override
  String get notificationsRead => 'Read';

  @override
  String get remoteOpenOutside => 'Open using another app';

  @override
  String get remotePause => 'Pause';

  @override
  String get remotePlay => 'Play';

  @override
  String get remoteCourses => 'Distance courses';

  @override
  String get remoteCourse => 'Distance course';

  @override
  String get remoteWork => 'Assignment';

  @override
  String get remoteUnknownSubject => 'Subject unavailable';

  @override
  String get remoteMissingSubjects => 'Some subject names are unavailable.';

  @override
  String get remoteEmpty => 'You have no distance courses yet.';

  @override
  String get remoteEmptyWork => 'No assignments';

  @override
  String get remoteComplete => 'All assignments accepted';

  @override
  String remoteProgress(String accepted, String total, String percent) {
    return '$accepted of $total accepted · $percent%';
  }

  @override
  String remoteSemester(String number) {
    return 'Semester $number';
  }

  @override
  String remoteWeek(String number) {
    return 'Week $number';
  }

  @override
  String remoteWindow(String start, String end) {
    return 'Assignment window $start–$end';
  }

  @override
  String remoteDue(String date) {
    return 'Due $date';
  }

  @override
  String remoteOpens(String date) {
    return 'Opens $date';
  }

  @override
  String remotePoints(String number) {
    return 'Score $number';
  }

  @override
  String remotePassing(String number) {
    return 'Passing score $number';
  }

  @override
  String get remoteClosed => 'Not open yet';

  @override
  String get remoteOverdue => 'Overdue';

  @override
  String get remoteLate => 'Submitted late';

  @override
  String get remoteAssigned => 'Assigned';

  @override
  String get remoteSubmitted => 'Awaiting review';

  @override
  String get remoteReturned => 'Needs revision';

  @override
  String get remoteAwaiting => 'Awaiting acceptance';

  @override
  String get remoteAccepted => 'Accepted';

  @override
  String get remoteSuperseded => 'Superseded';

  @override
  String get remoteCancelled => 'Cancelled';

  @override
  String get remoteUnknownStatus => 'Unknown status';

  @override
  String get remoteInstructions => 'Instructions';

  @override
  String get remoteMaterials => 'Teacher materials';

  @override
  String get remoteAnswer => 'Answer';

  @override
  String get remoteAnswerText => 'Written answer';

  @override
  String get remoteAnswerFormat => 'Answer format';

  @override
  String get remotePreview => 'Preview answer';

  @override
  String get remotePlain => 'Plain text';

  @override
  String get remoteMath => 'Math';

  @override
  String get remoteChemistry => 'Chemistry';

  @override
  String get remotePhysics => 'Physics';

  @override
  String get remoteCode => 'Code';

  @override
  String get remoteNeedsFile => 'Attach a file';

  @override
  String get remoteNeedsText => 'Enter an answer';

  @override
  String get remoteNeedsEither => 'Write an answer, attach a file, or do both';

  @override
  String get remoteChooseFiles => 'Choose files';

  @override
  String get remoteRemoveFile => 'Remove file';

  @override
  String remoteUploadRules(String count, String megabytes, String types) {
    return 'Up to $count files, $megabytes MB per file. Formats $types.';
  }

  @override
  String remoteFileSize(String number) {
    return '$number MB';
  }

  @override
  String get remoteFileRejected =>
      'Check the selected files’ availability, format and size.';

  @override
  String get remoteHistory => 'Submission history';

  @override
  String remoteAttempt(String number) {
    return 'Attempt $number';
  }

  @override
  String get remoteComment => 'Teacher feedback';

  @override
  String get remoteDownload => 'Download';

  @override
  String get remoteOpen => 'Open';

  @override
  String get remoteFileUnavailable => 'File unavailable';

  @override
  String get remoteStorage =>
      'The file could not be saved. Check available storage.';

  @override
  String get remoteIncomplete =>
      'The download is incomplete. Try downloading again.';

  @override
  String get remoteSend => 'Submit for review';

  @override
  String get remoteResend => 'Resubmit for review';

  @override
  String get remoteSending => 'Uploading answer…';

  @override
  String get remoteWaiting => 'Waiting for the server…';

  @override
  String get remoteChecking => 'Checking submission status…';

  @override
  String get remoteCheckStatus => 'Check status';

  @override
  String get remoteUncertain =>
      'The result is unconfirmed. Your draft is still available.';

  @override
  String get remoteObserved =>
      'The server shows a new attempt with matching details. Check the history before sending again.';

  @override
  String get remoteServerAdvanced =>
      'The assignment status changed on the server. The earlier submission is unconfirmed. Your draft was kept.';

  @override
  String get remoteRetryTitle => 'Retry the action?';

  @override
  String get remoteRetryWarning =>
      'The latest checks found no change. The earlier action could still be saved.';

  @override
  String get remoteSent => 'Answer submitted for review.';

  @override
  String get remoteAccept => 'Accept work';

  @override
  String get remoteAcceptPrompt => 'Confirm that you accept the reviewed work.';

  @override
  String get remoteWorkAccepted => 'Reviewed work accepted.';

  @override
  String get remoteUnavailable =>
      'Distance courses are unavailable in the mobile app.';

  @override
  String get remoteUnauthorized =>
      'The session could not be verified. Refresh the data.';

  @override
  String get remoteForbidden =>
      'You do not have access to this resource or action.';

  @override
  String get remoteNotFound =>
      'The course, assignment or file is no longer available.';

  @override
  String get remoteInvalid =>
      'The action was rejected or the data could not be read. Refresh the assignment and check your answer.';

  @override
  String get remoteTooLarge =>
      'The attachments exceed the request size limit. Reduce the total file size.';

  @override
  String get remoteMaintenance =>
      'Maintenance is in progress. Check the status when access returns.';

  @override
  String get remoteNetwork =>
      'Could not connect. Check your connection and try again.';

  @override
  String get remoteError => 'Could not load the data or complete the action.';

  @override
  String studentLessonDetailsDate(String date, String weekday) {
    return '$weekday, $date';
  }

  @override
  String get attendanceLessonNotStarted => 'The lesson has not started yet';

  @override
  String get attendanceCheckinTitle => 'Attendance check-in';

  @override
  String get attendanceEnterPin => 'Enter your PIN';

  @override
  String get attendanceCheckedIn => 'You’re checked in!';

  @override
  String get attendanceDone => 'Done';

  @override
  String get attendanceVerifiedStatus => 'Current attendance status';

  @override
  String get attendanceVerifying => 'Checking attendance…';

  @override
  String get attendanceUnconfirmed => 'Could not confirm check-in';

  @override
  String get attendanceUnconfirmedBody =>
      'The result is still unknown. Check your attendance status.';

  @override
  String get attendanceAuthorizationRefreshed =>
      'Session refreshed. Try checking in again.';

  @override
  String get attendanceStatusCheckFailed =>
      'Could not load the status. Check again.';

  @override
  String get attendanceRetryAfterCheck =>
      'The server does not show a mark yet. You can retry manually.';

  @override
  String get attendanceCheckStatus => 'Check status';

  @override
  String get attendanceCheckinFailed => 'Check-in failed';

  @override
  String get attendanceScanAgain => 'Scan another QR code';

  @override
  String attendancePreviousStatus(String status) {
    return 'Previous status: $status';
  }

  @override
  String attendanceLastKnown(String status) {
    return 'Last known status: $status';
  }

  @override
  String attendanceCardNotUpdated(String status) {
    return '$status · not updated';
  }

  @override
  String get studentAllLessons => 'All lessons';

  @override
  String get studentUiLessonTimeAndPlace => 'Time and place';

  @override
  String studentUpcomingDate(String day, String date) {
    return '$day, $date';
  }

  @override
  String studentUpcomingRoom(String number) {
    return 'Room $number';
  }

  @override
  String studentUpcomingBuilding(String number) {
    return 'Building $number';
  }

  @override
  String studentUpcomingLocation(String building, String room) {
    return '$building · $room';
  }

  @override
  String get maintenanceTitle => 'Maintenance in progress';

  @override
  String get maintenanceDefaultMessage =>
      'UTS Mobile is temporarily unavailable while we update the platform.';

  @override
  String maintenanceEstimatedEnd(String time) {
    return 'Estimated end: $time';
  }

  @override
  String get maintenanceContinues => 'Maintenance is still in progress.';

  @override
  String get maintenanceChecking => 'Checking availability…';

  @override
  String get maintenanceCheck => 'Check availability';

  @override
  String get maintenanceCheckFailed =>
      'Could not check availability. Please try again.';

  @override
  String get maintenanceAutoCheck =>
      'Availability is checked automatically while the app is open.';

  @override
  String get maintenanceSessionSaved => 'Your session is saved on this device.';

  @override
  String get maintenanceScheduled => 'Upcoming maintenance';

  @override
  String maintenanceStarts(String time) {
    return 'Starts: $time';
  }

  @override
  String get maintenanceDismiss => 'Dismiss maintenance notice';

  @override
  String attendanceOpensAt(String time) {
    return 'Opens: $time (campus time).';
  }

  @override
  String attendanceClosesAt(String time) {
    return 'Closes: $time (campus time).';
  }

  @override
  String get attendanceDeviceUnavailable =>
      'Device information unavailable. Check-in was not sent. Try again.';

  @override
  String get attendanceSharedPhone =>
      'Another student has already checked in for this lesson on this device.';

  @override
  String get attendanceStaleQr =>
      'This QR code has expired. Scan the current code.';

  @override
  String get attendanceNotFound => 'Lesson or QR code not found.';

  @override
  String get attendanceNotInList =>
      'You are not on this lesson’s student list.';

  @override
  String get attendanceNotStudent => 'Only students can check in.';

  @override
  String get attendancePinWrong => 'Incorrect attendance code.';

  @override
  String get attendancePinLocked =>
      'The server has locked attendance code entry after failed attempts.';

  @override
  String get attendancePinDigits => 'Enter the four-digit attendance code.';

  @override
  String get attendanceMaintenance =>
      'Service temporarily unavailable for maintenance.';

  @override
  String get attendanceNotForApp =>
      'This operation is unavailable in the mobile app.';

  @override
  String get attendanceGeneralError => 'Check-in failed. Please try again.';

  @override
  String attendanceAttemptsLeft(int count) {
    return 'Attempts remaining: $count.';
  }

  @override
  String attendanceWaitMinutes(int count) {
    return 'Wait $count min.';
  }

  @override
  String get attendanceLocationTitle => 'Location confirmation';

  @override
  String get attendanceLocationExplanation =>
      'Your attendance is already recorded. The university requested your location to verify this check-in. A single location is sent while the app is open; no movement history is stored. You may decline.';

  @override
  String get attendanceLocationAllow => 'Continue';

  @override
  String get attendanceLocationDecline => 'Do not share';

  @override
  String get attendanceLocationRequesting => 'Requesting location…';

  @override
  String get attendanceLocationSaved => 'Location submitted.';

  @override
  String get attendanceLocationNotSaved =>
      'Location was not saved. No new check-in is needed.';

  @override
  String get lockTitle => 'App protection';

  @override
  String get lockEnterPin => 'Enter PIN';

  @override
  String get lockCreatePin => 'Create a PIN';

  @override
  String get lockConfirmPin => 'Confirm PIN';

  @override
  String get lockCurrentPin => 'Enter current PIN';

  @override
  String get lockSetupDescription =>
      'Protect the app with a four-digit PIN. You can enable it later in security settings.';

  @override
  String get lockSkip => 'Skip';

  @override
  String get lockMismatch => 'PINs do not match. Create your PIN again.';

  @override
  String get lockWrongPin => 'Incorrect PIN';

  @override
  String get lockStorageError =>
      'Unable to read or save protection. Retry or sign out and sign in again.';

  @override
  String get lockBiometricTitle => 'Enable biometrics?';

  @override
  String get lockBiometricDescription =>
      'Unlock using system biometrics. Your app PIN remains available as a backup.';

  @override
  String get lockBiometricReason => 'Confirm access to UTS Mobile';

  @override
  String get lockBiometricEnable => 'Enable biometrics';

  @override
  String get lockBiometricUse => 'Use biometrics';

  @override
  String get lockBiometricCanceled => 'Biometrics canceled. Enter your PIN.';

  @override
  String get lockBiometricUnavailable =>
      'Biometrics unavailable or not enrolled. Use your PIN.';

  @override
  String get lockBiometricLocked => 'System biometrics locked. Use your PIN.';

  @override
  String get lockBiometricError =>
      'Biometric authentication failed. Use your PIN.';

  @override
  String get lockNotNow => 'Not now';

  @override
  String get lockForgotPin => 'Forgot PIN?';

  @override
  String get lockForgotDescription =>
      'Resetting your PIN signs you out and clears local protection. Sign in again with your username and password.';

  @override
  String get lockSignOut => 'Sign out and sign in again';

  @override
  String get lockPinEnabled => 'PIN enabled';

  @override
  String get lockPinDisabled => 'PIN disabled';

  @override
  String get lockEnablePin => 'Enable PIN';

  @override
  String get lockDisablePin => 'Disable PIN';

  @override
  String get lockChangePin => 'Change PIN';

  @override
  String get lockBiometrics => 'Biometrics';

  @override
  String get lockOn => 'Enabled';

  @override
  String get lockOff => 'Disabled';

  @override
  String get lockDeleteDigit => 'Delete last digit';

  @override
  String get lockRetry => 'Retry';

  @override
  String get lockCancel => 'Cancel';

  @override
  String lockWait(int seconds) {
    return 'Too many attempts. Wait $seconds s.';
  }

  @override
  String lockPinProgress(int count) {
    return 'Digits entered: $count of 4';
  }

  @override
  String authRetryAfter(int seconds) {
    return 'Try again in $seconds s.';
  }

  @override
  String get authSessionNotFound => 'The session has ended or was not found.';

  @override
  String get authSessionInvalid =>
      'Could not identify the session. Refresh the list.';

  @override
  String get authAccountUnavailable =>
      'The account is unavailable. Contact support.';

  @override
  String get authRecoveryRequired =>
      'The session cannot be recovered safely. Sign in again.';

  @override
  String get authSessionChecking => 'Checking your saved session';

  @override
  String get authSessionOffline => 'No internet connection';

  @override
  String get authSessionOfflineDescription =>
      'The app cannot check your saved session. Check your connection and try again.';

  @override
  String get authSessionCheckUnavailable =>
      'Could not check your saved session';

  @override
  String get authSessionStorageUnavailable =>
      'Session storage is unavailable. Try again.';

  @override
  String get authUnknownDevice => 'Unknown device';

  @override
  String get applicantApplicationsTab => 'Applications';

  @override
  String get applicantApplicationsDevelopment => 'In development';

  @override
  String get universityAbout => 'About the university';

  @override
  String get universityStudyTitle => 'Meet your future university';

  @override
  String get universityStudyBody =>
      'Your next chapter starts here: inspiring classes, first projects and people you’ll want to grow with. Come join us!';

  @override
  String get universityCampusTitle => 'Somewhere you’ll want to stay';

  @override
  String get universityCampusBody =>
      'Meet friends before class, share an idea between lectures and stay a little longer to work on your own project. That’s our kind of campus life.';

  @override
  String get universityLifeTitle => 'Your people. Your best moments.';

  @override
  String get universityLifeBody =>
      'Classes are just part of the story. New friendships, events, creativity and shared wins — you’ll have plenty to look back on!';

  @override
  String get catalogAllTests => 'All tests';

  @override
  String get catalogLevel => 'Education level';

  @override
  String get examEnt => 'Unified National Testing (UNT)';

  @override
  String get examComplex => 'Comprehensive testing';

  @override
  String get examCreative => 'Creative examination';

  @override
  String get examInterview => 'Interview';

  @override
  String get examInternal => 'Entrance exam';

  @override
  String get subjectMathematics => 'Mathematics';

  @override
  String get subjectInformatics => 'Informatics';

  @override
  String get subjectPhysics => 'Physics';

  @override
  String get subjectChemistry => 'Chemistry';

  @override
  String get subjectBiology => 'Biology';

  @override
  String get subjectGeography => 'Geography';

  @override
  String get subjectWorldHistory => 'World history';

  @override
  String get subjectKazakhstanHistory => 'History of Kazakhstan';

  @override
  String get subjectLaw => 'Fundamentals of law';

  @override
  String get subjectForeignLanguage => 'Foreign language';

  @override
  String get subjectEnglish => 'English';

  @override
  String get subjectKazakh => 'Kazakh language';

  @override
  String get subjectRussian => 'Russian language';

  @override
  String get subjectKazakhLiterature => 'Kazakh literature';

  @override
  String get subjectRussianLiterature => 'Russian literature';

  @override
  String get catalogSearch => 'Program name or code';

  @override
  String get catalogAll => 'All levels';

  @override
  String get catalogBachelor => 'Bachelor’s';

  @override
  String get catalogMaster => 'Master’s';

  @override
  String get catalogDoctorate => 'Doctoral';

  @override
  String get catalogEmpty => 'No programs found';

  @override
  String get catalogError => 'Could not load programs';

  @override
  String get carouselError => 'Could not load posts';

  @override
  String get applicantServerError => 'Server error';

  @override
  String get catalogPageHint => 'Search and filters apply to the current page.';

  @override
  String get catalogAbout => 'About the program';

  @override
  String get catalogDescription => 'Program description';

  @override
  String get catalogLanguage => 'Language of instruction';

  @override
  String get catalogSubjects => 'Profile subjects';

  @override
  String get catalogExam => 'Entrance exam';

  @override
  String get catalogPaid => 'Paid tuition';

  @override
  String get catalogGrant => 'Grant';

  @override
  String get catalogScore => 'Minimum score';

  @override
  String get catalogPrevious => 'Previous';

  @override
  String get catalogNext => 'Next';

  @override
  String get catalogRefresh => 'Refresh';

  @override
  String get catalogClear => 'Clear search';

  @override
  String catalogCount(Object count, Object total) {
    return 'Shown: $count · Total fields: $total';
  }

  @override
  String catalogPage(Object page) {
    return 'Page $page';
  }

  @override
  String get catalogConditions => 'Admission requirements';

  @override
  String get catalogNote =>
      'Confirm minimum scores and admission requirements with the admissions office.';

  @override
  String get catalogTuitionNote => 'Tuition for the selected program variant.';

  @override
  String get catalogReset => 'Reset filters';

  @override
  String get appTitle => 'KUAM University';

  @override
  String get applicant => 'Applicant';

  @override
  String get applicantEntry => 'I\'m an applicant';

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
  String get appStateLoading => 'Loading';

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
  String get authPasswordChangeRequired =>
      'To sign in to the app, first change your initial password on the UTS website.';

  @override
  String get authClientInvalid =>
      'Application configuration error. Please contact support.';

  @override
  String get authMobileSignInUnavailable =>
      'Mobile sign-in is temporarily unavailable. Please use the UTS website.';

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
  String get mobileSessionsTitle => 'Active sessions';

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
  String get mobileSessionsCurrentDevice => 'Current device';

  @override
  String get mobileSessionsOtherDevices => 'Other devices';

  @override
  String mobileSessionsLastActivity(String date) {
    return 'Last active: $date';
  }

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
  String get attendanceLessonStatus => 'Attendance status';

  @override
  String get attendanceEntryNotYet => 'Code and QR check-in is not open yet';

  @override
  String get attendanceEntryClosed =>
      'The code and QR check-in window has ended';

  @override
  String get attendanceEntryOff => 'Code and QR check-in is disabled';

  @override
  String get attendanceEntryUnavailable =>
      'Code and QR check-in is unavailable';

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
  String get studentServerSessionDescription => 'Manage connected devices';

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
  String get attendanceMarkedCount => 'Attendance records';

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
  String get studentUiRetry => 'Retry';

  @override
  String get studentUiCancel => 'Cancel';

  @override
  String get studentUiSave => 'Save';

  @override
  String get studentUiClose => 'Close';

  @override
  String get appExitTitle => 'Close the app?';

  @override
  String get appExitDescription => 'Are you sure you want to close the app?';

  @override
  String get studentUiEdit => 'Edit';

  @override
  String get studentUiShow => 'Show';

  @override
  String get studentUiHide => 'Hide';

  @override
  String get studentUiDelete => 'Delete';

  @override
  String get studentUiSend => 'Send';

  @override
  String get studentUiUnspecified => 'Not specified';

  @override
  String get studentUiNotSpecified => 'not specified';

  @override
  String get studentUiNotSpecifiedMasculine => 'not specified';

  @override
  String get studentUiNotFilled => 'not completed';

  @override
  String get studentUiNotAssigned => 'not assigned';

  @override
  String get studentUiPersonalData => 'Personal details';

  @override
  String get studentUiPersonalSummary =>
      'IIN, date of birth, citizenship and more';

  @override
  String get studentUiContacts => 'Contact details';

  @override
  String get studentUiContactsSummary => 'Phone, email and additional contacts';

  @override
  String get studentUiIdentityDocument => 'Identity document';

  @override
  String get studentUiIdentitySummary =>
      'Number, series, issuer and issue date';

  @override
  String get studentUiStudy => 'Study information';

  @override
  String get studentUiStudySummary => 'Program, mode of study and entry year';

  @override
  String get studentUiEditUsername => 'Change username';

  @override
  String get studentUiUsername => 'Username';

  @override
  String get studentUiPhone => 'Phone';

  @override
  String get studentUiFullName => 'Full name';

  @override
  String get studentUiIin => 'IIN';

  @override
  String get studentUiNumber => 'number';

  @override
  String get studentUiReportError => 'Report an error';

  @override
  String get studentUiLatinNames =>
      'Name in Latin letters, as in your document';

  @override
  String get studentUiLastName => 'Last name';

  @override
  String get studentUiFirstName => 'First name';

  @override
  String get studentUiMiddleName => 'Patronymic';

  @override
  String get studentUiLatinNameHint =>
      'Use Latin letters as in your document. Leave blank to remove the value.';

  @override
  String get studentUiLatinHint =>
      'Use Latin letters. Leave blank to remove the value.';

  @override
  String get studentUiPreviousNames => 'Previous names';

  @override
  String get studentUiPreviousLastName => 'Previous last name';

  @override
  String get studentUiPreviousFirstName => 'Previous first name';

  @override
  String get studentUiPreviousMiddleName => 'Previous patronymic';

  @override
  String get studentUiBasic => 'Basic information';

  @override
  String get studentUiBirthDate => 'Date of birth';

  @override
  String get studentUiSex => 'Sex';

  @override
  String get studentUiNationality => 'Ethnicity';

  @override
  String get studentUiCitizenship => 'Citizenship';

  @override
  String get studentUiMaritalStatus => 'Marital status';

  @override
  String get studentUiArrivalBirthplace => 'Arrival and place of birth';

  @override
  String get studentUiArrivalFrom => 'Place of origin';

  @override
  String get studentUiArrivalCountry => 'Country of origin';

  @override
  String get studentUiArrivalRegion => 'Region of origin';

  @override
  String get studentUiBirthplace => 'Place of birth';

  @override
  String get studentUiBornAbroad => 'Born abroad';

  @override
  String get studentUiRegistration => 'Registered address';

  @override
  String get studentUiLocality => 'Locality';

  @override
  String get studentUiAddress => 'Address';

  @override
  String get studentUiLatinOnly => 'Use Latin letters only';

  @override
  String get studentUiClearValueHint => 'Leave blank to remove the value.';

  @override
  String get studentUiNoReferenceValues => 'No reference values are available.';

  @override
  String get studentUiReferenceLoadFailed => 'Could not load reference data.';

  @override
  String get studentUiDocumentNumber => 'Document number';

  @override
  String get studentUiNumberEmptyHint =>
      'Leave blank to keep the number unspecified.';

  @override
  String get studentUiDeleteNumber => 'Remove number';

  @override
  String get studentUiCardNotLoaded => 'Personal record has not loaded yet.';

  @override
  String get studentUiDocument => 'Document';

  @override
  String get studentUiDocumentUnavailable =>
      'The document is unavailable because the server data key is not configured.';

  @override
  String get studentUiDocumentKind => 'Document type';

  @override
  String get studentUiSeries => 'Series';

  @override
  String get studentUiIssueDate => 'Date of issue';

  @override
  String get studentUiValidUntil => 'Valid until';

  @override
  String get studentUiIssuer => 'Issuing authority';

  @override
  String get studentUiOtherIssuer => 'Issuing authority, if not listed';

  @override
  String get studentUiPrimaryContacts => 'Primary contacts';

  @override
  String get studentUiEmail => 'Email';

  @override
  String get studentUiAdditionalEmail => 'Additional email';

  @override
  String get studentUiAdditionalPhone => 'Additional phone';

  @override
  String get studentUiAdditionalPhoneHint =>
      'For example, +7XXXXXXXXXX. Leave blank to remove the number.';

  @override
  String get studentUiHomePhone => 'Home phone';

  @override
  String get studentUiResidence => 'Place of residence';

  @override
  String get studentUiSocialNetworks => 'Social media';

  @override
  String get studentUiSocialHint =>
      'Username or link. Leave blank to remove the value.';

  @override
  String get studentUiContactPersons => 'Additional contact persons';

  @override
  String get studentUiNoContactPersons => 'No contact persons added yet';

  @override
  String get studentUiContactLimit =>
      'Eight contact persons have already been added.';

  @override
  String get studentUiAddContactPerson => 'Add contact person';

  @override
  String get studentUiGrant => 'Educational grant';

  @override
  String get studentUiPaid => 'Fee-paying';

  @override
  String get studentUiProgram => 'Degree program';

  @override
  String get studentUiProgramCode => 'Program code';

  @override
  String get studentUiProgramGroup => 'Group of degree programs';

  @override
  String get studentUiDegree => 'Academic degree';

  @override
  String get studentUiGroup => 'Group';

  @override
  String get studentUiCourseYear => 'Year of study';

  @override
  String get studentUiLanguageOfInstruction => 'Language of instruction';

  @override
  String get studentUiStudyMode => 'Mode of study';

  @override
  String get studentUiFunding => 'Funding type';

  @override
  String get studentUiAdmissionDate => 'Admission date';

  @override
  String get studentUiAdmissionYear => 'Academic year of admission';

  @override
  String get studentUiDormitory => 'Dormitory';

  @override
  String get studentUiEditDormitory => 'Update dormitory requirement';

  @override
  String get studentUiCardLoadFailed => 'Could not load your personal record.';

  @override
  String get studentUiYourNotes => 'Your requests';

  @override
  String get studentUiWaitingReply =>
      'Awaiting a response from the academic office';

  @override
  String get studentUiClosedNoReply => 'Closed without a response';

  @override
  String get studentUiRevealFailed => 'Could not display the value.';

  @override
  String get studentUiDescribeError =>
      'Describe the error using at least 5 characters.';

  @override
  String get studentUiMaxNoteLength => 'Use no more than 1000 characters.';

  @override
  String get studentUiNoteSent =>
      'Your request was sent to the academic office.';

  @override
  String get studentUiNoteHint =>
      'Describe which field is incorrect. Your request will be sent to the academic office.';

  @override
  String get studentUiNoteExample =>
      'For example: incorrect date of birth or last name';

  @override
  String get studentUiDormitoryQuestion =>
      'Do you need a place in a dormitory?';

  @override
  String get studentUiNeeded => 'Required';

  @override
  String get studentUiNotNeeded => 'Not required';

  @override
  String get studentUiUsernameHint =>
      'At least 4 characters: Latin letters, digits, a dot, _ or -';

  @override
  String get studentUiUsernameShort => 'Enter at least 4 characters';

  @override
  String get studentUiUsernameInvalid =>
      'Use only Latin letters, digits and . _ -';

  @override
  String get studentUiUsernameTaken => 'This username is already taken';

  @override
  String get studentUiTimeout => 'The server did not respond in time';

  @override
  String get studentUiConnection => 'Could not connect to the server';

  @override
  String get studentUiSaveUsernameFailed => 'Could not save the username';

  @override
  String get studentUiInvalidEmail => 'Invalid email address';

  @override
  String get studentUiContactChanged =>
      'This contact person has changed. Open the list again.';

  @override
  String get studentUiEditPhone => 'Change phone number';

  @override
  String get studentUiPhoneFormat => 'Format: +7XXXXXXXXXX';

  @override
  String get studentUiPhoneNumber => 'Phone number';

  @override
  String get studentUiEnterPhone => 'Enter the number as +7XXXXXXXXXX';

  @override
  String get studentUiInvalidPhone => 'Invalid phone number';

  @override
  String get studentUiSavePhoneFailed => 'Could not save the phone number';

  @override
  String get studentUiEnterFullName => 'Enter a full name';

  @override
  String get studentUiContactPerson => 'Contact person';

  @override
  String get studentUiNewContactPerson => 'New contact person';

  @override
  String get studentUiContactPersonHint =>
      'Specify the relationship, full name and contact details. Other contacts will not change.';

  @override
  String get studentUiRelationship => 'Relationship';

  @override
  String get studentUiContactMethod => 'Phone or another way to contact';

  @override
  String get studentUiOptionalChoiceHint =>
      'Choose “Not specified” to remove the value.';

  @override
  String get studentUiDateClearHint =>
      'You can remove the date to leave the field empty.';

  @override
  String get studentUiChooseDate => 'Choose a date';

  @override
  String get studentUiRemoveDate => 'Remove date';

  @override
  String get studentUiIinLength => 'IIN must contain 12 digits';

  @override
  String get studentUiIinEmptyHint =>
      '12 digits. Leave blank to keep the IIN unspecified.';

  @override
  String get studentUiDeleteIin => 'Remove IIN';

  @override
  String get studentUiLocal => 'Local (from this city)';

  @override
  String get studentUiCame => 'From another city';

  @override
  String get studentUiYesAbroad => 'Yes, abroad';

  @override
  String get studentUiNo => 'No';

  @override
  String get studentUiPersonalUnavailable =>
      'Personal data is unavailable because the server data key is not configured. Values are hidden.';

  @override
  String get studentUiPersonalVerified =>
      'The academic office has approved these details. You can no longer edit them yourself. Use the button below to report an error.';

  @override
  String get studentUiPersonalLocked =>
      'Personal details cannot be edited at the moment.';

  @override
  String get studentUiPersonalWaiting =>
      'Required fields are complete. Your record is awaiting approval by the academic office. You can still edit each field until it is reviewed.';

  @override
  String get studentUiPersonalIntro =>
      'Complete each field in its own dialog. Once your Latin name, IIN, date of birth, sex, ethnicity and citizenship are entered, your record will be sent to the academic office for approval.';

  @override
  String get studentUiMale => 'Male';

  @override
  String get studentUiFemale => 'Female';

  @override
  String get studentUiSingle => 'Single';

  @override
  String get studentUiMarried => 'Married';

  @override
  String get studentUiDivorced => 'Divorced';

  @override
  String get studentUiWidowed => 'Widowed';

  @override
  String get studentUiIdentityCard => 'Identity card';

  @override
  String get studentUiPassport => 'Passport';

  @override
  String get studentUiResidencePermit => 'Residence permit';

  @override
  String get studentUiBirthCertificate => 'Birth certificate';

  @override
  String get studentUiOtherDocument => 'Other document';

  @override
  String get studentUiMother => 'Mother';

  @override
  String get studentUiFather => 'Father';

  @override
  String get studentUiGuardian => 'Guardian';

  @override
  String get studentUiSpouse => 'Spouse';

  @override
  String get studentUiRelative => 'Relative';

  @override
  String get studentUiOther => 'Other';

  @override
  String get studentUiPlaceProvided => 'Place provided';

  @override
  String get studentUiKazakh => 'Kazakh';

  @override
  String get studentUiRussian => 'Russian';

  @override
  String get studentUiEnglish => 'English';

  @override
  String get studentUiEmptyRecord => 'Not completed';

  @override
  String get studentUiIncompleteRecord => 'Partially completed';

  @override
  String get studentUiWaitingRecord =>
      'Awaiting approval by the academic office';

  @override
  String get studentUiVerifiedRecord => 'Verified by the academic office';

  @override
  String get studentUiSyllabusModule => 'Course materials';

  @override
  String get studentUiSyllabiSubtitle => 'Course syllabi';

  @override
  String get studentUiSyllabiLoadFailed => 'Could not load syllabi';

  @override
  String get studentUiNoSyllabi => 'No syllabi found';

  @override
  String get studentUiSubject => 'Subject';

  @override
  String get studentUiSyllabusNotCreated =>
      'A syllabus has not been created for this subject yet';

  @override
  String get studentUiChooseEnrollment => 'Select enrollment type';

  @override
  String get studentUiGeneralInfo => 'General information';

  @override
  String get studentUiCurriculumExtract => 'Curriculum extract';

  @override
  String get studentUiTeachers => 'Instructors';

  @override
  String get studentUiTeacher => 'Instructor';

  @override
  String get studentUiSyllabusAuthor => 'Syllabus author';

  @override
  String get studentUiLearningOutcomes => 'Learning outcomes';

  @override
  String get studentUiLearningOutcome => 'Learning outcome';

  @override
  String get studentUiAssessment => 'Assessment';

  @override
  String get studentUiLiterature => 'Reading list';

  @override
  String get studentUiExtraInfo => 'Additional information';

  @override
  String get studentUiTopicPlan => 'Topic outline';

  @override
  String get studentUiSyllabusHeading => 'SYLLABUS';

  @override
  String get studentUiCredits => 'Credits';

  @override
  String get studentUiDeliveryFormat => 'Delivery format';

  @override
  String get studentUiStatus => 'Status';

  @override
  String get studentUiVersion => 'Version';

  @override
  String get studentUiPrerequisites => 'Prerequisites';

  @override
  String get studentUiPostrequisites => 'Postrequisites';

  @override
  String get studentUiCourseAim => 'Course aims and objectives';

  @override
  String get studentUiCourseDescription => 'Course description';

  @override
  String get studentUiCompetencies => 'Competencies';

  @override
  String get studentUiAssessmentMethods => 'Assessment methods';

  @override
  String get studentUiResearchTasks => 'Research skills assignments';

  @override
  String get studentUiTeachingApproaches => 'Teaching methods and approaches';

  @override
  String get studentUiSpecialNeeds =>
      'Support for students with additional needs';

  @override
  String get studentUiCoursePolicy => 'Course policy';

  @override
  String get studentUiExtract => 'Extract';

  @override
  String get studentUiLectures => 'Lectures';

  @override
  String get studentUiPractice => 'Practical classes';

  @override
  String get studentUiLabs => 'Laboratory classes';

  @override
  String get studentUiLabAbbreviation => 'Lab';

  @override
  String get studentUiIndependentWithTeacher =>
      'Instructor-guided independent study';

  @override
  String get studentUiIndependentStudy => 'Independent study';

  @override
  String get studentUiHourLectures => 'Lectures';

  @override
  String get studentUiHourPractice => 'Practice';

  @override
  String get studentUiHourLabs => 'Lab';

  @override
  String get studentUiHourSrop => 'SROP';

  @override
  String get studentUiHourSro => 'SRO';

  @override
  String get studentUiTotalHours => 'Total hours';

  @override
  String get studentUiMaxPoints => 'Maximum points';

  @override
  String get studentUiPracticalClasses => 'Practical classes';

  @override
  String get studentUiLaboratoryClasses => 'Laboratory classes';

  @override
  String get studentUiIndependentWork => 'Independent study';

  @override
  String get studentUiTeacherGuidedWork =>
      'Instructor-guided independent study';

  @override
  String get studentUiOtherClasses => 'Other classes';

  @override
  String get studentUiTeachingMethod => 'Teaching method';

  @override
  String get studentUiDeadline => 'Deadline';

  @override
  String get studentUiSubmissionFormat => 'Submission format';

  @override
  String get studentUiHours => 'Hours';

  @override
  String get studentUiUntitledTopic => 'Untitled topic';

  @override
  String get studentUiResource => 'Resource';

  @override
  String get studentUiTopicMaterial => 'Topic material';

  @override
  String get studentUiOpenMaterial => 'Open material';

  @override
  String get studentUiLinkFailed => 'Could not open the link';

  @override
  String get studentUiSyllabusExpired => 'Your session expired. Sign in again.';

  @override
  String get studentUiSyllabusForbidden =>
      'You do not have access to this syllabus.';

  @override
  String get studentUiSyllabusNotFound =>
      'Syllabus not found. It may have been removed or moved.';

  @override
  String get studentUiServerUnavailable =>
      'The server is temporarily unavailable. Try again later.';

  @override
  String get studentUiRequestRejected =>
      'The server could not complete the request.';

  @override
  String get studentUiNoInternet =>
      'Could not connect to the server. Check your internet connection.';

  @override
  String get studentUiRequestTimeout =>
      'The server did not respond in time. Try again.';

  @override
  String get studentUiRequestCancelled =>
      'The request was cancelled. Try again.';

  @override
  String get studentUiInvalidResponse => 'The server returned invalid data.';

  @override
  String get studentUiSyllabusLoadFailed => 'Could not load the syllabus.';

  @override
  String get studentUiSectionEmpty => 'No data in this section yet';

  @override
  String get studentUiInPerson => 'In person';

  @override
  String get studentUiRemote => 'Online';

  @override
  String get studentUiBlended => 'Blended';

  @override
  String get studentUiDraft => 'Draft';

  @override
  String get studentUiUnderReview => 'Under review';

  @override
  String get studentUiApproved => 'Approved';

  @override
  String get studentUiReturned => 'Returned';

  @override
  String get studentUiArchived => 'Archived';

  @override
  String get studentUiRequiredReading => 'Required reading';

  @override
  String get studentUiFurtherReading => 'Further reading';

  @override
  String get studentUiElectronicResource => 'Electronic resource';

  @override
  String get studentUiStudyMaterial => 'Learning material';

  @override
  String get studentUiLessonMaterial => 'Class material';

  @override
  String get studentUiDemoMaterial => 'DEMO MATERIAL';

  @override
  String get studentUiAboutMaterial => 'About this material';

  @override
  String get studentUiDemoMaterialDescription =>
      'This is a sample learning material layout. Notes, instructor materials and syllabus links will appear here. The current content is for demonstration.';

  @override
  String get studentUiLessonGoals => 'Class objectives';

  @override
  String get studentUiGoalConcepts =>
      'Understand the main concepts and terms of the topic.';

  @override
  String get studentUiGoalPractice =>
      'Explore how theory applies to learning and practical work.';

  @override
  String get studentUiGoalDiscussion =>
      'Prepare for discussion and review questions.';

  @override
  String get studentUiNotes => 'Notes';

  @override
  String get studentUiKeyIdea => 'Key idea';

  @override
  String get studentUiMaterialGuideTitle => 'How to use this material';

  @override
  String get studentUiMaterialGuide =>
      'Read the brief notes, write down unfamiliar terms and answer the questions below. Discuss examples with your instructor and clarify any uncertainties in class.';

  @override
  String get studentUiFromSyllabus => 'From the syllabus';

  @override
  String get studentUiCheckYourself => 'Check your understanding';

  @override
  String get studentUiQuestionConcepts =>
      'What are the main concepts in this topic?';

  @override
  String get studentUiQuestionExample =>
      'How would you explain the topic using your own example?';

  @override
  String get studentUiQuestionFurther => 'Which questions need further study?';

  @override
  String get studentUiAssignment => 'Assignment';

  @override
  String get studentUiDemoAssignment =>
      'Outline the topic and write down three main conclusions. Prepare one example for discussion in class.';

  @override
  String get studentUiCurriculum => 'Individual Study Plan';

  @override
  String get studentUiCurriculumShort => 'ISP';

  @override
  String get studentUiCurriculumLoadFailed =>
      'Could not load the individual study plan';

  @override
  String get studentUiCurriculumEmpty =>
      'No subjects in the individual study plan';

  @override
  String get studentUiSemesterEmpty => 'No subjects in this semester';

  @override
  String get studentUiSemesterUnspecified => 'Semester not specified';

  @override
  String get studentUiCurrentSemester => 'Current semester';

  @override
  String get studentUiSyllabusNotApproved =>
      'The syllabus for this subject has not been approved yet';

  @override
  String get studentUiChooseSyllabus => 'Select a syllabus';

  @override
  String get studentUiOpenCurriculumSyllabus => 'Open syllabus';

  @override
  String get studentUiNavigation => 'Main navigation';

  @override
  String get studentUiStudentEntry => 'Sign in to your account';

  @override
  String get studentUiLessonTypeUnknown => 'Class type not specified';

  @override
  String get studentUiLecture => 'Lecture';

  @override
  String get studentUiLaboratory => 'Laboratory class';

  @override
  String get studentUiSeminar => 'Seminar';

  @override
  String get studentUiTorchOff => 'Turn flashlight off';

  @override
  String get studentUiTorchOn => 'Turn flashlight on';

  @override
  String get studentUiPointCamera =>
      'Point the camera at the QR code inside the frame';

  @override
  String get studentUiReferencesPartial =>
      'Some names are temporarily unavailable';

  @override
  String get studentUiWeekDatesMissing => 'Week dates unavailable';

  @override
  String get studentUiIncompleteGrid =>
      'The server returned an incomplete calendar grid.';

  @override
  String get studentUiEmptyDayUnconfirmed =>
      'Could not confirm that the day is free';

  @override
  String get studentUiInvalidScheduleData =>
      'Some schedule entries contain invalid dates or groups.';

  @override
  String get studentUiDayFree => 'There are no classes on the selected day.';

  @override
  String get studentUiScheduleForbidden =>
      'You do not have access to the schedule';

  @override
  String get studentUiWeekUnavailable => 'Academic week unavailable';

  @override
  String get studentUiScheduleLoadFailed => 'Could not load the schedule';

  @override
  String get studentUiScheduleHttpForbidden =>
      'The server denied access (403).';

  @override
  String get studentUiScheduleHttpInvalid =>
      'The server rejected the request parameters (400).';

  @override
  String get studentUiCheckConnectionRetry =>
      'Check your connection and try again.';

  @override
  String get studentUiLessonCancelled => 'Cancelled';

  @override
  String get studentUiLessonMoved => 'Rescheduled';

  @override
  String get studentUiSubjectLoading => 'Loading subject name…';

  @override
  String get studentUiSubjectReferencesUnavailable =>
      'Subject reference data unavailable';

  @override
  String get studentUiSubjectNameMissing => 'Subject name not found';

  @override
  String get studentUiRoomUnassigned => 'Room not assigned';

  @override
  String get studentUiRoomLoading => 'Loading room…';

  @override
  String get studentUiRoomReferencesUnavailable =>
      'Room reference data unavailable';

  @override
  String get studentUiRoomMissing => 'Room number not found';

  @override
  String get studentUiTeacherUnassigned => 'Instructor not assigned';

  @override
  String get studentUiTeacherLoading => 'Loading instructor…';

  @override
  String get studentUiTeacherReferencesUnavailable =>
      'Instructor reference data unavailable';

  @override
  String get studentUiTeacherMissing => 'Instructor name not found';

  @override
  String get studentUiGroupLoading => 'Loading group name…';

  @override
  String get studentUiGroupReferencesUnavailable =>
      'Group reference data unavailable';

  @override
  String get studentUiGroupMissing => 'Group name not found';

  @override
  String get studentUiStudyGroup => 'Study group';

  @override
  String get studentUiAllSubgroups => ' · All active subgroups';

  @override
  String get studentUiSubgroup => ' · Subgroup';

  @override
  String get studentUiDateTime => 'Date and time';

  @override
  String get studentUiRoom => 'Room';

  @override
  String get studentUiStudyGroups => 'Study groups';

  @override
  String get studentUiGroupsUnspecified => 'Groups not specified';

  @override
  String get studentUiSyllabusSearching => 'Looking for the subject syllabus…';

  @override
  String get studentUiMaterialsLoadFailed => 'Could not load course materials';

  @override
  String get studentUiSubjectSyllabusMissing =>
      'No syllabus found for this subject';

  @override
  String get studentUiMultipleSyllabi =>
      'Multiple versions. Select an enrollment type';

  @override
  String get studentUiOpenSubjectSyllabus => 'Open the subject syllabus';

  @override
  String get studentUiLoginInvalidRequest => 'Check the details you entered.';

  @override
  String get studentUiLoginInvalidCredentials =>
      'Incorrect username or password.';

  @override
  String get studentUiLoginForbidden =>
      'You do not have permission to sign in.';

  @override
  String get studentUiLoginUnavailable => 'The sign-in service is unavailable.';

  @override
  String get studentUiLoginRateLimited =>
      'Too many attempts. Try signing in again later.';

  @override
  String get studentUiLoginServer =>
      'The server is temporarily unavailable. Try again later.';

  @override
  String get studentUiLoginTimeout =>
      'The server did not respond in time. Check your connection.';

  @override
  String get studentUiLoginConnection => 'Could not connect to the UTS server.';

  @override
  String get studentUiLoginTls => 'Could not establish a secure connection.';

  @override
  String get studentUiLoginInvalidResponse =>
      'The server returned an unsupported response.';

  @override
  String get studentUiLoginStudentOnly =>
      'This section is available to student accounts only.';

  @override
  String get studentUiLoginFailed => 'Could not sign in. Try again.';

  @override
  String get studentUiLoginTitle => 'Sign in to UTS';

  @override
  String get studentUiStudentAccount => 'Student account';

  @override
  String get studentUiLoginDescription => 'Use your existing UTS account.';

  @override
  String get studentUiEnterUsername => 'Enter your username';

  @override
  String get studentUiPassword => 'Password';

  @override
  String get studentUiShowPassword => 'Show password';

  @override
  String get studentUiHidePassword => 'Hide password';

  @override
  String get studentUiEnterPassword => 'Enter your password';

  @override
  String get studentUiSignIn => 'Sign in';

  @override
  String get studentUiRetrySessionCheck => 'Check session again';

  @override
  String get studentUiLatinLastName => 'last name in Latin letters';

  @override
  String get studentUiLatinFirstName => 'first name in Latin letters';

  @override
  String get studentUiLatinMiddleName => 'patronymic in Latin letters';

  @override
  String get studentUiPreviousLastNameField => 'previous last name';

  @override
  String get studentUiPreviousFirstNameField => 'previous first name';

  @override
  String get studentUiPreviousMiddleNameField => 'previous patronymic';

  @override
  String get studentUiBirthDateField => 'date of birth';

  @override
  String get studentUiSexField => 'sex';

  @override
  String get studentUiNationalityField => 'ethnicity';

  @override
  String get studentUiCitizenshipField => 'citizenship';

  @override
  String get studentUiMaritalStatusField => 'marital status';

  @override
  String get studentUiArrivalCountryField => 'country of origin';

  @override
  String get studentUiArrivalRegionField => 'region of origin';

  @override
  String get studentUiBirthplaceField => 'place of birth';

  @override
  String get studentUiRegisteredLocality => 'registered locality';

  @override
  String get studentUiRegisteredAddress => 'registered address';

  @override
  String get studentUiDocumentKindField => 'document type';

  @override
  String get studentUiDocumentNumberField => 'document number';

  @override
  String get studentUiSeriesField => 'series';

  @override
  String get studentUiIssueDateField => 'date of issue';

  @override
  String get studentUiValidityField => 'validity period';

  @override
  String get studentUiIssuerField => 'issuing authority';

  @override
  String get studentUiEmailField => 'email';

  @override
  String get studentUiOtherEmailField => 'additional email';

  @override
  String get studentUiOtherPhoneField => 'additional phone';

  @override
  String get studentUiHomePhoneField => 'home phone';

  @override
  String get studentUiResidentialLocality => 'residential locality';

  @override
  String get studentUiResidentialAddress => 'residential address';

  @override
  String get studentUiContactPersonsField => 'contact persons';

  @override
  String get studentUiDormitoryField => 'dormitory';

  @override
  String studentUiApprovalMissing(String intro, String fields) {
    return '$intro Still required: $fields.';
  }

  @override
  String studentUiExistingNumber(String value) {
    return 'Current value: $value. Leaving the field blank keeps it.';
  }

  @override
  String studentUiGrantType(String value) {
    return 'Grant: $value';
  }

  @override
  String studentUiVerifiedOn(String date) {
    return 'Approved on $date';
  }

  @override
  String studentUiReply(String text) {
    return 'Response: $text';
  }

  @override
  String studentUiMaxContacts(int count) {
    return 'No more than $count contact persons.';
  }

  @override
  String get studentUiInvalidIin =>
      'Invalid IIN. Check the digits you entered.';

  @override
  String get studentUiIinMismatch =>
      'The IIN does not match the date of birth or sex. Check these details.';

  @override
  String get studentUiIinTaken =>
      'This IIN is already used in another verified record.';

  @override
  String get studentUiCheckFields => 'Check the information in the fields.';

  @override
  String get studentUiTooManyNotes =>
      'Three requests have already been sent. Wait for the academic office to respond.';

  @override
  String get studentUiActionForbidden =>
      'You do not have permission to perform this action.';

  @override
  String get studentUiSaveFailed => 'Could not save. Try again.';

  @override
  String studentUiInvalidFields(String fields) {
    return 'Check these fields: $fields.';
  }

  @override
  String studentUiCreditCount(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString credits',
      one: '$countString credit',
    );
    return '$_temp0';
  }

  @override
  String studentUiSectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections',
      one: '$count section',
    );
    return '$_temp0';
  }

  @override
  String studentUiDisciplineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subjects',
      one: '$count subject',
    );
    return '$_temp0';
  }

  @override
  String studentUiSemesterNumber(String number) {
    return 'Semester $number';
  }

  @override
  String studentUiCreditValue(String value) {
    return 'Credits: $value';
  }

  @override
  String get studentUiWeekLoadFailed =>
      'Could not load the week. Check your connection.';

  @override
  String studentUiWeekHttpFailed(int status) {
    return 'Could not load the week (HTTP $status)';
  }

  @override
  String studentUiSemesterHeader(String value) {
    return 'Semesters: $value';
  }

  @override
  String studentUiVersionValue(String value) {
    return 'Version $value';
  }

  @override
  String studentUiYearNumber(String value) {
    return 'Year $value';
  }

  @override
  String studentUiAssessmentForm(String value) {
    return 'Assessment type: $value';
  }

  @override
  String studentUiWeekRange(String from, String to) {
    return 'Weeks $from–$to';
  }

  @override
  String studentUiWeekNumber(String value) {
    return 'Week $value';
  }

  @override
  String studentUiHourValue(String value) {
    return '$value h';
  }

  @override
  String studentUiSemesterCredits(String semester, String credits) {
    return '$semester · $credits';
  }

  @override
  String studentUiVariant(String number) {
    return 'Version $number';
  }

  @override
  String studentUiTopicOverview(String title) {
    return 'The topic “$title” is explored through key definitions, examples and a sequence of activities. Study the concepts, compare approaches and draw your own conclusion.';
  }

  @override
  String studentUiDeadlineValue(String value) {
    return 'Deadline: $value';
  }

  @override
  String studentUiSyllabusNumber(String number) {
    return 'Syllabus $number';
  }

  @override
  String get studentUiToday => 'Today';

  @override
  String get studentUiTomorrow => 'Tomorrow';

  @override
  String studentUiLessonSlot(String number) {
    return 'Class period $number';
  }

  @override
  String get studentUiCurriculumSubtitle => 'Subjects and hours';

  @override
  String get acTitle => 'Academic calendar';

  @override
  String get acSubtitle => 'Periods and important dates';

  @override
  String get acToday => 'Today';

  @override
  String acStartsIn(String days) {
    return 'Starts in $days';
  }

  @override
  String get acMonth => 'Month';

  @override
  String get acYear => 'Year';

  @override
  String get acList => 'List';

  @override
  String get acCalendar => 'Calendar';

  @override
  String get acNoYears => 'No academic years available';

  @override
  String acUnnamedYear(String number) {
    return 'Year name unavailable ($number)';
  }

  @override
  String get acEmpty => 'The published calendar has no periods yet';

  @override
  String get acNoEvents => 'No periods or exceptions on this date';

  @override
  String get acNoCurrent => 'No current or upcoming periods';

  @override
  String get acCurrent => 'Current';

  @override
  String get acUpcoming => 'Upcoming';

  @override
  String get acPast => 'Completed';

  @override
  String acDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String acRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days remaining',
      one: '$count day remaining',
    );
    return '$_temp0';
  }

  @override
  String acWeek(String number) {
    return 'Academic week: $number';
  }

  @override
  String acSemester(String number) {
    return 'Semester $number';
  }

  @override
  String get acNoTerm => 'No semester';

  @override
  String get acAllTypes => 'All types';

  @override
  String get acAllTerms => 'All semesters';

  @override
  String acUnknownType(String id) {
    return 'Unknown type ($id)';
  }

  @override
  String get acInactive => 'Inactive';

  @override
  String get acExceptions => 'Exceptions';

  @override
  String get acException => 'Academic calendar exception';

  @override
  String acVersion(String number) {
    return 'Version $number';
  }

  @override
  String get acTypesError => 'Could not load period types';

  @override
  String get acInvalidRequest => 'Could not request the selected academic year';

  @override
  String get acUnauthorized => 'Your session has ended. Sign in again';

  @override
  String get acUnavailable => 'The calendar is unavailable in the mobile app';

  @override
  String get acUnassigned =>
      'No published calendar is assigned for this academic year';

  @override
  String get acGroup =>
      'Could not identify your study group. Contact the university';

  @override
  String get acRateLimit => 'Too many requests. Try again later';

  @override
  String get acServer => 'Temporary server error. Try again later';

  @override
  String get acOffline => 'No internet connection';

  @override
  String get acTimeout => 'The server timed out';

  @override
  String get acMalformed => 'The server returned invalid calendar data';

  @override
  String get acError => 'Could not load the calendar';

  @override
  String get acWarningMismatch => 'Period and semester dates differ';

  @override
  String get acWarningInvalid =>
      'Academic weeks are unavailable for one semester';

  @override
  String get acWarningCoverage =>
      'Academic weeks do not cover the entire semester';

  @override
  String get acPreviousMonth => 'Previous month';

  @override
  String get acNextMonth => 'Next month';

  @override
  String get acNoMatches => 'No periods match the selected filters';

  @override
  String get acLoading => 'Loading calendar';

  @override
  String get acLegend => 'Period types';

  @override
  String get acTypeFilter => 'Period type';

  @override
  String get acTermFilter => 'Semester';

  @override
  String get contactsPlacesTitle => 'Our campuses';

  @override
  String get contactsPhonesTitle => 'University phone numbers';

  @override
  String get contactsCall => 'Call';

  @override
  String get contactsOpenMap => 'Open map';

  @override
  String get contactsOpenFailed => 'Could not open the application';

  @override
  String get catalogShowFilters => 'Show filters';

  @override
  String get catalogHideFilters => 'Hide filters';

  @override
  String get scheduleSettingsTitle => 'Schedule settings';

  @override
  String get schedulePreviousWeek => 'Previous week';

  @override
  String get scheduleNextWeek => 'Next week';

  @override
  String get admissionDraftHeading => 'Online application';

  @override
  String get admissionDraftSessionNotice =>
      'Your unfinished form is kept only while the app is open. If you close the app completely before sending it, you’ll need to fill it out again.';

  @override
  String get admissionShowLogin => 'Show login';

  @override
  String get admissionCopyLogin => 'Copy login';

  @override
  String get admissionLocalStatus => 'Application status';

  @override
  String get admissionAccepted => 'Accepted';

  @override
  String get admissionAwaitFeedback =>
      'Your application was accepted. Please wait for the call centre to contact you.';

  @override
  String get admissionDraftIntro =>
      'Choose an educational program and complete your personal card.';

  @override
  String get admissionPersonalCard => 'Personal card';

  @override
  String get admissionPaidContract => 'Paid services contract';

  @override
  String get admissionContractUnavailable =>
      'The contract is currently unavailable';

  @override
  String get contractUnpublished =>
      'The admissions office has not published the contract yet';

  @override
  String get contractInvalidPdf =>
      'Could not read the PDF. Download the contract again.';

  @override
  String contractBytes(String size) {
    return '$size bytes';
  }

  @override
  String get admissionDocumentDownloadError => 'Could not download the file';

  @override
  String get admissionTemplateMissing => 'File missing on the server';

  @override
  String get admissionSendApplication => 'Send application';

  @override
  String get admissionDraftLocalNotice =>
      'The draft is stored only on this device. Your information has not been sent to the university.';

  @override
  String admissionDraftProgress(int completed) {
    return 'Completed: $completed of 16';
  }

  @override
  String admissionDraftStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get admissionDraftSelectProgram => 'Choose an educational program';

  @override
  String get admissionDraftProgramsError =>
      'Programs are unavailable right now. You can still complete your personal card.';

  @override
  String get admissionDraftProgramsEmpty =>
      'No programs have been published yet';

  @override
  String get admissionDraftMorePrograms => 'Load more programs';

  @override
  String get admissionDraftLoadError => 'Could not open application data.';

  @override
  String get admissionDraftSaveError =>
      'Could not save changes. Please try again.';

  @override
  String get admissionDraftSaved => 'Form saved';

  @override
  String get admissionApplicationsHistory => 'My application';

  @override
  String get admissionSaveToHistory => 'Save to history';

  @override
  String get admissionApplicationsHistoryEmpty => 'No saved applications yet.';

  @override
  String get admissionDraftSave => 'Save form';

  @override
  String get admissionDraftFinish => 'Finish';

  @override
  String get admissionDraftEdit => 'Fill in or continue';

  @override
  String get admissionDraftReady => 'Personal card complete';

  @override
  String get admissionDraftContractHint =>
      'Information for preparing the contract';

  @override
  String get admissionDraftSubmitHint => 'Check your documents';

  @override
  String get admissionDraftContractPending =>
      'The official contract form will be added later. For now, complete your personal card and choose a program.';

  @override
  String get admissionDraftSendingPending =>
      'Review your details before sending the application to the university.';

  @override
  String get admissionLegacy =>
      'This application is saved on this device only. Review the form, select a programme and confirm submission.';

  @override
  String get admissionSubmitted => 'Submitted';

  @override
  String get admissionRejected => 'Rejected';

  @override
  String get admissionRejectedBody =>
      'Your application was rejected. Complete the form again and submit a new application.';

  @override
  String get admissionRestart => 'Fill in again';

  @override
  String get admissionBadFields =>
      'Check the form, programme and agreement acknowledgement.';

  @override
  String get admissionMissing =>
      'No application was found for these credentials.';

  @override
  String get admissionConflict =>
      'An active application already exists for this IIN this year.';

  @override
  String get admissionAlreadyCreatedTitle => 'Application already created';

  @override
  String get admissionAlreadyCreatedBody =>
      'An application has already been created. Please wait for a response.';

  @override
  String get admissionRate => 'Too many requests. Try again later.';

  @override
  String get admissionUnavailable =>
      'Secure storage is temporarily unavailable.';

  @override
  String get admissionNetwork =>
      'Could not get confirmation from the server. Try again.';

  @override
  String get admissionPending =>
      'Submission is unconfirmed. Retry the same request.';

  @override
  String get admissionUpdated => 'Updated';

  @override
  String get admissionDraftChecklistProgram => 'Educational program selected';

  @override
  String get admissionDraftChecklistCard => 'Personal card completed';

  @override
  String get admissionDraftChecklistContract => 'Official contract form';

  @override
  String get admissionDraftNotReady => 'Not ready yet';

  @override
  String get admissionDraftClear => 'Clear data';

  @override
  String get admissionDraftClearQuestion => 'Clear application data?';

  @override
  String get admissionDraftClearBody =>
      'The selected program and completed personal card will be deleted.';

  @override
  String get admissionDraftCancel => 'Cancel';

  @override
  String get admissionDraftDelete => 'Delete';

  @override
  String get admissionDraftClose => 'Close';

  @override
  String get admissionDraftDiscardTitle => 'Unsaved changes';

  @override
  String get admissionDraftDiscardBody =>
      'Continue editing or close the card without saving your latest changes.';

  @override
  String get admissionDraftContinueEditing => 'Continue editing';

  @override
  String get admissionDraftDiscard => 'Discard';

  @override
  String get admissionDraftPersonalStep => 'Personal details';

  @override
  String get admissionDraftIdentityStep => 'Identity document';

  @override
  String get admissionDraftEducationStep => 'Education and contacts';

  @override
  String get admissionDraftParentsStep => 'Parents\' details';

  @override
  String get admissionDraftSocialStep => 'Social status';

  @override
  String get admissionDraftLastName => 'Last name';

  @override
  String get admissionDraftFirstName => 'First name';

  @override
  String get admissionDraftMiddleName => 'Patronymic';

  @override
  String get admissionDraftNoMiddleName => 'No patronymic';

  @override
  String get admissionDraftGender => 'Sex';

  @override
  String get admissionDraftMale => 'Male';

  @override
  String get admissionDraftFemale => 'Female';

  @override
  String get admissionDraftBirthDate => 'Date of birth';

  @override
  String get admissionDraftNationality => 'Ethnicity';

  @override
  String get admissionDraftCitizenship => 'Citizenship';

  @override
  String get admissionDraftIdentityNumber => 'Identity document number';

  @override
  String get admissionDraftIdentityIssuer => 'Issuing authority';

  @override
  String get admissionDraftIdentityDate => 'Date of issue';

  @override
  String get admissionDraftIin => 'IIN';

  @override
  String get admissionDraftInstitution =>
      'School or institution graduated from';

  @override
  String get admissionDraftGraduationYear => 'Graduation year';

  @override
  String get admissionDraftStudyLanguage => 'Language of instruction';

  @override
  String get admissionDraftKazakh => 'Kazakh';

  @override
  String get admissionDraftRussian => 'Russian';

  @override
  String get admissionDraftEnglish => 'English';

  @override
  String get admissionDraftAddress => 'Registered address';

  @override
  String get admissionDraftPhones => 'Contact phone numbers';

  @override
  String get admissionDraftPhonesHint =>
      'Separate multiple numbers with commas';

  @override
  String get admissionDraftFather => 'Father';

  @override
  String get admissionDraftMother => 'Mother';

  @override
  String get admissionDraftParentName => 'Parent\'s full name';

  @override
  String get admissionDraftParentWork => 'Place of work';

  @override
  String get admissionDraftParentAddress => 'Place of residence';

  @override
  String get admissionDraftParentUnknown => 'Information unavailable';

  @override
  String get admissionDraftSocialHint => 'Select all categories that apply.';

  @override
  String get admissionDraftSocialNone => 'None of the listed categories';

  @override
  String get admissionDraftSocialOrphan => 'Orphan';

  @override
  String get admissionDraftSocialChildDisability =>
      'Disability since childhood';

  @override
  String get admissionDraftSocialGroup1 => 'Disability, group I';

  @override
  String get admissionDraftSocialGroup2 => 'Disability, group II';

  @override
  String get admissionDraftSocialLargeFamily => 'From a large family';

  @override
  String get admissionDraftRequired => 'Complete this field';

  @override
  String get admissionDraftInvalidIin => 'Enter the 12-digit IIN';

  @override
  String get admissionDraftInvalidDate => 'Check the date';

  @override
  String get admissionDraftInvalidYear => 'Enter a valid graduation year';

  @override
  String get admissionDraftInvalidPhone => 'Check the phone numbers';

  @override
  String get admissionDraftChooseDate => 'Choose a date';

  @override
  String get admissionContractPrompt => 'Read the contract';

  @override
  String get admissionContractDone => 'Acknowledged';

  @override
  String admissionFieldsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields left',
      one: '$count field left',
    );
    return '$_temp0';
  }

  @override
  String get admissionFormFilled => 'Form completed';

  @override
  String admissionStepsLeft(int count) {
    return '$count left';
  }

  @override
  String get admissionApplicationSent => 'Application sent';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications yet';

  @override
  String get notificationsEmptyCategory => 'No notifications in this section';

  @override
  String get notificationsYesterday => 'Yesterday';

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
  String get notificationsSections => 'Notification sections';

  @override
  String get notificationsClearSection => 'Clear section filter';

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

  @override
  String get teacherRatingTitle => 'Teacher ratings';

  @override
  String get teacherRatingAction => 'Rate teacher';

  @override
  String get teacherRatingEdit => 'Edit rating';

  @override
  String get teacherRatingNoRound => 'There is no active rating period.';

  @override
  String get teacherRatingNoAvailablePairs =>
      'No teacher and subject pairs are available to rate';

  @override
  String get teacherRatingAllSent =>
      'All available ratings have been submitted';

  @override
  String teacherRatingOpensOn(String date) {
    return 'Opens $date';
  }

  @override
  String teacherRatingClosesOn(String date) {
    return 'Closes $date';
  }

  @override
  String teacherRatingProgress(String rated, String total) {
    return 'Rated $rated of $total';
  }

  @override
  String teacherRatingAttendance(String attended, String held) {
    return 'Classes attended $attended of $held';
  }

  @override
  String get teacherRatingAll => 'All';

  @override
  String get teacherRatingUnrated => 'Unrated';

  @override
  String get teacherRatingRated => 'Rated';

  @override
  String get teacherRatingPending => 'Unrated';

  @override
  String get teacherRatingUnavailable => 'Rating is unavailable.';

  @override
  String get teacherRatingNoPairs =>
      'There are no teachers to rate in this period.';

  @override
  String get teacherRatingNoMatches => 'No results match this filter.';

  @override
  String get teacherRatingLoading => 'Loading teacher ratings';

  @override
  String get teacherRatingError => 'Could not load or save teacher ratings.';

  @override
  String get teacherRatingRoundEnded =>
      'The rating period has ended or is no longer available.';

  @override
  String get teacherRatingCriteriaChanged =>
      'The rating form changed. Review the criteria and scores.';

  @override
  String get teacherRatingSelectionChanged =>
      'The rating data changed. Check the teacher list.';

  @override
  String get teacherRatingCommentRequired => 'Add a comment for the low score.';

  @override
  String get teacherRatingStudentOnly => 'Only students can rate teachers.';

  @override
  String get teacherRatingGateway =>
      'Access to teacher ratings in the mobile app is currently restricted';

  @override
  String get teacherRatingComment => 'Comment';

  @override
  String get teacherRatingAllScores => 'Select a score for every criterion.';

  @override
  String get teacherRatingSaving => 'Saving…';

  @override
  String get teacherRatingSaved => 'Rating saved.';

  @override
  String teacherRatingScore(String criterion, int score) {
    return '$criterion, score $score';
  }

  @override
  String get notificationCategorySupport => 'Support';

  @override
  String get supportTitle => 'Support';

  @override
  String get supportHubApplicantSubtitle => 'FAQ and chat with the call center';

  @override
  String get supportHubFaqTitle => 'Frequently asked questions';

  @override
  String get supportHubFaqSubtitle => 'Answers to common questions';

  @override
  String get supportHubChatTitle => 'Message support';

  @override
  String get supportHubChatSubtitle => 'A call center agent will reply';

  @override
  String get supportHubChatSignIn => 'Sign in to message support';

  @override
  String get supportHubChatOff => 'The chat is temporarily unavailable';

  @override
  String get supportHubCallTitle => 'Call the call center';

  @override
  String supportHubHours(String hours) {
    return 'Working hours: $hours';
  }

  @override
  String get supportHubLoadFailed => 'Could not load support information';

  @override
  String supportUnreadSemantics(int count) {
    return 'Unread replies: $count';
  }

  @override
  String get supportChatEmpty =>
      'Write to us — an agent will reply during working hours';

  @override
  String get supportChatHint => 'Message…';

  @override
  String get supportChatSend => 'Send';

  @override
  String get supportChatSending => 'Sending…';

  @override
  String get supportChatFailed => 'Not sent';

  @override
  String get supportChatSupportLabel => 'Support';

  @override
  String get supportChatAutoReply => 'Auto-reply';

  @override
  String get supportChatClosedNote =>
      'This conversation has ended. A new message starts a new one.';

  @override
  String get supportChatEnd => 'End conversation';

  @override
  String get supportChatEndConfirm =>
      'End this conversation? You can write again — a new one will start.';

  @override
  String get supportChatEndYes => 'End';

  @override
  String get supportCancel => 'Cancel';

  @override
  String get supportChatLoadFailed => 'Could not load the conversation';

  @override
  String get supportChatOffNote =>
      'The support chat is off right now. Please call the call center.';

  @override
  String get supportChatRateLimited => 'Too fast. Wait a moment and try again.';

  @override
  String get supportChatInvalidText =>
      'Check the message: it is empty or too long.';

  @override
  String get supportChatSendError =>
      'The message was not sent. Check your connection and try again.';

  @override
  String get supportChatSessionError => 'Please sign in again.';

  @override
  String get supportChatOlder => 'Showing the latest messages';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredMessage =>
      'This version of UTS Mobile is no longer supported. Update the app to continue.';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String get updateAvailableMessage =>
      'A new version of UTS Mobile is available. Update to get the latest improvements.';

  @override
  String get updateAction => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateOpenStoreFailed =>
      'Could not open the store. Open the app store and update UTS Mobile there.';

  @override
  String get studentUiStudies => 'Studies';

  @override
  String get dashboardShortcutSaveError => 'Could not save shortcuts';

  @override
  String get dashboardShortcutAddTitle => 'Add to home';

  @override
  String get dashboardShortcutChoose => 'Choose a module for quick access';

  @override
  String get dashboardShortcutAllAdded => 'All modules are already added';

  @override
  String get dashboardShortcutAdd => 'Add';

  @override
  String get dashboardShortcutRemove => 'Remove shortcut';

  @override
  String get authActivationRequired => 'Account activation required';

  @override
  String get admissionFaqSubtitle => 'Answers about admission';

  @override
  String get admissionApply => 'Apply';

  @override
  String get admissionFaqUnavailable => 'This section is unavailable';

  @override
  String get admissionFaqLoadError => 'Could not load questions';

  @override
  String get admissionFaqHero => 'All about admissions';

  @override
  String get admissionFaqTopics => 'Documents, exams and study requirements';

  @override
  String get admissionFaqSearch => 'Search questions';

  @override
  String get commonClear => 'Clear';

  @override
  String admissionFaqQuestionCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Questions: $countString';
  }

  @override
  String get admissionFaqEmpty => 'No questions yet';

  @override
  String get admissionFaqNoMatches => 'No matching questions';

  @override
  String get admissionFaqResetSearch => 'Reset search';

  @override
  String get admissionFaqMoreQuestions => 'Still have questions?';

  @override
  String get admissionFaqContact => 'Contact admissions';

  @override
  String get admissionFaqDisclaimer =>
      'Answers are for reference. Confirm current requirements with admissions.';

  @override
  String get admissionDocumentRequirementsEmpty =>
      'Requirements have not been published yet';

  @override
  String get admissionDocumentOptional => 'Optional';

  @override
  String get admissionDocumentQuantity => 'Quantity';

  @override
  String get admissionDocumentOriginal => 'Original';

  @override
  String get admissionDocumentCopy => 'Copy';

  @override
  String get admissionDocumentPreview => 'Preview document';

  @override
  String get admissionDocumentRequirements => 'Document requirements';

  @override
  String get admissionDocumentShareError => 'Could not open sharing';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonShare => 'Share';

  @override
  String get admissionDocumentSearch => 'Find in document';

  @override
  String get admissionDocumentNextMatch => 'Next match';

  @override
  String get admissionDocumentDisplayError =>
      'Could not display the document. Retry or export the file.';

  @override
  String get admissionDocumentPreviousPage => 'Previous page';

  @override
  String get admissionDocumentNextPage => 'Next page';

  @override
  String get admissionDocumentZoomOut => 'Zoom out';

  @override
  String get admissionDocumentFitWidth => 'Fit width';

  @override
  String get admissionDocumentZoomIn => 'Zoom in';

  @override
  String get admissionCalendarDefaultYear => 'Selected by administration';

  @override
  String get admissionContractSample => 'Sample · No. 000';

  @override
  String get admissionContractDescription =>
      'The university provides educational services. The final agreement will specify the study period and payment terms.';

  @override
  String get admissionContractReviewed => 'I have read the agreement';

  @override
  String get admissionActivationHasCode => 'I have an activation code';

  @override
  String get admissionActivationTitle => 'Activate your account';

  @override
  String get admissionActivationInvalid => 'Check the password and details.';

  @override
  String get admissionActivationUnavailable =>
      'Activation unavailable. Contact admissions.';

  @override
  String get admissionActivationSetPassword =>
      'Set a password to sign in to UTS Mobile.';

  @override
  String get admissionActivationApplicationNumber => 'Application number';

  @override
  String get admissionActivationCode => 'Activation code';

  @override
  String get admissionActivationPasswordRules =>
      '6–128 characters; not default or whitespace.';

  @override
  String get admissionActivationConfirmPassword => 'Confirm password';

  @override
  String get admissionActivationUncertain =>
      'Activation outcome unknown. Do not reset the password again. Contact admissions if your login is unknown.';

  @override
  String get admissionActivationSubmit => 'Activate';

  @override
  String get admissionActivationSuccess => 'Account successfully activated!';

  @override
  String get admissionActivationLoginInstructions =>
      'Use this login and the password you set to sign in to UTS Mobile and uts.kuam.kz.';

  @override
  String admissionSectionComingSoon(String section) {
    return '$section: Coming soon';
  }

  @override
  String get applicantSignupCredentials => 'Sign-in details';

  @override
  String get applicantSignupIntro =>
      'You need an email address, a phone number and your full name to create an account. You can complete the rest of the form now or later.';

  @override
  String get applicantSignupOptional => 'Optional';

  @override
  String get applicantSignupPhoneInvalid =>
      'Enter a phone number with at least 10 digits';

  @override
  String get applicantSignupEmailInvalid => 'Enter an email address';

  @override
  String get applicantSignupPasswordHelp =>
      'Use at least six characters. You will sign in with your phone number and this password.';

  @override
  String get applicantSignupAccountCreated => 'Account created';

  @override
  String applicantSignupNextStep(String phone) {
    return 'You can now sign in with $phone. Complete the rest of the form now or come back to it later.';
  }

  @override
  String get applicantSignupFillNow => 'Complete the form';

  @override
  String get commonLater => 'Later';

  @override
  String get applicationPreviewResetZoom => 'Reset zoom';

  @override
  String get applicationPreviewZoomDescription =>
      'Zoom relative to screen width';

  @override
  String get admissionEnrolled => 'Enrolled';

  @override
  String get admissionChecklistApplication => 'Application to the rector';

  @override
  String get admissionChecklistPhotos => 'Six 3×4 photographs';

  @override
  String get admissionChecklistMedical =>
      'Medical certificate No. 075-U, including fluorography';

  @override
  String get admissionChecklistBachelorEducation =>
      'School certificate or diploma with supplement';

  @override
  String get admissionChecklistBachelorIdentity => 'Copy of identity document';

  @override
  String get admissionChecklistEnt => 'UNT certificate';

  @override
  String get admissionChecklistDiploma => 'Diploma with supplements';

  @override
  String get admissionChecklistEmployment => 'Employment record';

  @override
  String get admissionChecklistIdentityCopies => 'Two identity document copies';

  @override
  String get admissionChecklistPublications => 'List of academic works';

  @override
  String get admissionChecklistComprehensiveTest =>
      'Comprehensive testing certificate';

  @override
  String get admissionChecklistResearch =>
      'Publications for 3 years, research plan and essay';

  @override
  String get admissionChecklistKaztest => 'KAZTEST certificate';

  @override
  String get admissionChecklistRequirementDescription =>
      'Requirement from the original published list.';

  @override
  String applicationPreviewRecipient(String university) {
    return 'To the Rector of $university';
  }

  @override
  String applicationPreviewApplicant(String name) {
    return 'from $name';
  }

  @override
  String applicationPreviewAddress(String value) {
    return 'Address: $value';
  }

  @override
  String applicationPreviewPhone(String value) {
    return 'Phone: $value';
  }

  @override
  String applicationPreviewEmail(String value) {
    return 'Email: $value';
  }

  @override
  String applicationPreviewBody(String university) {
    return 'Please review my documents as part of the preliminary admission process at $university.';
  }

  @override
  String applicationPreviewEducationLine(String value) {
    return 'Level of education: $value.';
  }

  @override
  String applicationPreviewProgramLine(String code, String name) {
    return 'Degree program: $code — $name.';
  }

  @override
  String applicationPreviewStudyModeLine(String value) {
    return 'Mode of study: $value.';
  }

  @override
  String applicationPreviewFundingLine(String value) {
    return 'Funding type: $value.';
  }

  @override
  String applicationPreviewDateLine(String value) {
    return 'Date: $value';
  }

  @override
  String get applicationPreviewSignature => 'Signature: __________________';

  @override
  String get applicationPreviewDocumentTitle => 'APPLICATION';

  @override
  String get applicationPreviewRecipientShort => 'To the University Rector';

  @override
  String get applicationPreviewRecipientReference =>
      'See page 2 for official details';

  @override
  String get applicationPreviewApplicantShort => 'from the applicant';

  @override
  String get applicationPreviewApplicantReference =>
      'See page 2 for full details';

  @override
  String get applicationPreviewDetailsReference =>
      'The level, degree program, mode of study and funding type are listed on page 2.';

  @override
  String get applicationPreviewUniversity => 'University';

  @override
  String get applicationPreviewRector => 'Rector';

  @override
  String get applicationPreviewName => 'Applicant’s full name';

  @override
  String get applicationPreviewProgramCode => 'Program code';

  @override
  String get applicationPreviewContinuation => 'APPLICATION CONTINUED';

  @override
  String get applicationPreviewContinuationHelp =>
      'All data is shown in full. Scroll within the page to read longer entries.';

  @override
  String get applicationDemoProgramCode => 'Program code pending (demo)';

  @override
  String get housingFitHigh => 'Great fit';

  @override
  String get housingFitMedium => 'Good fit';

  @override
  String get housingFitLow => 'Weak fit';

  @override
  String get housingFitEmpty => 'Empty room';

  @override
  String housingFitScore(int score) {
    return '$score%';
  }

  @override
  String get housingFitWhyEmpty => 'Nobody lives here yet';

  @override
  String housingFitWhyDepartment(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people from your department',
      one: '$count person from your department',
    );
    return '$_temp0';
  }

  @override
  String housingFitWhyFaculty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people from your faculty',
      one: '$count person from your faculty',
    );
    return '$_temp0';
  }

  @override
  String housingFitWhyOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people from other faculties',
      one: '$count person from other faculties',
    );
    return '$_temp0';
  }

  @override
  String get housingFitCourseAll => 'similar year of study';

  @override
  String get housingFitCourseNone => 'years of study differ a lot';

  @override
  String housingFitCourseSome(int near, int total) {
    return 'similar year for $near of $total';
  }

  @override
  String get housingFitRecommended => 'Recommended';

  @override
  String get housingFitRecommendedHint => 'Best match for you by roommates';

  @override
  String get housingFitNote =>
      'The rating is only a hint: you can choose any room.';

  @override
  String get housingRoomSexMismatch =>
      'Students of the other sex live in this room. Choose another room.';

  @override
  String get housingChooseAnotherRoom => 'Back to the rooms';

  @override
  String get studyGroupClasses => 'Classes and grades';

  @override
  String get studyGroupMaterials => 'Materials and plan';

  @override
  String get studyGroupServices => 'Documents and services';

  @override
  String get gradesTitle => 'Grades';

  @override
  String get gradesGroupBlocked => 'Not admitted';

  @override
  String get gradesGroupOpen => 'No final grade yet';

  @override
  String get gradesGroupClosed => 'Completed';

  @override
  String get gradesJournalTitle => 'Grade book';

  @override
  String gradesMinimum(String minimum) {
    return 'Exam admission threshold: $minimum';
  }

  @override
  String get gradesRk1 => 'RC1';

  @override
  String get gradesRk2 => 'RC2';

  @override
  String get gradesOutsideRk => 'Outside RC';

  @override
  String get gradesRating => 'Rating';

  @override
  String get gradesExam => 'Exam';

  @override
  String get gradesFinal => 'Final';

  @override
  String gradesUntil(String date) {
    return 'until $date';
  }

  @override
  String get gradesAdmitted => 'Admitted';

  @override
  String get gradesNotAdmitted => 'Not admitted';

  @override
  String get gradesUnavailable => 'Data is unavailable right now';

  @override
  String get gradesExamOral => 'oral';

  @override
  String get gradesExamTest => 'test';

  @override
  String get gradesExamMixed => 'mixed';

  @override
  String gradesExamLine(String details) {
    return 'Exam $details';
  }

  @override
  String get gradesKindFilter => 'Type';

  @override
  String get gradesAnyKind => 'All types';

  @override
  String get gradesFilterMarks => 'With a mark';

  @override
  String get gradesFilterMissed => 'Missed';

  @override
  String get gradesFilterUnmarked => 'No mark';

  @override
  String get gradesNoMark => 'no mark';

  @override
  String gradesNeedRating(String rating, String minimum) {
    return 'Rating $rating, $minimum needed';
  }

  @override
  String gradesNoMarksFor(String control) {
    return 'No rating without a mark for $control';
  }

  @override
  String get gradesMark => 'Mark';

  @override
  String get gradesMakeup => 'Make-up';

  @override
  String get gradesCounts => 'Counts towards RC';

  @override
  String gradesMissed(String missed, String madeUp) {
    return 'Missed: $missed, made up: $madeUp';
  }

  @override
  String get gradesNoSubjects => 'No subjects';

  @override
  String get gradesDemo => 'Demo data';

  @override
  String get gradesAttendanceUnavailable =>
      'Absences can\'t be shown right now';

  @override
  String get gradesMakeupsUnavailable => 'Make-ups can\'t be shown right now';

  @override
  String gradesQuietClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more classes without marks',
      one: '$count more class without a mark',
    );
    return '$_temp0';
  }

  @override
  String get gradesHideQuiet => 'Show less';

  @override
  String get gradesNoClasses => 'No marks yet';

  @override
  String get gradesAllKinds => 'All';

  @override
  String get gradesKindLecture => 'Lecture';

  @override
  String get gradesKindPractice => 'Practice';

  @override
  String get gradesKindLab => 'Lab';

  @override
  String get gradesKindSrsp => 'SIWT';

  @override
  String get gradesKindSrs => 'SIW';

  @override
  String get gradesKindUnknown => 'Class';

  @override
  String get gradesPresenceAbsent => 'abs';

  @override
  String get gradesPresenceExcused => 'exc';

  @override
  String get gradesPresenceLate => 'late';

  @override
  String get gradesMadeUp => 'made up';

  @override
  String get gradesCountsZero => '0 points';

  @override
  String get gradesErrorNotStudent => 'For students only';

  @override
  String get gradesErrorNotFound => 'Nothing found';

  @override
  String get gradesErrorTemporary => 'Marks are temporarily unavailable';

  @override
  String get gradesErrorNotForApp => 'Not available yet';

  @override
  String get gradesErrorGeneric => 'Could not load the marks';

  @override
  String get gradesBackToSubjects => 'Back to subjects';

  @override
  String get documentsTabServices => 'Services';

  @override
  String get documentsTabMine => 'My documents';

  @override
  String get documentsGroupNew => 'New for you';

  @override
  String get documentsGroupCertificates => 'Certificates';

  @override
  String get documentsGroupApplications => 'Applications';

  @override
  String get documentsGroupUnavailable => 'Not available yet';

  @override
  String documentsUntil(String moment) {
    return 'until $moment';
  }

  @override
  String documentsOpensOn(String day) {
    return 'Opens $day';
  }

  @override
  String get documentsBlockedUnknown => 'Unavailable now';

  @override
  String get documentsPartial => 'Appeals and retakes may be missing right now';

  @override
  String get documentsSearch => 'Find a service';

  @override
  String get documentsNoServices => 'Nothing to request right now';

  @override
  String get documentsNoMatches => 'Nothing found';

  @override
  String get documentsNone => 'No documents yet';

  @override
  String get documentsOpenServices => 'Choose a service';

  @override
  String get documentsSectionWaiting => 'Waiting for your signature';

  @override
  String get documentsSectionActive => 'In progress';

  @override
  String get documentsSectionDone => 'Ready';

  @override
  String get documentsSectionClosed => 'Withdrawn and refused';

  @override
  String get documentsMore => 'Show more';

  @override
  String get documentsStatusWaiting => 'Waiting for your signature';

  @override
  String get documentsStatusPreparing => 'Being prepared';

  @override
  String get documentsStatusReady => 'Ready';

  @override
  String get documentsStatusReview => 'Under review';

  @override
  String get documentsStatusSigned => 'Signed';

  @override
  String get documentsStatusRejected => 'Refused';

  @override
  String get documentsStatusWithdrawn => 'Withdrawn';

  @override
  String get documentsStatusCertificateWithdrawn => 'Withdrawn';

  @override
  String get documentsStatusInWork => 'In progress';

  @override
  String documentsValidUntil(String day) {
    return 'Valid until $day';
  }

  @override
  String documentsValidDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Valid for $days days',
      one: 'Valid for $days day',
    );
    return '$_temp0';
  }

  @override
  String documentsClosedReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get documentsWhoSigns => 'Who signs';

  @override
  String get documentsYouSign => 'You, with your EDS';

  @override
  String get documentsYou => 'You';

  @override
  String get documentsSignerMissing => 'Not assigned';

  @override
  String get documentsProfileData => 'From your profile';

  @override
  String get documentsPreview => 'Preview PDF';

  @override
  String get documentsOrder => 'Request';

  @override
  String get documentsContinueToSign => 'Continue to signing';

  @override
  String get documentsRequired => 'Fill in this field';

  @override
  String get documentsReasonLabel => 'Reason';

  @override
  String documentsReasonLength(String min, String max) {
    return '$min to $max characters';
  }

  @override
  String get documentsAppealWarning => 'An appeal can also lower the mark.';

  @override
  String get documentsSubmitUncertain =>
      'No answer came back. Check My documents before sending again.';

  @override
  String get documentsOrdered =>
      'Certificate requested. You will be notified when it is ready.';

  @override
  String get documentsNotSentYet =>
      'The application goes further once you sign it.';

  @override
  String get documentsSign => 'Sign with EDS';

  @override
  String get documentsSignResume => 'Continue signing';

  @override
  String get documentsSignOff => 'EDS signing is switched off now';

  @override
  String get documentsResubmit => 'Submit again';

  @override
  String get documentsResubmitUnavailable =>
      'This service cannot be requested now';

  @override
  String get documentsSigners => 'Signatures';

  @override
  String documentsSignedAt(String moment) {
    return 'Signed $moment';
  }

  @override
  String get documentsSignerTurn => 'Signing now';

  @override
  String get documentsSignerNext => 'In the queue';

  @override
  String get documentsSignerNone => 'Not signed';

  @override
  String get documentsEcpNameDiffers =>
      'The name in the digital signature does not match the signer';

  @override
  String get documentsCode => 'Document code';

  @override
  String get documentsCopyCode => 'Copy code';

  @override
  String get documentsCodeCopied => 'Code copied';

  @override
  String get documentsOpenPdf => 'Open PDF';

  @override
  String get documentsActions => 'Actions';

  @override
  String get documentsWithdraw => 'Withdraw';

  @override
  String get documentsWithdrawTitle => 'Withdraw the document?';

  @override
  String get documentsWithdrawReason => 'Reason (optional)';

  @override
  String get documentsReject => 'Refuse';

  @override
  String get documentsRejectTitle => 'Refuse to sign?';

  @override
  String get documentsEcpTitle => 'My EDS';

  @override
  String get documentsEcpNone => 'No EDS linked';

  @override
  String get documentsEcpPending => 'Waiting for a staff check';

  @override
  String get documentsEcpRejected => 'Linking was refused';

  @override
  String get documentsEcpMismatch => 'The EDS does not match your profile';

  @override
  String get documentsEcpConfirmed => 'EDS linked';

  @override
  String get documentsEcpUnknown => 'Unknown state';

  @override
  String get documentsEcpBind => 'Link EDS';

  @override
  String get documentsEcpRebind => 'Link again';

  @override
  String get documentsEcpOwner => 'Owner';

  @override
  String get documentsEcpBoundAt => 'Linked';

  @override
  String get documentsEcpNeeded => 'You cannot sign a document without it.';

  @override
  String get documentsSigningTitle => 'EDS signature';

  @override
  String get documentsBindingTitle => 'Linking EDS';

  @override
  String get documentsSigningReal =>
      'The signature is real and cannot be undone.';

  @override
  String get documentsSigningSees =>
      'The SIGEX service will see the PDF, your name and IIN.';

  @override
  String get documentsBindingSees =>
      'The SIGEX service will see your name and IIN.';

  @override
  String get documentsSigningConsent => 'I understand and give my consent';

  @override
  String documentsSigningOwner(String name) {
    return 'Signed as: $name';
  }

  @override
  String get documentsOpenEgov => 'Open eGov mobile';

  @override
  String get documentsOpenEgovBusiness => 'Open eGov Business';

  @override
  String get documentsSigningWaiting => 'Confirm in eGov mobile';

  @override
  String get documentsSigningScanned => 'Opened in eGov mobile';

  @override
  String get documentsSigningLater =>
      'The result is kept even if you close the app.';

  @override
  String get documentsSigningOpenFailed =>
      'The app did not open. Scan the QR with another phone.';

  @override
  String get documentsSigningLinkFailed =>
      'The app did not open. Check that it is installed.';

  @override
  String get documentsSigningQr => 'QR for another phone';

  @override
  String get documentsSigningOffline => 'No connection. We will check again.';

  @override
  String get documentsSigningSigned => 'Document signed';

  @override
  String get documentsBindingSigned => 'EDS sent';

  @override
  String get documentsSigningCancelled => 'Cancelled in eGov mobile';

  @override
  String get documentsSigningExpired => 'Time ran out';

  @override
  String get documentsSigningFailed => 'The signature was not accepted';

  @override
  String get documentsSigningAgain => 'Start again';

  @override
  String get documentsSigningBusy => 'Finish the signature you started first';

  @override
  String get documentsSigningContinue => 'Continue';

  @override
  String get documentsSigningUnfinished => 'Signing is not finished';

  @override
  String get documentsBindingUnfinished => 'Linking EDS is not finished';

  @override
  String get documentsErrorForm => 'Cannot be sent';

  @override
  String get documentsErrorEcpNotBound =>
      'Your EDS is not linked or awaits a check';

  @override
  String get documentsErrorEcpRejected =>
      'Signed with another EDS, not counted';

  @override
  String get documentsErrorCardNotReady => 'Not everyone has signed yet';

  @override
  String get documentsErrorAlreadySigned =>
      'You have already signed this document';

  @override
  String get documentsErrorNotYourTurn => 'Others sign first';

  @override
  String get documentsErrorClosed => 'The document is already closed';

  @override
  String get documentsErrorComplete =>
      'Everyone has signed, it cannot be withdrawn';

  @override
  String get documentsErrorChanged =>
      'The file is damaged. Tell the university.';

  @override
  String get documentsErrorFileMissing =>
      'The file is missing. Tell the university.';

  @override
  String get documentsErrorReason => 'Check the length of the reason';

  @override
  String get documentsErrorRequestClosed =>
      'The deadline has passed or there is no mark yet';

  @override
  String get documentsErrorRequestExists =>
      'This application is already submitted';

  @override
  String get documentsErrorRequestPending =>
      'Another application for this exam is under review';

  @override
  String get documentsErrorRequestTooMany =>
      'Sign or withdraw the applications you started first';

  @override
  String get documentsErrorTemplate =>
      'The application is not published. Contact the academic office.';

  @override
  String get documentsErrorRateLimited => 'Too often. Wait a minute.';

  @override
  String get documentsErrorNotFound => 'Not found';

  @override
  String get documentsErrorForbidden => 'No access';

  @override
  String get documentsErrorTemporary => 'Documents are temporarily unavailable';

  @override
  String get documentsErrorGeneric => 'That did not work. Try again.';
}
