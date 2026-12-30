// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kazakh (`kk`).
class AppLocalizationsKk extends AppLocalizations {
  AppLocalizationsKk([String locale = 'kk']) : super(locale);

  @override
  String get notificationGroupStudy => 'Оқу';

  @override
  String get notificationGroupCampus => 'Университет өмірі';

  @override
  String get notificationGroupAccount => 'Есептік жазба және қолдау';

  @override
  String get notificationAlwaysOn => 'Әрқашан қосулы';

  @override
  String get notificationsRead => 'Оқылды';

  @override
  String get remoteOpenOutside => 'Басқа қолданба арқылы ашу';

  @override
  String get remotePause => 'Кідірту';

  @override
  String get remotePlay => 'Ойнату';

  @override
  String get remoteCourses => 'Қашықтан оқыту курстары';

  @override
  String get remoteCourse => 'Қашықтан оқыту курсы';

  @override
  String get remoteWork => 'Тапсырма';

  @override
  String get remoteUnknownSubject => 'Пән көрсетілмеген';

  @override
  String get remoteMissingSubjects => 'Кейбір пән атаулары қолжетімсіз.';

  @override
  String get remoteEmpty => 'Сізде әзірге қашықтан оқыту курстары жоқ.';

  @override
  String get remoteEmptyWork => 'Тапсырмалар жоқ';

  @override
  String get remoteComplete => 'Барлық тапсырма қабылданды';

  @override
  String remoteProgress(String accepted, String total, String percent) {
    return '$total тапсырманың $accepted қабылданды · $percent%';
  }

  @override
  String remoteSemester(String number) {
    return '$number-семестр';
  }

  @override
  String remoteWeek(String number) {
    return '$number-апта';
  }

  @override
  String remoteWindow(String start, String end) {
    return 'Орындау кезеңі $start — $end';
  }

  @override
  String remoteDue(String date) {
    return 'Тапсыру мерзімі $date';
  }

  @override
  String remoteOpens(String date) {
    return '$date ашылады';
  }

  @override
  String remotePoints(String number) {
    return 'Балл $number';
  }

  @override
  String remotePassing(String number) {
    return 'Өту балы $number';
  }

  @override
  String get remoteClosed => 'Әлі ашылған жоқ';

  @override
  String get remoteOverdue => 'Мерзімі өткен';

  @override
  String get remoteLate => 'Мерзімнен кейін тапсырылды';

  @override
  String get remoteAssigned => 'Тағайындалды';

  @override
  String get remoteSubmitted => 'Тексерілуде';

  @override
  String get remoteReturned => 'Толықтыру қажет';

  @override
  String get remoteAwaiting => 'Қабылдауды күтуде';

  @override
  String get remoteAccepted => 'Қабылданды';

  @override
  String get remoteSuperseded => 'Ауыстырылды';

  @override
  String get remoteCancelled => 'Күші жойылды';

  @override
  String get remoteUnknownStatus => 'Күйі белгісіз';

  @override
  String get remoteInstructions => 'Шарт';

  @override
  String get remoteMaterials => 'Оқытушы материалдары';

  @override
  String get remoteAnswer => 'Жауап';

  @override
  String get remoteAnswerText => 'Жауап мәтіні';

  @override
  String get remoteAnswerFormat => 'Жауап пішімі';

  @override
  String get remotePreview => 'Жауапты алдын ала қарау';

  @override
  String get remotePlain => 'Кәдімгі мәтін';

  @override
  String get remoteMath => 'Математика';

  @override
  String get remoteChemistry => 'Химия';

  @override
  String get remotePhysics => 'Физика';

  @override
  String get remoteCode => 'Код';

  @override
  String get remoteNeedsFile => 'Файл тіркеңіз';

  @override
  String get remoteNeedsText => 'Жауап жазыңыз';

  @override
  String get remoteNeedsEither =>
      'Жауап жазыңыз, файл тіркеңіз немесе екеуін де орындаңыз';

  @override
  String get remoteChooseFiles => 'Файлдарды таңдау';

  @override
  String get remoteRemoveFile => 'Файлды алып тастау';

  @override
  String remoteUploadRules(String count, String megabytes, String types) {
    return '$count файлға дейін, бір файлға $megabytes МБ дейін. Пішімдер $types.';
  }

  @override
  String remoteFileSize(String number) {
    return '$number МБ';
  }

  @override
  String get remoteFileRejected =>
      'Таңдалған файлдардың қолжетімділігін, пішімі мен өлшемін тексеріңіз.';

  @override
  String get remoteHistory => 'Тапсыру тарихы';

  @override
  String remoteAttempt(String number) {
    return '$number-әрекет';
  }

  @override
  String get remoteComment => 'Оқытушы пікірі';

  @override
  String get remoteDownload => 'Жүктеп алу';

  @override
  String get remoteOpen => 'Ашу';

  @override
  String get remoteFileUnavailable => 'Файл қолжетімсіз';

  @override
  String get remoteStorage => 'Файл жазылмады. Бос орынды тексеріңіз.';

  @override
  String get remoteIncomplete => 'Файл толық жүктелмеді. Қайта жүктеп алыңыз.';

  @override
  String get remoteSend => 'Тексеруге жіберу';

  @override
  String get remoteResend => 'Толықтырылған жауапты жіберу';

  @override
  String get remoteSending => 'Жауап жіберіліп жатыр…';

  @override
  String get remoteWaiting => 'Сервер жауабын күтіп жатырмыз…';

  @override
  String get remoteChecking => 'Жіберу күйін тексеріп жатырмыз…';

  @override
  String get remoteCheckStatus => 'Күйін тексеру';

  @override
  String get remoteUncertain => 'Әрекет нәтижесі расталмады. Нобай сақталды.';

  @override
  String get remoteObserved =>
      'Серверде деректері сәйкес келетін жаңа әрекет бар. Келесі жіберуден бұрын тарихты тексеріңіз.';

  @override
  String get remoteServerAdvanced =>
      'Сервердегі тапсырманың күйі өзгерді. Алдыңғы жіберілімнің нәтижесі расталмады. Нобай сақталды.';

  @override
  String get remoteRetryTitle => 'Әрекетті қайталау керек пе?';

  @override
  String get remoteRetryWarning =>
      'Соңғы тексерістер өзгерісті көрсетпеді. Алдыңғы әрекет әлі сақталуы мүмкін.';

  @override
  String get remoteSent => 'Жауап тексеруге жіберілді.';

  @override
  String get remoteAccept => 'Жұмысты қабылдау';

  @override
  String get remoteAcceptPrompt => 'Тексерілген жұмысты қабылдауды растаңыз.';

  @override
  String get remoteWorkAccepted => 'Тексерілген жұмыс қабылданды.';

  @override
  String get remoteUnavailable =>
      'Қашықтан оқыту курстары мобильді қолданбада қолжетімсіз.';

  @override
  String get remoteUnauthorized => 'Сессия расталмады. Деректерді жаңартыңыз.';

  @override
  String get remoteForbidden => 'Бұл ресурсқа немесе әрекетке рұқсатыңыз жоқ.';

  @override
  String get remoteNotFound => 'Курс, тапсырма немесе файл енді қолжетімсіз.';

  @override
  String get remoteInvalid =>
      'Сервер әрекетті қабылдамады немесе деректер оқылмады. Тапсырманы жаңартып, жауапты тексеріңіз.';

  @override
  String get remoteTooLarge =>
      'Тіркемелердің өлшемі сұрау шегінен асады. Файлдардың көлемін азайтыңыз.';

  @override
  String get remoteMaintenance =>
      'Техникалық жұмыстар жүріп жатыр. Қолжетімділік қалпына келгенде күйді тексеріңіз.';

  @override
  String get remoteNetwork =>
      'Қосылу мүмкін болмады. Байланысты тексеріп, қайталаңыз.';

  @override
  String get remoteError =>
      'Деректерді жүктеу немесе әрекетті орындау мүмкін болмады.';

  @override
  String studentLessonDetailsDate(String date, String weekday) {
    return '$date, $weekday';
  }

  @override
  String get attendanceLessonNotStarted => 'Сабақ әлі басталған жоқ';

  @override
  String get attendanceCheckinTitle => 'Қатысуды белгілеу';

  @override
  String get attendanceEnterPin => 'PIN кодын енгізіңіз';

  @override
  String get attendanceCheckedIn => 'Қатысуыңыз тіркелді!';

  @override
  String get attendanceDone => 'Дайын';

  @override
  String get attendanceVerifiedStatus => 'Қатысудың ағымдағы мәртебесі';

  @override
  String get attendanceVerifying => 'Қатысуды тексеріп жатырмыз…';

  @override
  String get attendanceUnconfirmed => 'Қатысуды растау мүмкін болмады';

  @override
  String get attendanceUnconfirmedBody =>
      'Нәтиже әзірге белгісіз. Қатысу мәртебесін тексеріңіз.';

  @override
  String get attendanceAuthorizationRefreshed =>
      'Сеанс жаңартылды. Белгілеуді қайталаңыз.';

  @override
  String get attendanceStatusCheckFailed =>
      'Мәртебе жүктелмеді. Қайта тексеріңіз.';

  @override
  String get attendanceRetryAfterCheck =>
      'Серверде әзірге белгі жоқ. Қолмен қайталап көріңіз.';

  @override
  String get attendanceCheckStatus => 'Мәртебені тексеру';

  @override
  String get attendanceCheckinFailed => 'Қатысу белгісін жіберу мүмкін болмады';

  @override
  String get attendanceScanAgain => 'Басқа QR кодын сканерлеу';

  @override
  String attendancePreviousStatus(String status) {
    return 'Алдыңғы мәртебе: $status';
  }

  @override
  String attendanceLastKnown(String status) {
    return 'Соңғы белгілі мәртебе: $status';
  }

  @override
  String attendanceCardNotUpdated(String status) {
    return '$status · жаңартылмаған';
  }

  @override
  String get studentAllLessons => 'Барлық сабақтар';

  @override
  String get studentUiLessonTimeAndPlace => 'Уақыты мен орны';

  @override
  String studentUpcomingDate(String day, String date) {
    return '$day, $date';
  }

  @override
  String studentUpcomingRoom(String number) {
    return '$number-ауд.';
  }

  @override
  String studentUpcomingBuilding(String number) {
    return '$number-корпус';
  }

  @override
  String studentUpcomingLocation(String building, String room) {
    return '$building · $room';
  }

  @override
  String get maintenanceTitle => 'Техникалық жұмыстар жүріп жатыр';

  @override
  String get maintenanceDefaultMessage =>
      'Платформаны жаңарту кезінде UTS Mobile уақытша қолжетімсіз.';

  @override
  String maintenanceEstimatedEnd(String time) {
    return 'Болжалды аяқталу уақыты: $time';
  }

  @override
  String get maintenanceContinues => 'Техникалық жұмыстар әлі жалғасып жатыр.';

  @override
  String get maintenanceChecking => 'Қолжетімділікті тексеріп жатырмыз…';

  @override
  String get maintenanceCheck => 'Қолжетімділікті тексеру';

  @override
  String get maintenanceCheckFailed =>
      'Қолжетімділікті тексеру мүмкін болмады. Қайталап көріңіз.';

  @override
  String get maintenanceAutoCheck =>
      'Қолданба ашық кезде қолжетімділік автоматты түрде тексеріледі.';

  @override
  String get maintenanceSessionSaved => 'Сеансыңыз осы құрылғыда сақталған.';

  @override
  String get maintenanceScheduled => 'Техникалық жұмыстар жоспарланған';

  @override
  String maintenanceStarts(String time) {
    return 'Басталуы: $time';
  }

  @override
  String get maintenanceDismiss =>
      'Техникалық жұмыстар туралы хабарландыруды жабу';

  @override
  String attendanceOpensAt(String time) {
    return 'Ашылуы: $time (кампус уақыты).';
  }

  @override
  String attendanceClosesAt(String time) {
    return 'Жабылуы: $time (кампус уақыты).';
  }

  @override
  String get attendanceDeviceUnavailable =>
      'Құрылғы деректерін алу мүмкін болмады. Белгі жіберілмеді. Қайталап көріңіз.';

  @override
  String get attendanceSharedPhone =>
      'Осы құрылғыдан бұл сабаққа басқа студент белгіленген.';

  @override
  String get attendanceStaleQr => 'QR коды ескірген. Жаңа кодты сканерлеңіз.';

  @override
  String get attendanceNotFound => 'Сабақ немесе QR коды табылмады.';

  @override
  String get attendanceNotInList =>
      'Сіз бұл сабақтың студенттер тізімінде жоқсыз.';

  @override
  String get attendanceNotStudent => 'Белгі қою тек студенттерге қолжетімді.';

  @override
  String get attendancePinWrong => 'Қатысу коды қате.';

  @override
  String get attendancePinLocked =>
      'Сәтсіз әрекеттерден кейін код енгізуді сервер бұғаттады.';

  @override
  String get attendancePinDigits => 'Төрт таңбалы қатысу кодын енгізіңіз.';

  @override
  String get attendanceMaintenance =>
      'Техникалық жұмыстарға байланысты сервис уақытша қолжетімсіз.';

  @override
  String get attendanceNotForApp =>
      'Бұл әрекет мобильді қолданбада қолжетімсіз.';

  @override
  String get attendanceGeneralError =>
      'Қатысуды белгілеу мүмкін болмады. Қайталап көріңіз.';

  @override
  String attendanceAttemptsLeft(int count) {
    return 'Қалған әрекеттер: $count.';
  }

  @override
  String attendanceWaitMinutes(int count) {
    return '$count мин күтіңіз.';
  }

  @override
  String get attendanceLocationTitle => 'Орналасқан жерді растау';

  @override
  String get attendanceLocationExplanation =>
      'Қатысу белгіленді. Университет осы белгіні тексеру үшін орналасқан жерді сұрады. Координаттар қолданба ашық кезде бір рет жіберіледі; қозғалыс тарихы сақталмайды. Бас тартуға болады.';

  @override
  String get attendanceLocationAllow => 'Жалғастыру';

  @override
  String get attendanceLocationDecline => 'Жібермеу';

  @override
  String get attendanceLocationRequesting => 'Орналасқан жер сұралуда…';

  @override
  String get attendanceLocationSaved => 'Орналасқан жер жіберілді.';

  @override
  String get attendanceLocationNotSaved =>
      'Орналасқан жер сақталмады. Қайта белгілеу қажет емес.';

  @override
  String get lockTitle => 'Қолданбаны қорғау';

  @override
  String get lockEnterPin => 'PIN кодын енгізіңіз';

  @override
  String get lockCreatePin => 'PIN кодын жасаңыз';

  @override
  String get lockConfirmPin => 'PIN кодын қайталаңыз';

  @override
  String get lockCurrentPin => 'Қазіргі PIN кодын енгізіңіз';

  @override
  String get lockSetupDescription =>
      'Қолданбаны төрт таңбалы PIN кодымен қорғаңыз. Оны қауіпсіздік баптауларында кейін қосуға болады.';

  @override
  String get lockSkip => 'Өткізіп жіберу';

  @override
  String get lockMismatch =>
      'PIN кодтары сәйкес келмейді. PIN кодын қайта жасаңыз.';

  @override
  String get lockWrongPin => 'PIN коды қате';

  @override
  String get lockStorageError =>
      'Қорғауды оқу немесе сақтау мүмкін болмады. Қайталап көріңіз немесе сеансты аяқтап, қайта кіріңіз.';

  @override
  String get lockBiometricTitle => 'Биометрияны қосу керек пе?';

  @override
  String get lockBiometricDescription =>
      'Қолданбаны жүйелік биометриямен ашыңыз. PIN коды қосымша кіру тәсілі болып қалады.';

  @override
  String get lockBiometricReason => 'UTS Mobile қолданбасына кіруді растаңыз';

  @override
  String get lockBiometricEnable => 'Биометрияны қосу';

  @override
  String get lockBiometricUse => 'Биометрияны пайдалану';

  @override
  String get lockBiometricCanceled =>
      'Биометрия тоқтатылды. PIN кодын енгізіңіз.';

  @override
  String get lockBiometricUnavailable =>
      'Биометрия қолжетімсіз немесе бапталмаған. PIN кодын пайдаланыңыз.';

  @override
  String get lockBiometricLocked =>
      'Жүйе биометрияны бұғаттады. PIN кодын пайдаланыңыз.';

  @override
  String get lockBiometricError =>
      'Биометрияны тексеру мүмкін болмады. PIN кодын пайдаланыңыз.';

  @override
  String get lockNotNow => 'Кейінірек';

  @override
  String get lockForgotPin => 'PIN кодын ұмыттыңыз ба?';

  @override
  String get lockForgotDescription =>
      'PIN кодын қалпына келтіру үшін ағымдағы сеансты аяқтап, логин мен құпиясөз арқылы қайта кіру қажет. Жергілікті қорғау өшіріледі.';

  @override
  String get lockSignOut => 'Шығып, қайта кіру';

  @override
  String get lockPinEnabled => 'PIN коды қосылған';

  @override
  String get lockPinDisabled => 'PIN коды өшірілген';

  @override
  String get lockEnablePin => 'PIN кодын қосу';

  @override
  String get lockDisablePin => 'PIN кодын өшіру';

  @override
  String get lockChangePin => 'PIN кодын өзгерту';

  @override
  String get lockBiometrics => 'Биометрия';

  @override
  String get lockOn => 'Қосылған';

  @override
  String get lockOff => 'Өшірілген';

  @override
  String get lockDeleteDigit => 'Соңғы санды жою';

  @override
  String get lockRetry => 'Қайталау';

  @override
  String get lockCancel => 'Бас тарту';

  @override
  String lockWait(int seconds) {
    return 'Әрекеттер тым көп. $seconds с күтіңіз.';
  }

  @override
  String lockPinProgress(int count) {
    return 'Енгізілген сандар: 4 ішінен $count';
  }

  @override
  String authRetryAfter(int seconds) {
    return '$seconds секундтан кейін қайталауға болады.';
  }

  @override
  String get authSessionNotFound => 'Сессия аяқталған немесе табылмады.';

  @override
  String get authSessionInvalid =>
      'Сессияны анықтау мүмкін болмады. Тізімді жаңартыңыз.';

  @override
  String get authAccountUnavailable =>
      'Тіркелгі қолжетімсіз. Қолдау қызметіне хабарласыңыз.';

  @override
  String get authRecoveryRequired =>
      'Сессияны қауіпсіз қалпына келтіру мүмкін емес. Қайта кіріңіз.';

  @override
  String get authSessionChecking => 'Сақталған сессия тексерілуде';

  @override
  String get authSessionOffline => 'Интернетке қосылмаған';

  @override
  String get authSessionOfflineDescription =>
      'Қолданба сақталған сессияны тексере алмайды. Интернет байланысын тексеріп, әрекетті қайталаңыз.';

  @override
  String get authSessionCheckUnavailable =>
      'Сақталған сессияны тексеру мүмкін болмады';

  @override
  String get authSessionStorageUnavailable =>
      'Сессия қоймасы қолжетімсіз. Әрекетті қайталаңыз.';

  @override
  String get authUnknownDevice => 'Белгісіз құрылғы';

  @override
  String get applicantApplicationsTab => 'Өтініштер';

  @override
  String get applicantApplicationsDevelopment => 'Әзірленуде';

  @override
  String get universityAbout => 'Университет туралы';

  @override
  String get universityStudyTitle => 'Таныс бол, бұл — біздің университет';

  @override
  String get universityStudyBody =>
      'Жаңа тарау осы жерден басталады: қызықты сабақтар, алғашқы жобалар және бірге алға ұмтылатын достар. Бізге қосыл!';

  @override
  String get universityCampusTitle => 'Келгің келіп тұратын орта';

  @override
  String get universityCampusBody =>
      'Сабақ алдында достармен кездесу, үзілісте идея талқылау, сабақтан кейін өз жобаңа уақыт бөлу. Біздің атмосфера осындай.';

  @override
  String get universityLifeTitle => 'Өз ортаң. Ең жарқын сәттерің.';

  @override
  String get universityLifeBody =>
      'Оқу — үлкен оқиғаның бір бөлігі ғана. Жаңа достар, іс-шаралар, шығармашылық пен ортақ жеңістер — еске алатын сәттер көп болады!';

  @override
  String get catalogAllTests => 'Барлық тесттер';

  @override
  String get catalogLevel => 'Білім деңгейі';

  @override
  String get examEnt => 'Ұлттық бірыңғай тестілеу (ҰБТ)';

  @override
  String get examComplex => 'Кешенді тестілеу (КТ)';

  @override
  String get examCreative => 'Шығармашылық емтихан';

  @override
  String get examInterview => 'Әңгімелесу';

  @override
  String get examInternal => 'Қабылдау емтиханы';

  @override
  String get subjectMathematics => 'Математика';

  @override
  String get subjectInformatics => 'Информатика';

  @override
  String get subjectPhysics => 'Физика';

  @override
  String get subjectChemistry => 'Химия';

  @override
  String get subjectBiology => 'Биология';

  @override
  String get subjectGeography => 'География';

  @override
  String get subjectWorldHistory => 'Дүниежүзі тарихы';

  @override
  String get subjectKazakhstanHistory => 'Қазақстан тарихы';

  @override
  String get subjectLaw => 'Құқық негіздері';

  @override
  String get subjectForeignLanguage => 'Шет тілі';

  @override
  String get subjectEnglish => 'Ағылшын тілі';

  @override
  String get subjectKazakh => 'Қазақ тілі';

  @override
  String get subjectRussian => 'Орыс тілі';

  @override
  String get subjectKazakhLiterature => 'Қазақ әдебиеті';

  @override
  String get subjectRussianLiterature => 'Орыс әдебиеті';

  @override
  String get catalogSearch => 'Бағдарлама атауы немесе коды';

  @override
  String get catalogAll => 'Барлық деңгейлер';

  @override
  String get catalogBachelor => 'Бакалавриат';

  @override
  String get catalogMaster => 'Магистратура';

  @override
  String get catalogDoctorate => 'Докторантура';

  @override
  String get catalogEmpty => 'Бағдарламалар табылмады';

  @override
  String get catalogError => 'Бағдарламалар жүктелмеді';

  @override
  String get carouselError => 'Жазбалар жүктелмеді';

  @override
  String get applicantServerError => 'Сервер қатесі';

  @override
  String get catalogPageHint => 'Іздеу мен сүзгі ағымдағы бетке қолданылады.';

  @override
  String get catalogAbout => 'Бағдарлама туралы';

  @override
  String get catalogDescription => 'Бағдарлама сипаттамасы';

  @override
  String get catalogLanguage => 'Оқу тілі';

  @override
  String get catalogSubjects => 'Бейіндік пәндер';

  @override
  String get catalogExam => 'Қабылдау емтиханы';

  @override
  String get catalogPaid => 'Ақылы';

  @override
  String get catalogGrant => 'Грант';

  @override
  String get catalogScore => 'Ең төменгі балл';

  @override
  String get catalogPrevious => 'Артқа';

  @override
  String get catalogNext => 'Келесі';

  @override
  String get catalogRefresh => 'Жаңарту';

  @override
  String get catalogClear => 'Іздеуді тазарту';

  @override
  String catalogCount(Object count, Object total) {
    return 'Көрсетілгені: $count · Барлық бағыттар: $total';
  }

  @override
  String catalogPage(Object page) {
    return 'Бет $page';
  }

  @override
  String get catalogConditions => 'Қабылдау шарттары';

  @override
  String get catalogNote =>
      'Ең төменгі балл мен қабылдау шарттарын қабылдау комиссиясынан нақтылаңыз.';

  @override
  String get catalogTuitionNote => 'Таңдалған бағдарлама нұсқасының оқу ақысы.';

  @override
  String get catalogReset => 'Сүзгілерді тазарту';

  @override
  String get appTitle => 'KUAM University';

  @override
  String get applicant => 'Талапкер';

  @override
  String get applicantEntry => 'Мен талапкермін';

  @override
  String get student => 'Студент';

  @override
  String get tuitionTitle => 'Оқу ақысы';

  @override
  String get academicYear => 'Оқу жылы';

  @override
  String get perYear => 'жылына';

  @override
  String get demoData => 'Демонстрациялық деректер';

  @override
  String get demoWarning => 'Бағалар тек тестілеу үшін көрсетілген.';

  @override
  String get tuitionUnavailable => 'Оқу ақысы әлі жарияланбаған';

  @override
  String get retry => 'Қайталау';

  @override
  String get appStateLoading => 'Жүктелуде';

  @override
  String get authCheckingSession => 'Серверлік сессия тексерілуде…';

  @override
  String get authProfileSyncing => 'Профиль деректері жүктелуде…';

  @override
  String get authProfileSyncUnavailable =>
      'Кіру орындалды, бірақ профиль деректері уақытша қолжетімсіз.';

  @override
  String get authCancelLogin => 'Кіруден бас тарту';

  @override
  String get authPasswordChangeRequired =>
      'Қолданбаға кіру үшін алдымен UTS сайтында бастапқы құпиясөзіңізді өзгертіңіз.';

  @override
  String get authClientInvalid =>
      'Қолданба конфигурациясында қате бар. Қолдау қызметіне хабарласыңыз.';

  @override
  String get authMobileSignInUnavailable =>
      'Мобильді қолданба арқылы кіру уақытша қолжетімсіз. UTS сайтын пайдаланыңыз.';

  @override
  String get settingsTitle => 'Баптаулар';

  @override
  String get quickSettingsTitle => 'Жылдам баптаулар';

  @override
  String get appLanguage => 'Қолданба тілі';

  @override
  String get admissionBannerLabel => 'УНИВЕРСИТЕТКЕ ТҮСУ';

  @override
  String get admissionBannerTitle => 'Болашағың осы жерден басталады';

  @override
  String get admissionBannerDescription =>
      'Болашақ студенттерге қажетті ақпарат бір қосымшада.';

  @override
  String get admissionSection => 'Оқуға түсу';

  @override
  String get programsTitle => 'Білім беру бағдарламалары';

  @override
  String get programsSubtitle => 'Мамандықтар мен бағыттар';

  @override
  String get tuitionSubtitle => 'Оқу ақысы туралы ақпарат';

  @override
  String get calendarTitle => 'Қабылдау күнтізбесі';

  @override
  String get calendarSubtitle => 'Маңызды күндер';

  @override
  String get documentsTitle => 'Құжаттар';

  @override
  String get documentsSubtitle => 'Оқуға түсу үшін қажетті құжаттар';

  @override
  String get dormitoryTitle => 'Жатақхана';

  @override
  String get dormitorySubtitle => 'Тұру және орналастыру';

  @override
  String get contactsTitle => 'Байланыс';

  @override
  String get contactsSubtitle => 'Қабылдау комиссиясы';

  @override
  String get tuitionSearch => 'Білім беру бағдарламасын іздеу';

  @override
  String get tuitionDemoWarning =>
      'Демонстрациялық бағалар. Ресми оқу ақысы болып саналмайды.';

  @override
  String get tuitionDataSource => 'Деректер көзі';

  @override
  String get tuitionApiUnavailable => 'Оқу ақысының API жүйесі әлі қосылмаған';

  @override
  String get tuitionNoResults => 'Бағдарламалар табылмады';

  @override
  String get tuitionYear => 'Оқу жылы';

  @override
  String get calendarDemoWarning =>
      'Демонстрациялық іс-шаралар. Бұл күндер қабылдау комиссиясының ресми мерзімдері емес.';

  @override
  String get calendarApiUnavailable =>
      'Серверлік күнтізбе әлі қосылмаған. Ресми күндер жарияланған жоқ.';

  @override
  String get calendarLoadError => 'Күнтізбені жүктеу мүмкін болмады';

  @override
  String get calendarPreviousMonth => 'Алдыңғы ай';

  @override
  String get calendarNextMonth => 'Келесі ай';

  @override
  String get calendarChooseMonth => 'Күнді, айды және жылды таңдаңыз';

  @override
  String get calendarEventsForDay => 'Күн оқиғалары';

  @override
  String get calendarNoEvents => 'Таңдалған күнге іс-шара жоқ';

  @override
  String get calendarUpcoming => 'Алдағы іс-шаралар';

  @override
  String get calendarNoUpcoming => 'Алдағы іс-шаралар жоқ';

  @override
  String get calendarLocation => 'Өтетін орны';

  @override
  String get calendarClose => 'Жабу';

  @override
  String get mobileSessionsTitle => 'Белсенді сеанстар';

  @override
  String get mobileSessionsRetry => 'Қайталау';

  @override
  String get mobileSessionsEmpty => 'Белсенді сессиялар жоқ';

  @override
  String get mobileSessionsLogoutOthers => 'Басқа құрылғылардан шығу';

  @override
  String get mobileSessionsLogoutAll => 'Барлық құрылғылардан шығу';

  @override
  String get mobileSessionsPassword => 'Ағымдағы құпиясөз';

  @override
  String get mobileSessionsConfirm => 'Растау';

  @override
  String get mobileSessionsCurrent => 'Осы құрылғы';

  @override
  String get mobileSessionsRevoke => 'Сессияны аяқтау';

  @override
  String get mobileSessionsActionFailed => 'Сессияларды жаңарту мүмкін болмады';

  @override
  String get mobileSessionsCurrentDevice => 'Ағымдағы құрылғы';

  @override
  String get mobileSessionsOtherDevices => 'Басқа құрылғылар';

  @override
  String mobileSessionsLastActivity(String date) {
    return 'Соңғы белсенділік: $date';
  }

  @override
  String get calendarTypeDocuments => 'Құжаттарды қабылдау';

  @override
  String get calendarTypeExam => 'Қабылдау емтихандары';

  @override
  String get calendarTypeConsultation => 'Кеңес';

  @override
  String get calendarTypeResults => 'Нәтижелерді жариялау';

  @override
  String get calendarTypeOther => 'Басқа іс-шара';

  @override
  String get levelBachelor => 'Бакалавриат';

  @override
  String get levelMaster => 'Магистратура';

  @override
  String get levelDoctorate => 'Докторантура';

  @override
  String get documentsActualityWarning =>
      'Тізім университет жариялаған PDF құжаттарына негізделген. Ағымдағы қабылдау науқаны үшін өзектілігін нақтылаңыз. Электрондық көшірме түпнұсқаны алмастырмайды.';

  @override
  String documentsProgress(int prepared, int total) {
    return 'Дайын: $prepared / $total';
  }

  @override
  String get documentsOpenOriginal => 'Түпнұсқа PDF ашу';

  @override
  String get documentsDetails => 'Толық талаптар';

  @override
  String get requirementRequired => 'Міндетті';

  @override
  String get requirementConditional => 'Бар болса / шартты';

  @override
  String get requirementUnspecified => 'Нақтылау қажет';

  @override
  String get documentsOriginalRequired => 'Түпнұсқа қажет';

  @override
  String documentsCopies(int count) {
    return 'Көшірме: $count';
  }

  @override
  String get documentsSeeOriginal => 'Түпнұсқа тізімді қараңыз';

  @override
  String get documentsOriginalTitle => 'Түпнұсқа тізім';

  @override
  String get documentsPdfError =>
      'PDF тексерілмеді. Қайталап көріңіз немесе түпнұсқа сілтемені ашыңыз.';

  @override
  String get documentsPdfReady =>
      'PDF тексерілді. Масштабтау және беттерді айналдыру үшін қолданба ішінде ашыңыз.';

  @override
  String get documentsViewInApp => 'Қолданбада ашу';

  @override
  String get documentsOpenBrowser => 'Браузерде ашу';

  @override
  String get applicationSectionTitle => 'Құжаттарды алдын ала тексеру';

  @override
  String get applicationSectionSubtitle => 'Серверге жіберілмейтін демо-өтінім';

  @override
  String get applicationEntryTitle => 'Құжаттарды тапсыру';

  @override
  String get applicationEntrySubtitle =>
      'Өтінім беру, тексеру және қажетті құжаттар тізімі';

  @override
  String get applicationSectionDescription =>
      'Бұл бөлім құжаттарды қабылдау комиссиясының алдын ала тексеруіне арналған.';

  @override
  String get applicationReleaseUnavailable =>
      'Университет сервисі әлі қосылмағандықтан, өтінім беру және тексеру уақытша қолжетімсіз.';

  @override
  String get applicationDemoWarning =>
      'Демо режим: нақты жеке деректерді енгізбеңіз. Өтінім университетке жіберілмейді.';

  @override
  String get applicationCreate => 'Құжаттарды тапсыру';

  @override
  String get applicationCheck => 'Өтінімді тексеру';

  @override
  String get applicationNext => 'Келесі';

  @override
  String get applicationBack => 'Артқа';

  @override
  String get applicationStepProgram => 'Деңгей және бағдарлама';

  @override
  String get applicationStepProfile => 'Сауалнама';

  @override
  String get applicationStepDocuments => 'Құжаттар';

  @override
  String get applicationStepReview => 'Тексеру';

  @override
  String get applicationLevel => 'Білім деңгейі';

  @override
  String get applicationProgram => 'Білім беру бағдарламасы';

  @override
  String get applicationDemoPrograms =>
      'Демо-бағдарламалар: API бағдарламаларды деңгей бойынша әлі жіктемейді';

  @override
  String get applicationPersonalWarning =>
      'Нақты жеке деректерді пайдаланбаңыз; нысан тек жадта жұмыс істейді.';

  @override
  String get applicationLastName => 'Тегі';

  @override
  String get applicationFirstName => 'Аты';

  @override
  String get applicationMiddleName => 'Әкесінің аты (міндетті емес)';

  @override
  String get applicationPhone => 'Телефон';

  @override
  String get applicationEmail => 'Email (міндетті емес)';

  @override
  String get applicationRequired => 'Міндетті өрісті толтырыңыз';

  @override
  String get applicationInvalidEmail => 'Дұрыс email енгізіңіз';

  @override
  String get applicationFakeFilesWarning =>
      'Тіркемелер тек ойдан шығарылған файл атауларымен модельденеді.';

  @override
  String get applicationNoAttachment => 'Демо-тіркеме жоқ';

  @override
  String get applicationAttachDemo => 'Демо-файл тіркеу';

  @override
  String get applicationRemoveAttachment => 'Демо-файлды жою';

  @override
  String get applicationApplicant => 'Талапкер';

  @override
  String applicationAttachedCount(int count, int total) {
    return 'Тіркелді: $count / $total';
  }

  @override
  String get applicationSubmit => 'Алдын ала тексеруге жіберу';

  @override
  String get applicationCreated => 'Демо-өтінім жасалды';

  @override
  String get applicationNumber => 'Өтінім нөмірі';

  @override
  String get applicationAccessCode => 'Құпия код';

  @override
  String get applicationSaveCode =>
      'Нөмір мен кодты сақтаңыз. Демо деректер қолданба қайта іске қосылғанда жойылады.';

  @override
  String get applicationMemoryWarning =>
      'Демо-өтінімдер тек жадта сақталады және қайта іске қосылғанда жойылады. Құпия код сақталмайды.';

  @override
  String get applicationAccessDenied => 'Нөмір немесе құпия код қате';

  @override
  String get applicationNotFound =>
      'Өтінім табылмады немесе нөмір мен құпия код сәйкес емес';

  @override
  String get applicationChecking => 'Тексерілуде…';

  @override
  String get applicationShowCode => 'Құпия кодты көрсету';

  @override
  String get applicationHideCode => 'Құпия кодты жасыру';

  @override
  String get applicationRecentTitle => 'Жақында ашылған өтінімдер';

  @override
  String get applicationRecentEmpty =>
      'Осы сеанста қол жеткізген өтінімдеріңіз осында көрсетіледі.';

  @override
  String get applicationOpen => 'Өтінімді ашу';

  @override
  String get applicationCreatedAt => 'Жасалды';

  @override
  String get applicationStatus => 'Мәртебе';

  @override
  String get applicationHistory => 'Мәртебелер тарихы';

  @override
  String get applicationDocumentsTitle => 'Қажетті құжаттар';

  @override
  String get applicationDocumentsDescription =>
      'Бакалавриат, магистратура, докторантура';

  @override
  String get applicationDocumentsOpen => 'Тізімді қарау';

  @override
  String get applicationPreApprovedNotice =>
      'Алдын ала тексеруден өтті. Бұл университетке қабылдануды білдірмейді.';

  @override
  String get applicationReplaceDemo => 'Демо-тіркемені ауыстыру';

  @override
  String get applicationResubmit => 'Түзетулерді қайта жіберу';

  @override
  String get applicationDebugStatus => 'Debug: мәртебені өзгерту';

  @override
  String get statusDraft => 'Жоба';

  @override
  String get statusSubmitted => 'Жіберілді';

  @override
  String get statusUnderReview => 'Тексерілуде';

  @override
  String get statusRevisionRequired => 'Түзету қажет';

  @override
  String get statusPreApproved => 'Алдын ала мақұлданды';

  @override
  String get statusRejected => 'Қабылданбады';

  @override
  String get statusCancelled => 'Жойылды';

  @override
  String get demoProgramBachelor => 'Демо: бакалавриат бағдарламасы';

  @override
  String get demoProgramMaster => 'Демо: магистратура бағдарламасы';

  @override
  String get demoProgramDoctorate => 'Демо: докторантура бағдарламасы';

  @override
  String get applicationAddress => 'Тұрғылықты мекенжай';

  @override
  String get applicationStudyMode => 'Оқу нысаны';

  @override
  String get applicationFundingType => 'Оқу негізі';

  @override
  String get applicationFullTime => 'Күндізгі';

  @override
  String get applicationPartTime => 'Сырттай';

  @override
  String get applicationGrant => 'Грант';

  @override
  String get applicationPaid => 'Ақылы оқу';

  @override
  String get applicationPreview => 'Өтінішті алдын ала қарау';

  @override
  String get attendanceTitle => 'Қатысу';

  @override
  String get attendanceLessonStatus => 'Қатысу мәртебесі';

  @override
  String get attendanceEntryNotYet =>
      'Код және QR арқылы белгілену әлі ашылған жоқ';

  @override
  String get attendanceEntryClosed =>
      'Код және QR арқылы белгілену уақыты аяқталды';

  @override
  String get attendanceEntryOff => 'Код және QR арқылы белгілену өшірілген';

  @override
  String get attendanceEntryUnavailable =>
      'Код және QR арқылы белгілену қолжетімсіз';

  @override
  String get attendanceScanQr => 'QR сканерлеу';

  @override
  String get attendancePinLabel => 'Төрт таңбалы код';

  @override
  String get attendanceCheckin => 'Белгілену';

  @override
  String get attendanceMarked => 'Қатысу белгіленді';

  @override
  String get attendanceNotMarked => 'Белгі жоқ';

  @override
  String get attendanceCodeNotYet => 'Код енгізу әлі ашылған жоқ';

  @override
  String get attendanceCodeClosed => 'Кодпен тіркелу аяқталды';

  @override
  String get attendanceCodeOff => 'Кодпен белгілену өшірілген';

  @override
  String get attendanceUnavailable => 'Қатысуды белгілеу қолжетімсіз';

  @override
  String attendanceSeconds(int seconds) {
    return 'Өзгеріске дейін: $seconds сек.';
  }

  @override
  String get attendanceCameraPermission =>
      'Камераға қолжетімділік жоқ. Құрылғы баптауларында рұқсат беріңіз.';

  @override
  String get attendanceInvalidQr =>
      'QR осы сабаққа жатпайды немесе сенімсіз мекенжайдан алынған.';

  @override
  String get attendanceSending => 'Белгі жіберілуде…';

  @override
  String get attendancePresent => 'Қатысу сәтті белгіленді';

  @override
  String get attendanceLate => 'Кешігу белгіленді';

  @override
  String get attendanceAlready => 'Қатысу бұрын белгіленген';

  @override
  String get attendanceAlreadyTeacher => 'Қатысуды оқытушы бұрын белгілеген';

  @override
  String get attendanceCorrected => 'Қатысу мәртебесі түзетілді';

  @override
  String get attendanceBadRequest =>
      'Код немесе QR жарамсыз, не тіркелу терезесі жабық.';

  @override
  String get attendanceUnauthorized => 'Жүйеге қайта кіру қажет.';

  @override
  String get attendanceForbidden => 'Қатысуды белгілеуге рұқсат жоқ.';

  @override
  String get attendanceRateLimited => 'Әрекет тым көп. Кейін қайталаңыз.';

  @override
  String get attendanceServerError => 'Сервер уақытша қолжетімсіз.';

  @override
  String get attendanceNetworkError => 'Сервермен байланыс жоқ.';

  @override
  String get attendanceClose => 'Сканерді жабу';

  @override
  String get scheduleTitle => 'Сабақ кестесі';

  @override
  String get scheduleCurrentWeek => 'Ағымдағы апта';

  @override
  String get scheduleDetails => 'Сабақ мәліметтері';

  @override
  String get scheduleLoading => 'Кесте жүктелуде…';

  @override
  String get scheduleNoLessons => 'Сабақ жоқ';

  @override
  String get scheduleViewByDay => 'Күндер бойынша';

  @override
  String get scheduleViewWeekList => 'Тізіммен';

  @override
  String get scheduleNoLessonsWeek => 'Апта бойы сабақ жоқ';

  @override
  String get scheduleNoLessonsWeekMessage =>
      'Таңдалған оқу аптасында сабақ жоқ.';

  @override
  String get scheduleSemester => 'Семестр';

  @override
  String scheduleAcademicWeek(int week) {
    return '$week-оқу аптасы';
  }

  @override
  String scheduleLessonCount(int count) {
    return '$count сабақ';
  }

  @override
  String get scheduleInvalidWeekTitle =>
      'Аптаның бос екенін растау мүмкін болмады';

  @override
  String get scheduleInvalidWeekMessage =>
      'Кестенің кейбір күндері немесе топтары туралы деректер қате.';

  @override
  String get studentHomeTab => 'Басты бет';

  @override
  String get studentProfile => 'Профиль';

  @override
  String get studentGreeting => 'Сәлеметсіз бе';

  @override
  String get studentUpcomingLessons => 'Алдағы сабақтар';

  @override
  String get studentOpenSchedule => 'Кестені ашу';

  @override
  String get studentScheduleUnavailable => 'Кесте уақытша қолжетімсіз';

  @override
  String get studentNoUpcomingLessons => 'Алдағы сабақтар жоқ';

  @override
  String get studentLesson => 'Сабақ';

  @override
  String get studentUniversityServices => 'Университет сервистері';

  @override
  String get studentScheduleServiceSubtitle => 'Сабақтар мен оқу апталары';

  @override
  String get studentMyAttendance => 'Менің қатысуым';

  @override
  String get studentAttendanceServiceSubtitle => 'Статистика және тарих';

  @override
  String get studentPersonalInfo => 'Жеке ақпарат';

  @override
  String get studentFullName => 'Аты-жөні';

  @override
  String get studentGroup => 'Оқу тобы';

  @override
  String get studentSettings => 'Баптаулар';

  @override
  String get studentSecurity => 'Қауіпсіздік';

  @override
  String get studentServerSession => 'Серверлік авторизация';

  @override
  String get studentServerSessionDescription => 'Қосылған құрылғыларды басқару';

  @override
  String get studentLogout => 'Шығу';

  @override
  String get studentLogoutConfirm => 'Студенттік кабинеттен шығу керек пе?';

  @override
  String get profilePhotoChange => 'Фотосуретті өзгерту';

  @override
  String get profilePhotoChooseGallery => 'Галереядан таңдау';

  @override
  String get profilePhotoTakePhoto => 'Фотосурет түсіру';

  @override
  String get profilePhotoDelete => 'Фотосуретті жою';

  @override
  String get profilePhotoDeleteConfirm => 'Профиль фотосуретін жою керек пе?';

  @override
  String get profilePhotoUpdated => 'Фотосурет жаңартылды';

  @override
  String get profilePhotoDeleted => 'Фотосурет жойылды';

  @override
  String get profilePhotoUploadFailed => 'Фотосуретті жүктеу мүмкін болмады';

  @override
  String get profilePhotoRejected => 'Фотосурет қабылданбады';

  @override
  String get profilePhotoRejectionReason => 'Қабылдамау себебі';

  @override
  String get profilePhotoInvalidFile =>
      'JPEG, PNG немесе WebP кескінін таңдаңыз.';

  @override
  String get profilePhotoTooLarge => 'Фотосурет файлы тым үлкен.';

  @override
  String get profilePhotoNoAccess => 'Фотосуретті өзгертуге рұқсат жоқ.';

  @override
  String get profilePhotoTimeout =>
      'Фотосуретті тексеру тым ұзаққа созылды. Қайталап көріңіз.';

  @override
  String get profilePhotoReplacementRequired =>
      'Профиль фотосуретін ауыстыру қажет';

  @override
  String get profileEditData => 'Деректерді өзгерту';

  @override
  String get profileUsername => 'Логин';

  @override
  String get profilePhone => 'Телефон';

  @override
  String get profilePhoneEmptyHint =>
      'Нөмірді өзгертпеу үшін өрісті бос қалдырыңыз';

  @override
  String get profileUsernameTooShort =>
      'Логин кемінде төрт таңбадан тұруы керек';

  @override
  String get profileUsernameInvalid =>
      'Латын әріптерін, сандарды, нүктені, астыңғы сызықты немесе дефисті пайдаланыңыз';

  @override
  String get profilePhoneInvalid => 'Нөмірді +7XXXXXXXXXX форматында енгізіңіз';

  @override
  String get profileNoChanges => 'Өзгерістер жоқ';

  @override
  String get profileSave => 'Сақтау';

  @override
  String get profileDataUpdated => 'Профиль деректері жаңартылды';

  @override
  String get profileChangePassword => 'Құпиясөзді өзгерту';

  @override
  String get profileCurrentPassword => 'Ағымдағы құпиясөз';

  @override
  String get profileNewPassword => 'Жаңа құпиясөз';

  @override
  String get profileConfirmPassword => 'Жаңа құпиясөзді растау';

  @override
  String get profileCurrentPasswordRequired => 'Ағымдағы құпиясөзді енгізіңіз';

  @override
  String get profilePasswordTooShort =>
      'Құпиясөз кемінде алты таңбадан тұруы керек';

  @override
  String get profilePasswordsDoNotMatch => 'Құпиясөздер сәйкес келмейді';

  @override
  String get profilePasswordChanged => 'Құпиясөз өзгертілді';

  @override
  String get profileInvalidCurrentPassword => 'Ағымдағы құпиясөз қате';

  @override
  String get profileUsernameTaken => 'Бұл логин бос емес';

  @override
  String get profileSessionEnded => 'Сессия аяқталды. Қайта кіріңіз.';

  @override
  String get profileUpdateForbidden => 'Профильді өзгертуге рұқсат жоқ';

  @override
  String get profileUpdateRateLimited =>
      'Әрекет тым көп. Кейінірек қайталаңыз.';

  @override
  String get profileUpdateTimeout =>
      'Сервер уақытында жауап бермеді. Қайталап көріңіз.';

  @override
  String get profileUpdateConnection => 'UTS серверіне қосылу мүмкін емес';

  @override
  String get profileUpdateServer => 'Сервер уақытша қолжетімсіз';

  @override
  String get profileUpdateFailed => 'Профильді жаңарту мүмкін болмады';

  @override
  String get profileUpdateSavedPendingSync =>
      'Өзгеріс сақталды, бірақ профильді қазір жаңарту мүмкін болмады.';

  @override
  String get profileRetrySync => 'Жаңартуды қайталау';

  @override
  String get scheduleLessonsTab => 'Сабақтар';

  @override
  String get attendanceOverall => 'Жалпы статистика';

  @override
  String get attendanceRate => 'Қатысу';

  @override
  String get attendanceRateWithExcused => 'Себепті жағдайлармен';

  @override
  String get attendanceMarkedCount => 'Белгі';

  @override
  String get attendancePresentCount => 'Қатысты';

  @override
  String get attendanceLateCount => 'Кешікті';

  @override
  String get attendanceAbsentCount => 'Қатыспады';

  @override
  String get attendanceExcusedCount => 'Себепті босату';

  @override
  String get attendanceMadeUpCount => 'Өтелді';

  @override
  String get attendanceBySubject => 'Пәндер бойынша';

  @override
  String get attendanceHistory => 'Тарих';

  @override
  String get attendanceNoSubjectStats => 'Пәндер бойынша статистика әлі жоқ';

  @override
  String get attendanceNoHistory => 'Қатыспау тарихы бос';

  @override
  String get attendanceUnknownSubject => 'Пән атауы қолжетімсіз';

  @override
  String get attendanceReferencesPartial =>
      'Кейбір пән атаулары уақытша қолжетімсіз.';

  @override
  String get attendanceEmptyTitle => 'Статистика әлі жоқ';

  @override
  String get attendanceEmptyMessage =>
      'Белгілер қойылғаннан кейін қатысу осында көрсетіледі.';

  @override
  String get attendanceSummaryUnauthorized => 'Сессия аяқталды. Қайта кіріңіз.';

  @override
  String get attendanceSummaryForbidden =>
      'Қатысу статистикасына қолжетімділік жоқ.';

  @override
  String get attendanceSummaryInvalid => 'Сервер қате дерек қайтарды.';

  @override
  String get attendanceSummaryNetwork =>
      'Статистика жүктелмеді. Байланысты тексеріңіз.';

  @override
  String get attendanceStatusAbsent => 'Қатыспады';

  @override
  String get attendanceStatusLate => 'Кешікті';

  @override
  String get attendanceStatusExcused => 'Себепті босату';

  @override
  String get attendanceStatusPresent => 'Қатысты';

  @override
  String get attendanceStatusUnknown => 'Белгісіз мәртебе';

  @override
  String get attendanceMadeUp => 'Өтелді';

  @override
  String attendanceWeek(int week) {
    return '$week-апта';
  }

  @override
  String get studentUiRetry => 'Қайталау';

  @override
  String get studentUiCancel => 'Бас тарту';

  @override
  String get studentUiSave => 'Сақтау';

  @override
  String get studentUiClose => 'Жабу';

  @override
  String get appExitTitle => 'Қолданбаны жабу керек пе?';

  @override
  String get appExitDescription => 'Қолданбаны жапқыңыз келе ме?';

  @override
  String get studentUiEdit => 'Өзгерту';

  @override
  String get studentUiShow => 'Көрсету';

  @override
  String get studentUiHide => 'Жасыру';

  @override
  String get studentUiDelete => 'Жою';

  @override
  String get studentUiSend => 'Жіберу';

  @override
  String get studentUiUnspecified => 'Көрсетілмеген';

  @override
  String get studentUiNotSpecified => 'көрсетілмеген';

  @override
  String get studentUiNotSpecifiedMasculine => 'көрсетілмеген';

  @override
  String get studentUiNotFilled => 'толтырылмаған';

  @override
  String get studentUiNotAssigned => 'тағайындалмаған';

  @override
  String get studentUiPersonalData => 'Жеке деректер';

  @override
  String get studentUiPersonalSummary =>
      'ЖСН, туған күні, азаматтығы және т.б.';

  @override
  String get studentUiContacts => 'Байланыс деректері';

  @override
  String get studentUiContactsSummary =>
      'Телефон, пошта және қосымша байланыс деректері';

  @override
  String get studentUiIdentityDocument => 'Жеке басты куәландыратын құжат';

  @override
  String get studentUiIdentitySummary =>
      'Нөмірі, сериясы, берген орган және берілген күні';

  @override
  String get studentUiStudy => 'Оқу туралы мәліметтер';

  @override
  String get studentUiStudySummary =>
      'Бағдарлама, оқу нысаны, оқуға түскен жыл';

  @override
  String get studentUiEditUsername => 'Логинді өзгерту';

  @override
  String get studentUiUsername => 'Логин';

  @override
  String get studentUiPhone => 'Телефон';

  @override
  String get studentUiFullName => 'Аты-жөні';

  @override
  String get studentUiIin => 'ЖСН';

  @override
  String get studentUiNumber => 'нөмір';

  @override
  String get studentUiReportError => 'Қате туралы хабарлау';

  @override
  String get studentUiLatinNames =>
      'Құжаттағыдай латын әріптерімен жазылған аты-жөні';

  @override
  String get studentUiLastName => 'Тегі';

  @override
  String get studentUiFirstName => 'Аты';

  @override
  String get studentUiMiddleName => 'Әкесінің аты';

  @override
  String get studentUiLatinNameHint =>
      'Құжаттағыдай латын әріптерімен жазыңыз. Өрісті бос қалдырсаңыз, мәні жойылады.';

  @override
  String get studentUiLatinHint =>
      'Латын әріптерімен жазыңыз. Өрісті бос қалдырсаңыз, мәні жойылады.';

  @override
  String get studentUiPreviousNames => 'Бұрынғы аты-жөні';

  @override
  String get studentUiPreviousLastName => 'Бұрынғы тегі';

  @override
  String get studentUiPreviousFirstName => 'Бұрынғы аты';

  @override
  String get studentUiPreviousMiddleName => 'Бұрынғы әкесінің аты';

  @override
  String get studentUiBasic => 'Негізгі мәліметтер';

  @override
  String get studentUiBirthDate => 'Туған күні';

  @override
  String get studentUiSex => 'Жынысы';

  @override
  String get studentUiNationality => 'Ұлты';

  @override
  String get studentUiCitizenship => 'Азаматтығы';

  @override
  String get studentUiMaritalStatus => 'Отбасылық жағдайы';

  @override
  String get studentUiArrivalBirthplace => 'Келген жері және туған жері';

  @override
  String get studentUiArrivalFrom => 'Қай жерден келді';

  @override
  String get studentUiArrivalCountry => 'Келген елі';

  @override
  String get studentUiArrivalRegion => 'Келген өңірі';

  @override
  String get studentUiBirthplace => 'Туған жері';

  @override
  String get studentUiBornAbroad => 'Шетелде туған';

  @override
  String get studentUiRegistration => 'Тіркелген мекенжайы';

  @override
  String get studentUiLocality => 'Елді мекен';

  @override
  String get studentUiAddress => 'Мекенжай';

  @override
  String get studentUiLatinOnly => 'Тек латын әріптерін енгізіңіз';

  @override
  String get studentUiClearValueHint =>
      'Өрісті бос қалдырсаңыз, мәні жойылады.';

  @override
  String get studentUiNoReferenceValues => 'Анықтамалықта мәндер жоқ.';

  @override
  String get studentUiReferenceLoadFailed =>
      'Анықтамалықты жүктеу мүмкін болмады.';

  @override
  String get studentUiDocumentNumber => 'Құжат нөмірі';

  @override
  String get studentUiNumberEmptyHint => 'Өріс бос болса, нөмір көрсетілмейді.';

  @override
  String get studentUiDeleteNumber => 'Нөмірді жою';

  @override
  String get studentUiCardNotLoaded => 'Жеке деректер әлі жүктелмеді.';

  @override
  String get studentUiDocument => 'Құжат';

  @override
  String get studentUiDocumentUnavailable =>
      'Құжат қазір қолжетімсіз: серверде деректер кілті бапталмаған.';

  @override
  String get studentUiDocumentKind => 'Құжат түрі';

  @override
  String get studentUiSeries => 'Сериясы';

  @override
  String get studentUiIssueDate => 'Берілген күні';

  @override
  String get studentUiValidUntil => 'Жарамдылық мерзімі';

  @override
  String get studentUiIssuer => 'Берген орган';

  @override
  String get studentUiOtherIssuer => 'Тізімде болмаса, берген орган';

  @override
  String get studentUiPrimaryContacts => 'Негізгі байланыс деректері';

  @override
  String get studentUiEmail => 'Электрондық пошта';

  @override
  String get studentUiAdditionalEmail => 'Қосымша электрондық пошта';

  @override
  String get studentUiAdditionalPhone => 'Қосымша телефон';

  @override
  String get studentUiAdditionalPhoneHint =>
      'Мысалы, +7XXXXXXXXXX. Өрісті бос қалдырсаңыз, нөмір жойылады.';

  @override
  String get studentUiHomePhone => 'Үй телефоны';

  @override
  String get studentUiResidence => 'Тұрғылықты жері';

  @override
  String get studentUiSocialNetworks => 'Әлеуметтік желілер';

  @override
  String get studentUiSocialHint =>
      'Пайдаланушы аты немесе сілтеме. Өрісті бос қалдырсаңыз, мәні жойылады.';

  @override
  String get studentUiContactPersons => 'Қосымша байланыс тұлғалары';

  @override
  String get studentUiNoContactPersons => 'Байланыс тұлғалары әлі қосылмаған';

  @override
  String get studentUiContactLimit => '8 байланыс тұлғасы қосылған.';

  @override
  String get studentUiAddContactPerson => 'Байланыс тұлғасын қосу';

  @override
  String get studentUiGrant => 'Білім беру гранты';

  @override
  String get studentUiPaid => 'Ақылы оқу';

  @override
  String get studentUiProgram => 'Білім беру бағдарламасы';

  @override
  String get studentUiProgramCode => 'Бағдарлама коды';

  @override
  String get studentUiProgramGroup => 'Білім беру бағдарламаларының тобы';

  @override
  String get studentUiDegree => 'Академиялық дәреже';

  @override
  String get studentUiGroup => 'Тобы';

  @override
  String get studentUiCourseYear => 'Курс';

  @override
  String get studentUiLanguageOfInstruction => 'Оқыту тілі';

  @override
  String get studentUiStudyMode => 'Оқу нысаны';

  @override
  String get studentUiFunding => 'Қаржыландыру түрі';

  @override
  String get studentUiAdmissionDate => 'Оқуға түскен күні';

  @override
  String get studentUiAdmissionYear => 'Оқуға түскен оқу жылы';

  @override
  String get studentUiDormitory => 'Жатақхана';

  @override
  String get studentUiEditDormitory => 'Жатақхана қажеттілігін көрсету';

  @override
  String get studentUiCardLoadFailed =>
      'Жеке деректерді жүктеу мүмкін болмады.';

  @override
  String get studentUiYourNotes => 'Сіздің өтініштеріңіз';

  @override
  String get studentUiWaitingReply => 'Оқу бөлімінің жауабы күтілуде';

  @override
  String get studentUiClosedNoReply => 'Жауапсыз жабылды';

  @override
  String get studentUiRevealFailed => 'Мәнді көрсету мүмкін болмады.';

  @override
  String get studentUiDescribeError => 'Қатені сипаттаңыз: кемінде 5 таңба.';

  @override
  String get studentUiMaxNoteLength => '1000 таңбадан асырмаңыз.';

  @override
  String get studentUiNoteSent => 'Өтініш оқу бөліміне жіберілді.';

  @override
  String get studentUiNoteHint =>
      'Қай өрісте қате бар екенін сипаттаңыз. Өтініш оқу бөліміне жіберіледі.';

  @override
  String get studentUiNoteExample => 'Мысалы: туған күні немесе тегі қате';

  @override
  String get studentUiDormitoryQuestion => 'Сізге жатақханадан орын қажет пе?';

  @override
  String get studentUiNeeded => 'Қажет';

  @override
  String get studentUiNotNeeded => 'Қажет емес';

  @override
  String get studentUiUsernameHint =>
      'Кемінде 4 таңба: латын әріптері, цифрлар, нүкте, _ немесе -';

  @override
  String get studentUiUsernameShort => 'Кемінде 4 таңба енгізіңіз';

  @override
  String get studentUiUsernameInvalid =>
      'Тек латын әріптері, цифрлар және . _ -';

  @override
  String get studentUiUsernameTaken => 'Бұл логин қолданыста';

  @override
  String get studentUiTimeout => 'Сервер уақытында жауап бермеді';

  @override
  String get studentUiConnection => 'Сервермен байланыс жоқ';

  @override
  String get studentUiSaveUsernameFailed => 'Логинді сақтау мүмкін болмады';

  @override
  String get studentUiInvalidEmail => 'Электрондық пошта мекенжайы қате';

  @override
  String get studentUiContactChanged =>
      'Бұл байланыс тұлғасының деректері өзгертілген. Тізімді қайта ашыңыз.';

  @override
  String get studentUiEditPhone => 'Телефон нөмірін өзгерту';

  @override
  String get studentUiPhoneFormat => 'Пішімі: +7XXXXXXXXXX';

  @override
  String get studentUiPhoneNumber => 'Телефон нөмірі';

  @override
  String get studentUiEnterPhone => 'Нөмірді +7XXXXXXXXXX пішімінде енгізіңіз';

  @override
  String get studentUiInvalidPhone => 'Телефон нөмірі қате';

  @override
  String get studentUiSavePhoneFailed =>
      'Телефон нөмірін сақтау мүмкін болмады';

  @override
  String get studentUiEnterFullName => 'Аты-жөнін енгізіңіз';

  @override
  String get studentUiContactPerson => 'Байланыс тұлғасы';

  @override
  String get studentUiNewContactPerson => 'Жаңа байланыс тұлғасы';

  @override
  String get studentUiContactPersonHint =>
      'Туыстық қатынасын, аты-жөнін және байланыс деректерін көрсетіңіз. Басқа байланыс тұлғалары өзгермейді.';

  @override
  String get studentUiRelationship => 'Туыстық қатынасы';

  @override
  String get studentUiContactMethod => 'Телефон немесе басқа байланыс тәсілі';

  @override
  String get studentUiOptionalChoiceHint =>
      'Мәнді жою үшін «Көрсетілмеген» тармағын таңдауға болады.';

  @override
  String get studentUiDateClearHint => 'Күнді жоюға болады: өріс бос қалады.';

  @override
  String get studentUiChooseDate => 'Күнді таңдау';

  @override
  String get studentUiRemoveDate => 'Күнді жою';

  @override
  String get studentUiIinLength => 'ЖСН 12 цифрдан тұрады';

  @override
  String get studentUiIinEmptyHint =>
      '12 цифр. Өріс бос болса, ЖСН көрсетілмейді.';

  @override
  String get studentUiDeleteIin => 'ЖСН-ді жою';

  @override
  String get studentUiLocal => 'Жергілікті (осы қаладан)';

  @override
  String get studentUiCame => 'Басқа қаладан келген';

  @override
  String get studentUiYesAbroad => 'Иә, шетелде';

  @override
  String get studentUiNo => 'Жоқ';

  @override
  String get studentUiPersonalUnavailable =>
      'Жеке деректер қазір қолжетімсіз: серверде деректер кілті бапталмаған. Мәндер көрсетілмейді.';

  @override
  String get studentUiPersonalVerified =>
      'Оқу бөлімі бұл деректерді растады. Оларды өз бетіңізше өзгерту мүмкін емес. Қате туралы төмендегі батырма арқылы хабарлауға болады.';

  @override
  String get studentUiPersonalLocked =>
      'Жеке деректерді қазір өзгерту мүмкін емес.';

  @override
  String get studentUiPersonalWaiting =>
      'Міндетті өрістер толтырылған. Деректер оқу бөлімінің растауын күтуде. Тексерілгенге дейін әр өрісті бөлек түзетуге болады.';

  @override
  String get studentUiPersonalIntro =>
      'Әр өрісті жеке терезеде толтырыңыз. Латын әріптерімен жазылған тегі мен аты, ЖСН, туған күні, жынысы, ұлты және азаматтығы көрсетілгеннен кейін деректер оқу бөліміне растауға жіберіледі.';

  @override
  String get studentUiMale => 'Ер';

  @override
  String get studentUiFemale => 'Әйел';

  @override
  String get studentUiSingle => 'Некеде тұрмаған';

  @override
  String get studentUiMarried => 'Некеде тұрған';

  @override
  String get studentUiDivorced => 'Ажырасқан';

  @override
  String get studentUiWidowed => 'Жесір';

  @override
  String get studentUiIdentityCard => 'Жеке куәлік';

  @override
  String get studentUiPassport => 'Паспорт';

  @override
  String get studentUiResidencePermit => 'Тұруға ықтиярхат';

  @override
  String get studentUiBirthCertificate => 'Туу туралы куәлік';

  @override
  String get studentUiOtherDocument => 'Басқа құжат';

  @override
  String get studentUiMother => 'Анасы';

  @override
  String get studentUiFather => 'Әкесі';

  @override
  String get studentUiGuardian => 'Қамқоршысы';

  @override
  String get studentUiSpouse => 'Жұбайы';

  @override
  String get studentUiRelative => 'Туысы';

  @override
  String get studentUiOther => 'Басқа';

  @override
  String get studentUiPlaceProvided => 'Орын берілген';

  @override
  String get studentUiKazakh => 'Қазақ тілі';

  @override
  String get studentUiRussian => 'Орыс тілі';

  @override
  String get studentUiEnglish => 'Ағылшын тілі';

  @override
  String get studentUiEmptyRecord => 'Толтырылмаған';

  @override
  String get studentUiIncompleteRecord => 'Ішінара толтырылған';

  @override
  String get studentUiWaitingRecord => 'Оқу бөлімінің растауын күтуде';

  @override
  String get studentUiVerifiedRecord => 'Оқу бөлімі тексерген';

  @override
  String get studentUiSyllabusModule => 'ПОӘК';

  @override
  String get studentUiSyllabiSubtitle => 'Пәндердің силлабустары';

  @override
  String get studentUiSyllabiLoadFailed =>
      'Силлабустарды жүктеу мүмкін болмады';

  @override
  String get studentUiNoSyllabi => 'Силлабустар табылмады';

  @override
  String get studentUiSubject => 'Пән';

  @override
  String get studentUiSyllabusNotCreated =>
      'Бұл пәннің силлабусы әлі жасалмаған';

  @override
  String get studentUiChooseEnrollment => 'Қабылдану түрін таңдаңыз';

  @override
  String get studentUiGeneralInfo => 'Жалпы мәліметтер';

  @override
  String get studentUiCurriculumExtract => 'Оқу жоспарынан үзінді';

  @override
  String get studentUiTeachers => 'Оқытушылар';

  @override
  String get studentUiTeacher => 'Оқытушы';

  @override
  String get studentUiSyllabusAuthor => 'Силлабус авторы';

  @override
  String get studentUiLearningOutcomes => 'Оқыту нәтижелері';

  @override
  String get studentUiLearningOutcome => 'Оқыту нәтижесі';

  @override
  String get studentUiAssessment => 'Бағалау';

  @override
  String get studentUiLiterature => 'Әдебиеттер';

  @override
  String get studentUiExtraInfo => 'Қосымша мәліметтер';

  @override
  String get studentUiTopicPlan => 'Тақырыптық жоспар';

  @override
  String get studentUiSyllabusHeading => 'СИЛЛАБУС';

  @override
  String get studentUiCredits => 'Кредиттер';

  @override
  String get studentUiDeliveryFormat => 'Оқыту форматы';

  @override
  String get studentUiStatus => 'Мәртебесі';

  @override
  String get studentUiVersion => 'Нұсқасы';

  @override
  String get studentUiPrerequisites => 'Пререквизиттер';

  @override
  String get studentUiPostrequisites => 'Постреквизиттер';

  @override
  String get studentUiCourseAim => 'Пәннің мақсаты мен міндеттері';

  @override
  String get studentUiCourseDescription => 'Пәннің сипаттамасы';

  @override
  String get studentUiCompetencies => 'Құзыреттер';

  @override
  String get studentUiAssessmentMethods => 'Бағалау әдістері';

  @override
  String get studentUiResearchTasks => 'Зерттеу дағдыларын дамыту тапсырмалары';

  @override
  String get studentUiTeachingApproaches => 'Оқыту әдістері мен тәсілдері';

  @override
  String get studentUiSpecialNeeds =>
      'Ерекше қажеттіліктері бар білім алушыларды қолдау';

  @override
  String get studentUiCoursePolicy => 'Курс саясаты';

  @override
  String get studentUiExtract => 'Үзінді';

  @override
  String get studentUiLectures => 'Дәрістер';

  @override
  String get studentUiPractice => 'Практикалық сабақтар';

  @override
  String get studentUiLabs => 'Зертханалық сабақтар';

  @override
  String get studentUiLabAbbreviation => 'Зерт.';

  @override
  String get studentUiIndependentWithTeacher => 'ОБӨЖ';

  @override
  String get studentUiIndependentStudy => 'БӨЖ';

  @override
  String get studentUiHourLectures => 'Дәріс';

  @override
  String get studentUiHourPractice => 'Практика';

  @override
  String get studentUiHourLabs => 'Зерт.';

  @override
  String get studentUiHourSrop => 'ОБӨЖ';

  @override
  String get studentUiHourSro => 'БӨЖ';

  @override
  String get studentUiTotalHours => 'Жалпы сағат саны';

  @override
  String get studentUiMaxPoints => 'Ең жоғары балл';

  @override
  String get studentUiPracticalClasses => 'Практикалық сабақтар';

  @override
  String get studentUiLaboratoryClasses => 'Зертханалық сабақтар';

  @override
  String get studentUiIndependentWork => 'Білім алушының өзіндік жұмысы (БӨЖ)';

  @override
  String get studentUiTeacherGuidedWork =>
      'Оқытушының басшылығымен өзіндік жұмыс (ОБӨЖ)';

  @override
  String get studentUiOtherClasses => 'Басқа сабақтар';

  @override
  String get studentUiTeachingMethod => 'Оқыту әдісі';

  @override
  String get studentUiDeadline => 'Мерзімі';

  @override
  String get studentUiSubmissionFormat => 'Тапсыру нысаны';

  @override
  String get studentUiHours => 'Сағаттар';

  @override
  String get studentUiUntitledTopic => 'Атауы көрсетілмеген тақырып';

  @override
  String get studentUiResource => 'Ресурс';

  @override
  String get studentUiTopicMaterial => 'Тақырып материалы';

  @override
  String get studentUiOpenMaterial => 'Материалды ашу';

  @override
  String get studentUiLinkFailed => 'Сілтемені ашу мүмкін болмады';

  @override
  String get studentUiSyllabusExpired =>
      'Сессия аяқталды. Қолданбаға қайта кіріңіз.';

  @override
  String get studentUiSyllabusForbidden => 'Бұл силлабусқа қолжетімділік жоқ.';

  @override
  String get studentUiSyllabusNotFound =>
      'Силлабус табылмады. Ол жойылған немесе көшірілген болуы мүмкін.';

  @override
  String get studentUiServerUnavailable =>
      'Сервер уақытша қолжетімсіз. Кейін қайталап көріңіз.';

  @override
  String get studentUiRequestRejected => 'Сервер сұрауды орындай алмады.';

  @override
  String get studentUiNoInternet =>
      'Сервермен байланыс жоқ. Интернет қосылымын тексеріңіз.';

  @override
  String get studentUiRequestTimeout =>
      'Сервер уақытында жауап бермеді. Қайталап көріңіз.';

  @override
  String get studentUiRequestCancelled => 'Сұрау тоқтатылды. Қайталап көріңіз.';

  @override
  String get studentUiInvalidResponse => 'Сервер қате деректер қайтарды.';

  @override
  String get studentUiSyllabusLoadFailed => 'Силлабусты жүктеу мүмкін болмады.';

  @override
  String get studentUiSectionEmpty => 'Бұл бөлімде әзірге деректер жоқ';

  @override
  String get studentUiInPerson => 'Күндізгі';

  @override
  String get studentUiRemote => 'Қашықтан';

  @override
  String get studentUiBlended => 'Аралас';

  @override
  String get studentUiDraft => 'Жоба';

  @override
  String get studentUiUnderReview => 'Тексерілуде';

  @override
  String get studentUiApproved => 'Бекітілген';

  @override
  String get studentUiReturned => 'Қайтарылған';

  @override
  String get studentUiArchived => 'Мұрағатта';

  @override
  String get studentUiRequiredReading => 'Негізгі әдебиеттер';

  @override
  String get studentUiFurtherReading => 'Қосымша әдебиеттер';

  @override
  String get studentUiElectronicResource => 'Электрондық ресурс';

  @override
  String get studentUiStudyMaterial => 'Оқу материалы';

  @override
  String get studentUiLessonMaterial => 'Сабақ материалы';

  @override
  String get studentUiDemoMaterial => 'ДЕМО МАТЕРИАЛ';

  @override
  String get studentUiAboutMaterial => 'Материал туралы';

  @override
  String get studentUiDemoMaterialDescription =>
      'Бұл — оқу материалын рәсімдеу үлгісі. Мұнда конспект, оқытушы материалдары және силлабус сілтемелері көрсетіледі. Қазір демонстрациялық мәтін берілген.';

  @override
  String get studentUiLessonGoals => 'Сабақтың мақсаттары';

  @override
  String get studentUiGoalConcepts =>
      'Тақырыптың негізгі ұғымдары мен терминдерін түсіну.';

  @override
  String get studentUiGoalPractice =>
      'Теорияның оқу және практикалық жұмыста қолданылуын қарастыру.';

  @override
  String get studentUiGoalDiscussion =>
      'Талқылауға және бақылау сұрақтарына дайындалу.';

  @override
  String get studentUiNotes => 'Конспект';

  @override
  String get studentUiKeyIdea => 'Негізгі идея';

  @override
  String get studentUiMaterialGuideTitle => 'Материалмен жұмыс істеу тәртібі';

  @override
  String get studentUiMaterialGuide =>
      'Қысқаша конспектіні оқып, бейтаныс терминдерді жазып алыңыз және төмендегі сұрақтарға жауап беріңіз. Сабақта мысалдарды оқытушымен талқылап, түсініксіз тұстарын нақтылаңыз.';

  @override
  String get studentUiFromSyllabus => 'Силлабустан';

  @override
  String get studentUiCheckYourself => 'Өзіңізді тексеріңіз';

  @override
  String get studentUiQuestionConcepts =>
      'Осы тақырыптағы негізгі ұғымдар қандай?';

  @override
  String get studentUiQuestionExample =>
      'Тақырыптың идеясын өз мысалыңызбен қалай түсіндіруге болады?';

  @override
  String get studentUiQuestionFurther =>
      'Қандай сұрақтарды қосымша зерделеу қажет?';

  @override
  String get studentUiAssignment => 'Тапсырма';

  @override
  String get studentUiDemoAssignment =>
      'Тақырыптың қысқаша жоспарын құрып, негізгі үш қорытындыны жазыңыз. Сабақта талқылау үшін бір мысал дайындаңыз.';

  @override
  String get studentUiCurriculum => 'Жеке оқу жоспары';

  @override
  String get studentUiCurriculumShort => 'ЖОЖ';

  @override
  String get studentUiCurriculumLoadFailed =>
      'Жеке оқу жоспарын жүктеу мүмкін болмады';

  @override
  String get studentUiCurriculumEmpty => 'Жеке оқу жоспарында пәндер жоқ';

  @override
  String get studentUiSemesterEmpty => 'Пәндер жоқ';

  @override
  String get studentUiSemesterUnspecified => 'Семестр көрсетілмеген';

  @override
  String get studentUiCurrentSemester => 'Ағымдағы семестр';

  @override
  String get studentUiSyllabusNotApproved =>
      'Бұл пәннің силлабусы әлі бекітілмеген';

  @override
  String get studentUiChooseSyllabus => 'Силлабусты таңдаңыз';

  @override
  String get studentUiOpenCurriculumSyllabus => 'Силлабусты ашу';

  @override
  String get studentUiNavigation => 'Негізгі навигация';

  @override
  String get studentUiStudentEntry => 'Жеке кабинетке кіру';

  @override
  String get studentUiLessonTypeUnknown => 'Сабақ түрі көрсетілмеген';

  @override
  String get studentUiLecture => 'Дәріс';

  @override
  String get studentUiLaboratory => 'Зертханалық сабақ';

  @override
  String get studentUiSeminar => 'Семинар';

  @override
  String get studentUiTorchOff => 'Шамды өшіру';

  @override
  String get studentUiTorchOn => 'Шамды қосу';

  @override
  String get studentUiPointCamera =>
      'Камераны жақтау ішіндегі QR-кодқа бағыттаңыз';

  @override
  String get studentUiReferencesPartial => 'Кейбір атаулар уақытша қолжетімсіз';

  @override
  String get studentUiWeekDatesMissing => 'Апта күндері қолжетімсіз';

  @override
  String get studentUiIncompleteGrid =>
      'Сервер толық емес күнтізбелік тор қайтарды.';

  @override
  String get studentUiEmptyDayUnconfirmed =>
      'Бұл күні сабақ жоқ екенін растау мүмкін болмады';

  @override
  String get studentUiInvalidScheduleData =>
      'Кестенің бір бөлігінде күндер немесе топтар туралы деректер қате.';

  @override
  String get studentUiDayFree => 'Таңдалған күні сабақ жоқ.';

  @override
  String get studentUiScheduleForbidden => 'Сабақ кестесіне қолжетімділік жоқ';

  @override
  String get studentUiWeekUnavailable => 'Оқу аптасы қолжетімсіз';

  @override
  String get studentUiScheduleLoadFailed =>
      'Сабақ кестесін жүктеу мүмкін болмады';

  @override
  String get studentUiScheduleHttpForbidden =>
      'Сервер қолжетімділікті шектеді (403).';

  @override
  String get studentUiScheduleHttpInvalid =>
      'Сервер сұрау параметрлерін қабылдамады (400).';

  @override
  String get studentUiCheckConnectionRetry =>
      'Қосылымды тексеріп, қайталап көріңіз.';

  @override
  String get studentUiLessonCancelled => 'Күші жойылған';

  @override
  String get studentUiLessonMoved => 'Уақыты ауыстырылған';

  @override
  String get studentUiSubjectLoading => 'Пән атауы жүктелуде…';

  @override
  String get studentUiSubjectReferencesUnavailable =>
      'Пәндер анықтамалығы қолжетімсіз';

  @override
  String get studentUiSubjectNameMissing => 'Пән атауы табылмады';

  @override
  String get studentUiRoomUnassigned => 'Аудитория тағайындалмаған';

  @override
  String get studentUiRoomLoading => 'Аудитория деректері жүктелуде…';

  @override
  String get studentUiRoomReferencesUnavailable =>
      'Аудиториялар анықтамалығы қолжетімсіз';

  @override
  String get studentUiRoomMissing => 'Аудитория нөмірі табылмады';

  @override
  String get studentUiTeacherUnassigned => 'Оқытушы тағайындалмаған';

  @override
  String get studentUiTeacherLoading => 'Оқытушы деректері жүктелуде…';

  @override
  String get studentUiTeacherReferencesUnavailable =>
      'Оқытушылар анықтамалығы қолжетімсіз';

  @override
  String get studentUiTeacherMissing => 'Оқытушының аты-жөні табылмады';

  @override
  String get studentUiGroupLoading => 'Топ атауы жүктелуде…';

  @override
  String get studentUiGroupReferencesUnavailable =>
      'Топтар анықтамалығы қолжетімсіз';

  @override
  String get studentUiGroupMissing => 'Топ атауы табылмады';

  @override
  String get studentUiStudyGroup => 'Оқу тобы';

  @override
  String get studentUiAllSubgroups => ' · Барлық белсенді кіші топтар';

  @override
  String get studentUiSubgroup => ' · Кіші топ';

  @override
  String get studentUiDateTime => 'Күні мен уақыты';

  @override
  String get studentUiRoom => 'Аудитория';

  @override
  String get studentUiStudyGroups => 'Оқу топтары';

  @override
  String get studentUiGroupsUnspecified => 'Топтар көрсетілмеген';

  @override
  String get studentUiSyllabusSearching => 'Пәннің силлабусы ізделуде…';

  @override
  String get studentUiMaterialsLoadFailed => 'ПОӘКн жүктеу мүмкін болмады';

  @override
  String get studentUiSubjectSyllabusMissing =>
      'Бұл пәннің силлабусы табылмады';

  @override
  String get studentUiMultipleSyllabi =>
      'Бірнеше нұсқа бар. Қабылдану түрін таңдаңыз';

  @override
  String get studentUiOpenSubjectSyllabus => 'Пәннің силлабусын ашу';

  @override
  String get studentUiLoginInvalidRequest =>
      'Енгізілген деректерді тексеріңіз.';

  @override
  String get studentUiLoginInvalidCredentials => 'Логин немесе құпиясөз қате.';

  @override
  String get studentUiLoginForbidden => 'Кіруге құқық жеткіліксіз.';

  @override
  String get studentUiLoginUnavailable => 'Жүйеге кіру сервисі қолжетімсіз.';

  @override
  String get studentUiLoginRateLimited =>
      'Әрекет саны тым көп. Біраз уақыттан кейін қайта кіріп көріңіз.';

  @override
  String get studentUiLoginServer =>
      'Сервер уақытша қолжетімсіз. Кейін қайталап көріңіз.';

  @override
  String get studentUiLoginTimeout =>
      'Сервер уақытында жауап бермеді. Желі қосылымын тексеріңіз.';

  @override
  String get studentUiLoginConnection => 'UTS серверімен байланыс жоқ.';

  @override
  String get studentUiLoginTls => 'Қорғалған қосылым орнатылмады.';

  @override
  String get studentUiLoginInvalidResponse =>
      'Сервер қолдау көрсетілмейтін жауап қайтарды.';

  @override
  String get studentUiLoginStudentOnly =>
      'Бұл бөлім тек студенттердің есептік жазбаларына қолжетімді.';

  @override
  String get studentUiLoginFailed =>
      'Жүйеге кіру мүмкін болмады. Қайталап көріңіз.';

  @override
  String get studentUiLoginTitle => 'UTS жүйесіне кіру';

  @override
  String get studentUiStudentAccount => 'Студенттің жеке кабинеті';

  @override
  String get studentUiLoginDescription =>
      'Қолданыстағы UTS есептік жазбасын пайдаланыңыз.';

  @override
  String get studentUiEnterUsername => 'Логинді енгізіңіз';

  @override
  String get studentUiPassword => 'Құпиясөз';

  @override
  String get studentUiShowPassword => 'Құпиясөзді көрсету';

  @override
  String get studentUiHidePassword => 'Құпиясөзді жасыру';

  @override
  String get studentUiEnterPassword => 'Құпиясөзді енгізіңіз';

  @override
  String get studentUiSignIn => 'Кіру';

  @override
  String get studentUiRetrySessionCheck => 'Сессияны қайта тексеру';

  @override
  String get studentUiLatinLastName => 'латын әріптерімен тегі';

  @override
  String get studentUiLatinFirstName => 'латын әріптерімен аты';

  @override
  String get studentUiLatinMiddleName => 'латын әріптерімен әкесінің аты';

  @override
  String get studentUiPreviousLastNameField => 'бұрынғы тегі';

  @override
  String get studentUiPreviousFirstNameField => 'бұрынғы аты';

  @override
  String get studentUiPreviousMiddleNameField => 'бұрынғы әкесінің аты';

  @override
  String get studentUiBirthDateField => 'туған күні';

  @override
  String get studentUiSexField => 'жынысы';

  @override
  String get studentUiNationalityField => 'ұлты';

  @override
  String get studentUiCitizenshipField => 'азаматтығы';

  @override
  String get studentUiMaritalStatusField => 'отбасылық жағдайы';

  @override
  String get studentUiArrivalCountryField => 'келген елі';

  @override
  String get studentUiArrivalRegionField => 'келген өңірі';

  @override
  String get studentUiBirthplaceField => 'туған жері';

  @override
  String get studentUiRegisteredLocality => 'тіркелген елді мекені';

  @override
  String get studentUiRegisteredAddress => 'тіркелген мекенжайы';

  @override
  String get studentUiDocumentKindField => 'құжат түрі';

  @override
  String get studentUiDocumentNumberField => 'құжат нөмірі';

  @override
  String get studentUiSeriesField => 'сериясы';

  @override
  String get studentUiIssueDateField => 'берілген күні';

  @override
  String get studentUiValidityField => 'жарамдылық мерзімі';

  @override
  String get studentUiIssuerField => 'берген орган';

  @override
  String get studentUiEmailField => 'электрондық пошта';

  @override
  String get studentUiOtherEmailField => 'қосымша электрондық пошта';

  @override
  String get studentUiOtherPhoneField => 'қосымша телефон';

  @override
  String get studentUiHomePhoneField => 'үй телефоны';

  @override
  String get studentUiResidentialLocality => 'тұратын елді мекені';

  @override
  String get studentUiResidentialAddress => 'тұрғылықты мекенжайы';

  @override
  String get studentUiContactPersonsField => 'байланыс тұлғалары';

  @override
  String get studentUiDormitoryField => 'жатақхана';

  @override
  String studentUiApprovalMissing(String intro, String fields) {
    return '$intro Қазір жетіспейтін деректер: $fields.';
  }

  @override
  String studentUiExistingNumber(String value) {
    return 'Қазір $value көрсетілген. Бос өріс оны өзгертпейді.';
  }

  @override
  String studentUiGrantType(String value) {
    return 'Грант: $value';
  }

  @override
  String studentUiVerifiedOn(String date) {
    return '$date күні расталған';
  }

  @override
  String studentUiReply(String text) {
    return 'Жауап: $text';
  }

  @override
  String studentUiMaxContacts(int count) {
    return 'Байланыс тұлғаларының саны $count адамнан аспауы тиіс.';
  }

  @override
  String get studentUiInvalidIin =>
      'ЖСН қате. Енгізілген цифрларды тексеріңіз.';

  @override
  String get studentUiIinMismatch =>
      'ЖСН туған күніне немесе жынысына сәйкес келмейді. Осы деректерді тексеріңіз.';

  @override
  String get studentUiIinTaken =>
      'Бұл ЖСН басқа тексерілген жеке жазбада көрсетілген.';

  @override
  String get studentUiCheckFields =>
      'Өрістердің дұрыс толтырылғанын тексеріңіз.';

  @override
  String get studentUiTooManyNotes =>
      'Үш өтініш жіберілген. Оқу бөлімінің жауабын күтіңіз.';

  @override
  String get studentUiActionForbidden =>
      'Бұл әрекетті орындауға құқық жеткіліксіз.';

  @override
  String get studentUiSaveFailed => 'Сақтау мүмкін болмады. Қайталап көріңіз.';

  @override
  String studentUiInvalidFields(String fields) {
    return 'Өрістерді тексеріңіз: $fields.';
  }

  @override
  String studentUiCreditCount(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString кредит';
  }

  @override
  String studentUiSectionCount(int count) {
    return '$count бөлім';
  }

  @override
  String studentUiDisciplineCount(int count) {
    return '$count пән';
  }

  @override
  String studentUiSemesterNumber(String number) {
    return '$number-семестр';
  }

  @override
  String studentUiCreditValue(String value) {
    return 'Кредиттер: $value';
  }

  @override
  String get studentUiWeekLoadFailed =>
      'Аптаны жүктеу мүмкін болмады. Қосылымды тексеріңіз.';

  @override
  String studentUiWeekHttpFailed(int status) {
    return 'Аптаны жүктеу мүмкін болмады (HTTP $status)';
  }

  @override
  String studentUiSemesterHeader(String value) {
    return 'Семестрлер: $value';
  }

  @override
  String studentUiVersionValue(String value) {
    return '$value нұсқасы';
  }

  @override
  String studentUiYearNumber(String value) {
    return '$value-курс';
  }

  @override
  String studentUiAssessmentForm(String value) {
    return 'Бақылау нысаны: $value';
  }

  @override
  String studentUiWeekRange(String from, String to) {
    return '$from–$to-апталар';
  }

  @override
  String studentUiWeekNumber(String value) {
    return '$value-апта';
  }

  @override
  String studentUiHourValue(String value) {
    return '$value сағ.';
  }

  @override
  String studentUiSemesterCredits(String semester, String credits) {
    return '$semester · $credits';
  }

  @override
  String studentUiVariant(String number) {
    return '$number-нұсқа';
  }

  @override
  String studentUiTopicOverview(String title) {
    return '«$title» тақырыбы негізгі анықтамалар, мысалдар және жұмыс реті арқылы қарастырылады. Алдымен ұғымдарды зерделеп, тәсілдерді салыстырыңыз және өз қорытындыңызды тұжырымдаңыз.';
  }

  @override
  String studentUiDeadlineValue(String value) {
    return 'Мерзімі: $value';
  }

  @override
  String studentUiSyllabusNumber(String number) {
    return '$number-силлабус';
  }

  @override
  String get studentUiToday => 'Бүгін';

  @override
  String get studentUiTomorrow => 'Ертең';

  @override
  String studentUiLessonSlot(String number) {
    return '$number-сабақ';
  }

  @override
  String get studentUiCurriculumSubtitle => 'Пәндер мен сағаттар';

  @override
  String get acTitle => 'Академиялық күнтізбе';

  @override
  String get acSubtitle => 'Кезеңдер мен маңызды күндер';

  @override
  String get acToday => 'Бүгін';

  @override
  String acStartsIn(String days) {
    return 'Басталуына $days қалды';
  }

  @override
  String get acMonth => 'Ай';

  @override
  String get acYear => 'Жыл';

  @override
  String get acList => 'Тізім';

  @override
  String get acCalendar => 'Күнтізбе';

  @override
  String get acNoYears => 'Оқу жылдары қолжетімсіз';

  @override
  String acUnnamedYear(String number) {
    return 'Жыл атауы қолжетімсіз ($number)';
  }

  @override
  String get acEmpty => 'Жарияланған күнтізбеде кезеңдер әлі жоқ';

  @override
  String get acNoEvents => 'Бұл күні кезеңдер мен ерекшеліктер жоқ';

  @override
  String get acNoCurrent => 'Ағымдағы және алдағы кезеңдер жоқ';

  @override
  String get acCurrent => 'Қазір';

  @override
  String get acUpcoming => 'Алдағы';

  @override
  String get acPast => 'Аяқталған';

  @override
  String acDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count күн',
    );
    return '$_temp0';
  }

  @override
  String acRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Аяқталуына $count күн қалды',
    );
    return '$_temp0';
  }

  @override
  String acWeek(String number) {
    return 'Оқу аптасы: $number';
  }

  @override
  String acSemester(String number) {
    return '$number-семестр';
  }

  @override
  String get acNoTerm => 'Семестрсіз';

  @override
  String get acAllTypes => 'Барлық түрлер';

  @override
  String get acAllTerms => 'Барлық семестрлер';

  @override
  String acUnknownType(String id) {
    return 'Белгісіз түр ($id)';
  }

  @override
  String get acInactive => 'Белсенді емес';

  @override
  String get acExceptions => 'Ерекшеліктер';

  @override
  String get acException => 'Оқу күнтізбесіндегі ерекшелік';

  @override
  String acVersion(String number) {
    return '$number-нұсқа';
  }

  @override
  String get acTypesError =>
      'Кезең түрлерінің анықтамалығын жүктеу мүмкін болмады';

  @override
  String get acInvalidRequest => 'Таңдалған оқу жылын сұрату мүмкін болмады';

  @override
  String get acUnauthorized => 'Сессия аяқталды. Қайта кіріңіз';

  @override
  String get acUnavailable => 'Күнтізбе мобильді қолданбаға қолжетімсіз';

  @override
  String get acUnassigned =>
      'Бұл оқу жылына жарияланған күнтізбе тағайындалмаған';

  @override
  String get acGroup =>
      'Оқу тобын анықтау мүмкін болмады. Университетке хабарласыңыз';

  @override
  String get acRateLimit => 'Сұраулар тым көп. Кейінірек қайталаңыз';

  @override
  String get acServer => 'Сервердің уақытша қатесі. Кейінірек қайталаңыз';

  @override
  String get acOffline => 'Интернет байланысы жоқ';

  @override
  String get acTimeout => 'Сервер уақытында жауап бермеді';

  @override
  String get acMalformed => 'Сервер күнтізбенің жарамсыз деректерін қайтарды';

  @override
  String get acError => 'Күнтізбені жүктеу мүмкін болмады';

  @override
  String get acWarningMismatch => 'Кезең мен семестр күндері сәйкес келмейді';

  @override
  String get acWarningInvalid =>
      'Семестрлердің бірінің оқу апталары қолжетімсіз';

  @override
  String get acWarningCoverage => 'Оқу апталары бүкіл семестрді қамтымайды';

  @override
  String get acPreviousMonth => 'Алдыңғы ай';

  @override
  String get acNextMonth => 'Келесі ай';

  @override
  String get acNoMatches => 'Таңдалған сүзгілерге сәйкес кезеңдер жоқ';

  @override
  String get acLoading => 'Күнтізбе жүктелуде';

  @override
  String get acLegend => 'Кезең түрлері';

  @override
  String get acTypeFilter => 'Кезең түрі';

  @override
  String get acTermFilter => 'Семестр';

  @override
  String get contactsPlacesTitle => 'Біздің ғимараттар';

  @override
  String get contactsPhonesTitle => 'Университет телефондары';

  @override
  String get contactsCall => 'Қоңырау шалу';

  @override
  String get contactsOpenMap => 'Картадан ашу';

  @override
  String get contactsOpenFailed => 'Қолданбаны ашу мүмкін болмады';

  @override
  String get catalogShowFilters => 'Сүзгілерді көрсету';

  @override
  String get catalogHideFilters => 'Сүзгілерді жасыру';

  @override
  String get scheduleSettingsTitle => 'Сабақ кестесінің баптаулары';

  @override
  String get schedulePreviousWeek => 'Алдыңғы апта';

  @override
  String get scheduleNextWeek => 'Келесі апта';

  @override
  String get admissionDraftHeading => 'Онлайн өтінім';

  @override
  String get admissionDraftSessionNotice =>
      'Аяқталмаған сауалнама қолданба ашық тұрғанда ғана сақталады. Жібермей тұрып қолданбаны толық жапсаңыз, сауалнаманы қайта толтыру қажет болады.';

  @override
  String get admissionShowLogin => 'Логинді көрсету';

  @override
  String get admissionCopyLogin => 'Логинді көшіру';

  @override
  String get admissionLocalStatus => 'Өтінім мәртебесі';

  @override
  String get admissionAccepted => 'Қабылданды';

  @override
  String get admissionAwaitFeedback =>
      'Өтінім қабылданды. Байланыс орталығының хабарласуын күтіңіз.';

  @override
  String get admissionDraftIntro =>
      'Білім беру бағдарламасын таңдап, жеке карточканы толтырыңыз.';

  @override
  String get admissionPersonalCard => 'Жеке карточка';

  @override
  String get admissionPaidContract => 'Ақылы қызмет көрсету шарты';

  @override
  String get admissionContractUnavailable => 'Шарт әзірге қолжетімсіз';

  @override
  String get contractUnpublished =>
      'Қабылдау комиссиясы шартты әлі жариялаған жоқ';

  @override
  String get contractInvalidPdf =>
      'PDF файлын оқу мүмкін болмады. Шартты қайта жүктеңіз.';

  @override
  String contractBytes(String size) {
    return '$size байт';
  }

  @override
  String get admissionDocumentDownloadError => 'Файлды жүктеу мүмкін болмады';

  @override
  String get admissionTemplateMissing => 'Файл серверде жоқ';

  @override
  String get admissionSendApplication => 'Өтінім жіберу';

  @override
  String get admissionDraftLocalNotice =>
      'Жоба тек осы құрылғыда сақталады. Деректер университетке әлі жіберілген жоқ.';

  @override
  String admissionDraftProgress(int completed) {
    return 'Толтырылғаны: 16-дан $completed';
  }

  @override
  String admissionDraftStep(int step, int total) {
    return '$total қадамның $step-қадамы';
  }

  @override
  String get admissionDraftSelectProgram => 'Білім беру бағдарламасын таңдаңыз';

  @override
  String get admissionDraftProgramsError =>
      'Бағдарламалар тізімі қазір қолжетімсіз. Жеке карточканы бөлек толтыруға болады.';

  @override
  String get admissionDraftProgramsEmpty => 'Бағдарламалар әлі жарияланбаған';

  @override
  String get admissionDraftMorePrograms => 'Тағы бағдарламаларды жүктеу';

  @override
  String get admissionDraftLoadError => 'Өтінім деректерін ашу мүмкін болмады.';

  @override
  String get admissionDraftSaveError =>
      'Деректерді сақтау мүмкін болмады. Қайталап көріңіз.';

  @override
  String get admissionDraftSaved => 'Сауалнама сақталды';

  @override
  String get admissionApplicationsHistory => 'Менің өтінімім';

  @override
  String get admissionSaveToHistory => 'Тарихқа сақтау';

  @override
  String get admissionApplicationsHistoryEmpty =>
      'Сақталған өтінімдер әзірге жоқ.';

  @override
  String get admissionDraftSave => 'Сауалнаманы сақтау';

  @override
  String get admissionDraftFinish => 'Аяқтау';

  @override
  String get admissionDraftEdit => 'Толтыру немесе жалғастыру';

  @override
  String get admissionDraftReady => 'Карточка толтырылды';

  @override
  String get admissionDraftContractHint =>
      'Шартты дайындауға арналған деректер';

  @override
  String get admissionDraftSubmitHint => 'Құжаттардың дайындығын тексеріңіз';

  @override
  String get admissionDraftContractPending =>
      'Шарттың ресми нысаны кейін қосылады. Қазір жеке карточканы дайындап, бағдарламаны таңдауға болады.';

  @override
  String get admissionDraftSendingPending =>
      'Өтінімді университетке жібермес бұрын деректерді тексеріңіз.';

  @override
  String get admissionLegacy =>
      'Өтінім тек құрылғыда сақталған. Сауалнаманы тексеріп, бағдарламаны таңдап, жіберуді растаңыз.';

  @override
  String get admissionSubmitted => 'Жіберілді';

  @override
  String get admissionRejected => 'Қабылданбады';

  @override
  String get admissionRejectedBody =>
      'Өтінім қабылданбады. Сауалнаманы қайта толтырып, жаңа өтінім жіберіңіз.';

  @override
  String get admissionRestart => 'Қайта толтыру';

  @override
  String get admissionBadFields =>
      'Сауалнама деректерін, бағдарламаны және шартты тексеріңіз.';

  @override
  String get admissionMissing => 'Осы деректер бойынша өтінім табылмады.';

  @override
  String get admissionConflict =>
      'Осы жылы бұл ЖСН бойынша белсенді өтінім бар.';

  @override
  String get admissionAlreadyCreatedTitle => 'Өтінім әлдеқашан жасалған';

  @override
  String get admissionAlreadyCreatedBody =>
      'Сауалнама әлдеқашан жасалған. Жауабын күтіңіз.';

  @override
  String get admissionRate => 'Сұраулар тым көп. Кейінірек қайталаңыз.';

  @override
  String get admissionUnavailable =>
      'Қорғалған сақтау орны уақытша қолжетімсіз.';

  @override
  String get admissionNetwork => 'Серверден растау алынбады. Қайталап көріңіз.';

  @override
  String get admissionPending => 'Жіберу расталмады. Сол сұрауды қайталаңыз.';

  @override
  String get admissionUpdated => 'Жаңартылды';

  @override
  String get admissionDraftChecklistProgram =>
      'Білім беру бағдарламасы таңдалды';

  @override
  String get admissionDraftChecklistCard => 'Жеке карточка толтырылды';

  @override
  String get admissionDraftChecklistContract => 'Шарттың ресми нысаны';

  @override
  String get admissionDraftNotReady => 'Әлі дайын емес';

  @override
  String get admissionDraftClear => 'Деректерді тазарту';

  @override
  String get admissionDraftClearQuestion =>
      'Өтінім деректерін тазарту керек пе?';

  @override
  String get admissionDraftClearBody =>
      'Таңдалған бағдарлама мен толтырылған жеке карточка жойылады.';

  @override
  String get admissionDraftCancel => 'Бас тарту';

  @override
  String get admissionDraftDelete => 'Жою';

  @override
  String get admissionDraftClose => 'Жабу';

  @override
  String get admissionDraftDiscardTitle => 'Өзгерістер сақталмады';

  @override
  String get admissionDraftDiscardBody =>
      'Толтыруға оралыңыз немесе соңғы өзгерістерді сақтамай карточканы жабыңыз.';

  @override
  String get admissionDraftContinueEditing => 'Толтыруды жалғастыру';

  @override
  String get admissionDraftDiscard => 'Сақтамау';

  @override
  String get admissionDraftPersonalStep => 'Жеке деректер';

  @override
  String get admissionDraftIdentityStep => 'Жеке куәлік';

  @override
  String get admissionDraftEducationStep => 'Білім және байланыс';

  @override
  String get admissionDraftParentsStep => 'Ата-ана туралы мәліметтер';

  @override
  String get admissionDraftSocialStep => 'Әлеуметтік мәртебе';

  @override
  String get admissionDraftLastName => 'Тегі';

  @override
  String get admissionDraftFirstName => 'Аты';

  @override
  String get admissionDraftMiddleName => 'Әкесінің аты';

  @override
  String get admissionDraftNoMiddleName => 'Әкесінің аты жоқ';

  @override
  String get admissionDraftGender => 'Жынысы';

  @override
  String get admissionDraftMale => 'Ер';

  @override
  String get admissionDraftFemale => 'Әйел';

  @override
  String get admissionDraftBirthDate => 'Туған күні';

  @override
  String get admissionDraftNationality => 'Ұлты';

  @override
  String get admissionDraftCitizenship => 'Азаматтығы';

  @override
  String get admissionDraftIdentityNumber => 'Жеке куәлік нөмірі';

  @override
  String get admissionDraftIdentityIssuer => 'Кім берген';

  @override
  String get admissionDraftIdentityDate => 'Берілген күні';

  @override
  String get admissionDraftIin => 'ЖСН';

  @override
  String get admissionDraftInstitution => 'Бітірген оқу орны';

  @override
  String get admissionDraftGraduationYear => 'Бітірген жылы';

  @override
  String get admissionDraftStudyLanguage => 'Оқыту тілі';

  @override
  String get admissionDraftKazakh => 'Қазақ тілі';

  @override
  String get admissionDraftRussian => 'Орыс тілі';

  @override
  String get admissionDraftEnglish => 'Ағылшын тілі';

  @override
  String get admissionDraftAddress => 'Тіркелген мекенжайы';

  @override
  String get admissionDraftPhones => 'Байланыс телефондары';

  @override
  String get admissionDraftPhonesHint => 'Бірнеше нөмірді үтір арқылы жазыңыз';

  @override
  String get admissionDraftFather => 'Әкесі';

  @override
  String get admissionDraftMother => 'Анасы';

  @override
  String get admissionDraftParentName => 'Ата-анасының аты-жөні';

  @override
  String get admissionDraftParentWork => 'Жұмыс орны';

  @override
  String get admissionDraftParentAddress => 'Тұрғылықты мекенжайы';

  @override
  String get admissionDraftParentUnknown => 'Мәлімет жоқ';

  @override
  String get admissionDraftSocialHint =>
      'Сәйкес келетін бірнеше санатты таңдауға болады.';

  @override
  String get admissionDraftSocialNone => 'Аталған санаттарға жатпаймын';

  @override
  String get admissionDraftSocialOrphan => 'Жетім';

  @override
  String get admissionDraftSocialChildDisability =>
      'Бала кезінен мүгедектігі бар';

  @override
  String get admissionDraftSocialGroup1 => 'I топтағы мүгедектік';

  @override
  String get admissionDraftSocialGroup2 => 'II топтағы мүгедектік';

  @override
  String get admissionDraftSocialLargeFamily => 'Көпбалалы отбасынан';

  @override
  String get admissionDraftRequired => 'Осы өрісті толтырыңыз';

  @override
  String get admissionDraftInvalidIin => 'ЖСН-нің 12 цифрын енгізіңіз';

  @override
  String get admissionDraftInvalidDate => 'Күнін тексеріңіз';

  @override
  String get admissionDraftInvalidYear => 'Бітірген жылын дұрыс көрсетіңіз';

  @override
  String get admissionDraftInvalidPhone => 'Телефон нөмірлерін тексеріңіз';

  @override
  String get admissionDraftChooseDate => 'Күнді таңдаңыз';

  @override
  String get admissionContractPrompt => 'Шартпен танысыңыз';

  @override
  String get admissionContractDone => 'Таныстым';

  @override
  String admissionFieldsLeft(int count) {
    return '$count өріс қалды';
  }

  @override
  String get admissionFormFilled => 'Сауалнама толтырылды';

  @override
  String admissionStepsLeft(int count) {
    return '$count қалды';
  }

  @override
  String get admissionApplicationSent => 'Өтінім жіберілді';

  @override
  String get notificationsTitle => 'Хабарламалар';

  @override
  String get notificationsEmpty => 'Әзірге хабарламалар жоқ';

  @override
  String get notificationsEmptyCategory => 'Бұл бөлімде хабарламалар жоқ';

  @override
  String get notificationsYesterday => 'Кеше';

  @override
  String get notificationsEmptyUnread => 'Оқылмаған хабарламалар жоқ';

  @override
  String get notificationsEmptyConfirm =>
      'Танысуды қажет ететін хабарламалар жоқ';

  @override
  String get notificationsLoadError => 'Хабарламаларды жүктеу мүмкін болмады';

  @override
  String get notificationsRetry => 'Қайталау';

  @override
  String get notificationsFilterAll => 'Барлығы';

  @override
  String get notificationsFilterUnread => 'Оқылмаған';

  @override
  String get notificationsFilterConfirm => 'Танысу керек';

  @override
  String get notificationsAllSections => 'Барлық бөлімдер';

  @override
  String get notificationsSections => 'Хабарламалар бөлімдері';

  @override
  String get notificationsClearSection => 'Бөлім сүзгісін алып тастау';

  @override
  String get notificationsMarkAllRead => 'Барлығын оқу';

  @override
  String get notificationsConfirm => 'Таныстым';

  @override
  String get notificationsConfirmed => 'Сіз таныстыңыз';

  @override
  String get notificationsConfirmFailed =>
      'Растау мүмкін болмады. Қайталап көріңіз.';

  @override
  String get notificationsEmergency => 'Шұғыл';

  @override
  String notificationsCollapsed(int count) {
    return 'Ұқсастары: $count';
  }

  @override
  String notificationsFrom(String sender) {
    return 'Кімнен: $sender';
  }

  @override
  String get notificationsOpen => 'Ашу';

  @override
  String get notificationsSettings => 'Хабарлама параметрлері';

  @override
  String get notificationsSettingsSubtitle => 'Бөлімдер, push, тыныш сағаттар';

  @override
  String notificationsUnreadBadge(int count) {
    return 'Оқылмаған: $count';
  }

  @override
  String get notificationSettingsSections => 'Бөлімдер';

  @override
  String get notificationSettingsSectionsHint =>
      'Өшірілген бөлім хабарлама жібермейді. Маңызды хабарламаларды және есептік жазбаңызға қатысты хабарламаларды өшіру мүмкін емес.';

  @override
  String get notificationSettingsPush => 'Push-хабарламалар';

  @override
  String get notificationSettingsPushHint =>
      'Хабарламалар қолданба жабық болса да осы телефонға келеді.';

  @override
  String get notificationSettingsThisDevice => 'Осы құрылғыда';

  @override
  String get notificationSettingsCheck => 'Тексеру';

  @override
  String notificationSettingsDevices(int count) {
    return 'Қосылған құрылғылар: $count';
  }

  @override
  String get notificationSettingsPushInstant => 'Бірден';

  @override
  String notificationSettingsPushDigest(String hour) {
    return 'Кешкі жиынтықпен, $hour';
  }

  @override
  String get notificationSettingsPushOff => 'Push жібермеу';

  @override
  String get notificationSettingsQuietHours => 'Тыныш сағаттар';

  @override
  String get notificationSettingsQuietHint =>
      'Бұл уақытта push келмейді, таңертең бір жиынтық келеді. Шұғыл хабарламалар әрдайым келеді.';

  @override
  String get notificationSettingsQuietFrom => 'Бастап';

  @override
  String get notificationSettingsQuietTo => 'Дейін';

  @override
  String get notificationSettingsPermissionDenied =>
      'Хабарламаларға телефон параметрлерінде тыйым салынған. Push алу үшін оларды қолданбаға рұқсат етіңіз.';

  @override
  String get notificationSettingsUnavailable =>
      'Бұл құрылғыда push-хабарламалар қолжетімсіз. Хабарламалар тізімі әдеттегідей жұмыс істейді.';

  @override
  String get notificationSettingsTestSent => 'Тексеру хабарламасы жіберілді';

  @override
  String get notificationSettingsTestFailed => 'Ешбір құрылғы push қабылдамады';

  @override
  String get notificationSettingsSaveFailed =>
      'Параметрлерді сақтау мүмкін болмады';

  @override
  String get notificationSettingsLoadFailed =>
      'Параметрлерді жүктеу мүмкін болмады';

  @override
  String get notificationCategoryAnnouncements => 'Хабарландырулар';

  @override
  String get notificationCategoryEvents => 'Іс-шаралар';

  @override
  String get notificationCategoryClubs => 'Үйірмелер';

  @override
  String get notificationCategoryTesting => 'Тесттер';

  @override
  String get notificationCategoryTasks => 'Пысықтаулар';

  @override
  String get notificationCategoryVlectures => 'Бейнедәрістер';

  @override
  String get notificationCategorySyllabus => 'Силлабустар';

  @override
  String get notificationCategoryTimetable => 'Сабақ кестесі';

  @override
  String get notificationCategoryKpi => 'KPI';

  @override
  String get notificationCategoryAccount => 'Есептік жазба';

  @override
  String get notificationCategoryBanners => 'Баннерлер';

  @override
  String get notificationCategoryStudents => 'Студенттер';

  @override
  String get notificationCategoryActivity => 'Белсенділік';

  @override
  String get notificationSettingsOpenSettings => 'Параметрлерді ашу';

  @override
  String get teacherRatingTitle => 'Оқытушыларды бағалау';

  @override
  String get teacherRatingAction => 'Оқытушыны бағалау';

  @override
  String get teacherRatingEdit => 'Бағаны өзгерту';

  @override
  String get teacherRatingNoRound => 'Қазір белсенді бағалау кезеңі жоқ.';

  @override
  String get teacherRatingNoAvailablePairs =>
      'Бағалауға қолжетімді оқытушы мен пән жұптары жоқ';

  @override
  String get teacherRatingAllSent => 'Қолжетімді бағалардың бәрі жіберілді';

  @override
  String teacherRatingOpensOn(String date) {
    return 'Басталуы $date';
  }

  @override
  String teacherRatingClosesOn(String date) {
    return 'Аяқталуы $date';
  }

  @override
  String teacherRatingProgress(String rated, String total) {
    return 'Бағаланды $rated / $total';
  }

  @override
  String teacherRatingAttendance(String attended, String held) {
    return 'Қатысқан сабақтар $attended / $held';
  }

  @override
  String get teacherRatingAll => 'Барлығы';

  @override
  String get teacherRatingUnrated => 'Бағаланбағандар';

  @override
  String get teacherRatingRated => 'Бағаланғандар';

  @override
  String get teacherRatingPending => 'Баға қойылмаған';

  @override
  String get teacherRatingUnavailable => 'Бағалау қолжетімсіз.';

  @override
  String get teacherRatingNoPairs => 'Бұл кезеңде бағалайтын оқытушылар жоқ.';

  @override
  String get teacherRatingNoMatches => 'Таңдалған сүзгіге сай нәтиже жоқ.';

  @override
  String get teacherRatingLoading => 'Бағалау деректері жүктелуде';

  @override
  String get teacherRatingError =>
      'Бағалау деректерін жүктеу немесе сақтау мүмкін болмады.';

  @override
  String get teacherRatingRoundEnded =>
      'Бағалау кезеңі аяқталды немесе енді қолжетімсіз.';

  @override
  String get teacherRatingCriteriaChanged =>
      'Бағалау нысаны өзгерді. Критерийлер мен балдарды тексеріңіз.';

  @override
  String get teacherRatingSelectionChanged =>
      'Бағалау деректері өзгерді. Оқытушылар тізімін тексеріңіз.';

  @override
  String get teacherRatingCommentRequired =>
      'Төмен бағаға түсініктеме жазыңыз.';

  @override
  String get teacherRatingStudentOnly => 'Бағалау тек студенттерге қолжетімді.';

  @override
  String get teacherRatingGateway =>
      'Мобильді қолданбада оқытушыларды бағалау әзірге шектеулі';

  @override
  String get teacherRatingComment => 'Түсініктеме';

  @override
  String get teacherRatingAllScores => 'Әр критерийге балл таңдаңыз.';

  @override
  String get teacherRatingSaving => 'Сақталуда…';

  @override
  String get teacherRatingSaved => 'Баға сақталды.';

  @override
  String teacherRatingScore(String criterion, int score) {
    return '$criterion, $score балл';
  }

  @override
  String get notificationCategorySupport => 'Қолдау қызметі';

  @override
  String get supportTitle => 'Қолдау қызметі';

  @override
  String get supportHubApplicantSubtitle =>
      'Жиі қойылатын сұрақтар және колл-орталықпен чат';

  @override
  String get supportHubFaqTitle => 'Жиі қойылатын сұрақтар';

  @override
  String get supportHubFaqSubtitle => 'Танымал сұрақтарға жауаптар';

  @override
  String get supportHubChatTitle => 'Қолдау қызметіне жазу';

  @override
  String get supportHubChatSubtitle => 'Колл-орталық қызметкері жауап береді';

  @override
  String get supportHubChatSignIn =>
      'Қолдау қызметіне жазу үшін аккаунтқа кіріңіз';

  @override
  String get supportHubChatOff => 'Чат уақытша қолжетімсіз';

  @override
  String get supportHubCallTitle => 'Колл-орталыққа қоңырау шалу';

  @override
  String supportHubHours(String hours) {
    return 'Жұмыс уақыты: $hours';
  }

  @override
  String get supportHubLoadFailed => 'Қолдау деректерін жүктеу мүмкін болмады';

  @override
  String supportUnreadSemantics(int count) {
    return 'Оқылмаған жауаптар: $count';
  }

  @override
  String get supportChatEmpty =>
      'Бізге жазыңыз — қызметкер жұмыс уақытында жауап береді';

  @override
  String get supportChatHint => 'Хабарлама…';

  @override
  String get supportChatSend => 'Жіберу';

  @override
  String get supportChatSending => 'Жіберілуде…';

  @override
  String get supportChatFailed => 'Жіберілмеді';

  @override
  String get supportChatSupportLabel => 'Қолдау';

  @override
  String get supportChatAutoReply => 'Автожауап';

  @override
  String get supportChatClosedNote =>
      'Өтініш аяқталды. Жаңа хабарлама жаңа өтінішті бастайды.';

  @override
  String get supportChatEnd => 'Өтінішті аяқтау';

  @override
  String get supportChatEndConfirm =>
      'Өтінішті аяқтайсыз ба? Қайта жаза аласыз — жаңасы басталады.';

  @override
  String get supportChatEndYes => 'Аяқтау';

  @override
  String get supportCancel => 'Бас тарту';

  @override
  String get supportChatLoadFailed => 'Хат алмасуды жүктеу мүмкін болмады';

  @override
  String get supportChatOffNote =>
      'Қолдау чаты қазір өшірулі. Колл-орталыққа қоңырау шалыңыз.';

  @override
  String get supportChatRateLimited => 'Тым жиі. Аздап күтіп, қайталаңыз.';

  @override
  String get supportChatInvalidText =>
      'Хабарламаны тексеріңіз: ол бос немесе тым ұзын.';

  @override
  String get supportChatSendError =>
      'Хабарлама жіберілмеді. Байланысты тексеріп, қайталаңыз.';

  @override
  String get supportChatSessionError => 'Аккаунтқа қайта кіріңіз.';

  @override
  String get supportChatOlder => 'Соңғы хабарламалар көрсетілген';

  @override
  String get updateRequiredTitle => 'Жаңарту қажет';

  @override
  String get updateRequiredMessage =>
      'UTS Mobile-дың бұл нұсқасына енді қолдау көрсетілмейді. Жалғастыру үшін қолданбаны жаңартыңыз.';

  @override
  String get updateAvailableTitle => 'Жаңарту қолжетімді';

  @override
  String get updateAvailableMessage =>
      'UTS Mobile-дың жаңа нұсқасы қолжетімді. Соңғы жақсартуларды алу үшін қолданбаны жаңартыңыз.';

  @override
  String get updateAction => 'Жаңарту';

  @override
  String get updateLater => 'Кейінірек';

  @override
  String get updateOpenStoreFailed =>
      'Дүкенді ашу мүмкін болмады. Қолданбалар дүкенін ашып, UTS Mobile-ды сол жерде жаңартыңыз.';

  @override
  String get studentUiStudies => 'Оқу';

  @override
  String get dashboardShortcutSaveError => 'Таңбашалар сақталмады';

  @override
  String get dashboardShortcutAddTitle => 'Басты бетке қосу';

  @override
  String get dashboardShortcutChoose =>
      'Жылдам қол жеткізу үшін модульді таңдаңыз';

  @override
  String get dashboardShortcutAllAdded => 'Барлық модульдер қосылған';

  @override
  String get dashboardShortcutAdd => 'Қосу';

  @override
  String get dashboardShortcutRemove => 'Таңбашаны жою';

  @override
  String get authActivationRequired => 'Аккаунтты белсендіру қажет';

  @override
  String get admissionFaqSubtitle => 'Оқуға түсу туралы жауаптар';

  @override
  String get admissionApply => 'Өтінім беру';

  @override
  String get admissionFaqUnavailable => 'Бөлім әзірге қолжетімсіз';

  @override
  String get admissionFaqLoadError => 'Сұрақтар жүктелмеді';

  @override
  String get admissionFaqHero => 'Оқуға түсу туралы';

  @override
  String get admissionFaqTopics => 'Құжаттар, емтихандар және оқу шарттары';

  @override
  String get admissionFaqSearch => 'Сұрақтарды іздеу';

  @override
  String get commonClear => 'Тазалау';

  @override
  String admissionFaqQuestionCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Сұрақтар: $countString';
  }

  @override
  String get admissionFaqEmpty => 'Әзірге сұрақтар жоқ';

  @override
  String get admissionFaqNoMatches => 'Сұрауыңыз бойынша ештеңе табылмады';

  @override
  String get admissionFaqResetSearch => 'Іздеуді қалпына келтіру';

  @override
  String get admissionFaqMoreQuestions => 'Сұрақтарыңыз қалды ма?';

  @override
  String get admissionFaqContact => 'Қабылдау комиссиясына хабарласу';

  @override
  String get admissionFaqDisclaimer =>
      'Жауаптар анықтамалық сипатта берілген. Өзекті талаптарды қабылдау комиссиясынан нақтылаңыз.';

  @override
  String get admissionDocumentRequirementsEmpty => 'Талаптар әлі жарияланбаған';

  @override
  String get admissionDocumentOptional => 'Міндетті емес';

  @override
  String get admissionDocumentQuantity => 'Саны';

  @override
  String get admissionDocumentOriginal => 'Түпнұсқа';

  @override
  String get admissionDocumentCopy => 'Көшірме';

  @override
  String get admissionDocumentPreview => 'Құжатты алдын ала қарау';

  @override
  String get admissionDocumentRequirements => 'Құжатқа қойылатын талаптар';

  @override
  String get admissionDocumentShareError => 'Экспорт ашылмады';

  @override
  String get commonSearch => 'Іздеу';

  @override
  String get commonShare => 'Бөлісу';

  @override
  String get admissionDocumentSearch => 'Құжаттан іздеу';

  @override
  String get admissionDocumentNextMatch => 'Келесі сәйкестік';

  @override
  String get admissionDocumentDisplayError =>
      'Құжат көрсетілмеді. Қайталауға немесе файлды экспорттауға болады.';

  @override
  String get admissionDocumentPreviousPage => 'Алдыңғы бет';

  @override
  String get admissionDocumentNextPage => 'Келесі бет';

  @override
  String get admissionDocumentZoomOut => 'Кішірейту';

  @override
  String get admissionDocumentFitWidth => 'Ені бойынша';

  @override
  String get admissionDocumentZoomIn => 'Үлкейту';

  @override
  String get admissionCalendarDefaultYear => 'Әкімшілік таңдаған';

  @override
  String get admissionContractSample => 'Үлгі · № 000';

  @override
  String get admissionContractDescription =>
      'Университет білім беру қызметтерін көрсетеді. Оқу мерзімі мен төлем шарттары соңғы шартта көрсетіледі.';

  @override
  String get admissionContractReviewed => 'Шартпен таныстым';

  @override
  String get admissionActivationHasCode => 'Менде белсендіру коды бар';

  @override
  String get admissionActivationTitle => 'Аккаунтты белсендіріңіз';

  @override
  String get admissionActivationInvalid =>
      'Құпиясөз бен деректерді тексеріңіз.';

  @override
  String get admissionActivationUnavailable =>
      'Белсендіру қолжетімсіз. Қабылдау комиссиясына хабарласыңыз.';

  @override
  String get admissionActivationSetPassword =>
      'UTS Mobile жүйесіне кіру үшін құпиясөз орнатыңыз.';

  @override
  String get admissionActivationApplicationNumber => 'Өтінім нөмірі';

  @override
  String get admissionActivationCode => 'Белсендіру коды';

  @override
  String get admissionActivationPasswordRules =>
      '6–128 таңба; default немесе бос орын болмауы керек.';

  @override
  String get admissionActivationConfirmPassword => 'Құпиясөзді растаңыз';

  @override
  String get admissionActivationUncertain =>
      'Белсендіру нәтижесі белгісіз. Құпиясөзді қайта өзгертпеңіз. Логин белгісіз болса, комиссияға хабарласыңыз.';

  @override
  String get admissionActivationSubmit => 'Белсендіру';

  @override
  String get admissionActivationSuccess => 'Аккаунт сәтті белсендірілді!';

  @override
  String get admissionActivationLoginInstructions =>
      'UTS Mobile қолданбасына және uts.kuam.kz сайтына кіру үшін осы логин мен өзіңіз орнатқан құпиясөзді пайдаланыңыз.';

  @override
  String admissionSectionComingSoon(String section) {
    return '$section: Бөлім әзірленуде';
  }

  @override
  String get applicantSignupCredentials => 'Кіру деректері';

  @override
  String get applicantSignupIntro =>
      'Аккаунт ашу үшін электрондық пошта, телефон және аты-жөніңіз қажет. Сауалнаманың қалған бөлігін қазір немесе кейін толтыра аласыз.';

  @override
  String get applicantSignupOptional => 'Көрсету міндетті емес';

  @override
  String get applicantSignupPhoneInvalid =>
      'Кемінде 10 цифрдан тұратын телефон нөмірін енгізіңіз';

  @override
  String get applicantSignupEmailInvalid =>
      'Электрондық пошта мекенжайын енгізіңіз';

  @override
  String get applicantSignupPasswordHelp =>
      'Кемінде 6 таңба. Кейін телефон нөмірімен және осы құпиясөзбен кіресіз.';

  @override
  String get applicantSignupAccountCreated => 'Аккаунт ашылды';

  @override
  String applicantSignupNextStep(String phone) {
    return 'Енді $phone нөмірімен кіре аласыз. Сауалнаманың қалған деректерін қазір немесе кейін толтыра аласыз.';
  }

  @override
  String get applicantSignupFillNow => 'Сауалнаманы толтыру';

  @override
  String get commonLater => 'Кейін';

  @override
  String get applicationPreviewResetZoom => 'Масштабты қалпына келтіру';

  @override
  String get applicationPreviewZoomDescription => 'Экран еніне қатысты масштаб';

  @override
  String get admissionEnrolled => 'Оқуға қабылданды';

  @override
  String get admissionChecklistApplication => 'Ректор атына өтініш';

  @override
  String get admissionChecklistPhotos => '3×4 фотосурет — 6 дана';

  @override
  String get admissionChecklistMedical =>
      '№ 075-У медициналық анықтама, флюорографиясымен';

  @override
  String get admissionChecklistBachelorEducation =>
      'Қосымшасы бар аттестат немесе диплом';

  @override
  String get admissionChecklistBachelorIdentity => 'Жеке куәліктің көшірмесі';

  @override
  String get admissionChecklistEnt => 'ҰБТ сертификаты';

  @override
  String get admissionChecklistDiploma => 'Қосымшалары бар диплом';

  @override
  String get admissionChecklistEmployment => 'Еңбек қызметі туралы құжат';

  @override
  String get admissionChecklistIdentityCopies =>
      'Жеке куәлік көшірмесі — 2 дана';

  @override
  String get admissionChecklistPublications => 'Ғылыми жұмыстар тізімі';

  @override
  String get admissionChecklistComprehensiveTest =>
      'Кешенді тестілеу сертификаты';

  @override
  String get admissionChecklistResearch =>
      '3 жылдағы жарияланымдар, зерттеу жоспары және эссе';

  @override
  String get admissionChecklistKaztest => 'ҚАЗТЕСТ сертификаты';

  @override
  String get admissionChecklistRequirementDescription =>
      'Жарияланған түпнұсқа тізімдегі талап.';

  @override
  String applicationPreviewRecipient(String university) {
    return '$university ректорына';
  }

  @override
  String applicationPreviewApplicant(String name) {
    return '$name атынан';
  }

  @override
  String applicationPreviewAddress(String value) {
    return 'Мекенжайы: $value';
  }

  @override
  String applicationPreviewPhone(String value) {
    return 'Телефон: $value';
  }

  @override
  String applicationPreviewEmail(String value) {
    return 'Электрондық пошта: $value';
  }

  @override
  String applicationPreviewBody(String university) {
    return '$university оқу орнына түсу үшін құжаттарымды алдын ала тексеруіңізді сұраймын.';
  }

  @override
  String applicationPreviewEducationLine(String value) {
    return 'Білім деңгейі: $value.';
  }

  @override
  String applicationPreviewProgramLine(String code, String name) {
    return 'Білім беру бағдарламасы: $code — $name.';
  }

  @override
  String applicationPreviewStudyModeLine(String value) {
    return 'Оқу нысаны: $value.';
  }

  @override
  String applicationPreviewFundingLine(String value) {
    return 'Оқуды қаржыландыру түрі: $value.';
  }

  @override
  String applicationPreviewDateLine(String value) {
    return 'Күні: $value';
  }

  @override
  String get applicationPreviewSignature => 'Қолы: __________________';

  @override
  String get applicationPreviewDocumentTitle => 'ӨТІНІШ';

  @override
  String get applicationPreviewRecipientShort => 'Университет ректорына';

  @override
  String get applicationPreviewRecipientReference => 'Ресми мәліметтер 2-бетте';

  @override
  String get applicationPreviewApplicantShort => 'өтініш беруші атынан';

  @override
  String get applicationPreviewApplicantReference => 'Толық деректер 2-бетте';

  @override
  String get applicationPreviewDetailsReference =>
      'Білім деңгейі, білім беру бағдарламасы, оқу нысаны және қаржыландыру түрі 2-бетте көрсетілген.';

  @override
  String get applicationPreviewUniversity => 'Университет';

  @override
  String get applicationPreviewRector => 'Ректор';

  @override
  String get applicationPreviewName => 'Өтініш берушінің аты-жөні';

  @override
  String get applicationPreviewProgramCode => 'Бағдарлама коды';

  @override
  String get applicationPreviewContinuation => 'ӨТІНІШТІҢ ЖАЛҒАСЫ';

  @override
  String get applicationPreviewContinuationHelp =>
      'Деректер қысқартылмаған. Ұзын мәндерді көру үшін парақтың ішін айналдырыңыз.';

  @override
  String get applicationDemoProgramCode => 'Бағдарлама коды нақтылануда (демо)';

  @override
  String get housingFitHigh => 'Өте жақсы сәйкес';

  @override
  String get housingFitMedium => 'Сәйкес келеді';

  @override
  String get housingFitLow => 'Аз сәйкес';

  @override
  String get housingFitEmpty => 'Бос бөлме';

  @override
  String housingFitScore(int score) {
    return '$score%';
  }

  @override
  String get housingFitWhyEmpty => 'Әзірге ешкім тұрмайды';

  @override
  String housingFitWhyDepartment(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'сіздің кафедрадан $count адам',
    );
    return '$_temp0';
  }

  @override
  String housingFitWhyFaculty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'сіздің факультеттен $count адам',
    );
    return '$_temp0';
  }

  @override
  String housingFitWhyOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'басқа факультеттерден $count адам',
    );
    return '$_temp0';
  }

  @override
  String get housingFitCourseAll => 'курс жақын';

  @override
  String get housingFitCourseNone => 'курстар қатты ерекшеленеді';

  @override
  String housingFitCourseSome(int near, int total) {
    return '$total адамның $near-інде курс жақын';
  }

  @override
  String get housingFitRecommended => 'Ұсынамыз';

  @override
  String get housingFitRecommendedHint =>
      'Көршілері бойынша сізге ең жақсы сәйкес келеді';

  @override
  String get housingFitNote =>
      'Баға тек кеңес: кез келген бөлмені таңдауға болады.';

  @override
  String get housingRoomSexMismatch =>
      'Бұл бөлмеде басқа жыныстағы студенттер тұрады. Басқа бөлме таңдаңыз.';

  @override
  String get housingChooseAnotherRoom => 'Бөлмелер тізіміне';

  @override
  String get studyGroupClasses => 'Сабақтар мен бағалар';

  @override
  String get studyGroupMaterials => 'Материалдар мен жоспар';

  @override
  String get studyGroupServices => 'Құжаттар мен сервистер';

  @override
  String get gradesTitle => 'Үлгерім';

  @override
  String get gradesGroupBlocked => 'Рұқсат жоқ';

  @override
  String get gradesGroupOpen => 'Қорытынды бағасыз';

  @override
  String get gradesGroupClosed => 'Аяқталған';

  @override
  String get gradesJournalTitle => 'Үлгерім журналы';

  @override
  String gradesMinimum(String minimum) {
    return 'Емтиханға жіберу шегі: $minimum';
  }

  @override
  String get gradesRk1 => 'АБ1';

  @override
  String get gradesRk2 => 'АБ2';

  @override
  String get gradesOutsideRk => 'АБ-дан тыс';

  @override
  String get gradesRating => 'Рейтинг';

  @override
  String get gradesExam => 'Емтихан';

  @override
  String get gradesFinal => 'Қорытынды';

  @override
  String gradesUntil(String date) {
    return '$date дейін';
  }

  @override
  String get gradesAdmitted => 'Жіберілді';

  @override
  String get gradesNotAdmitted => 'Жіберілмеді';

  @override
  String get gradesUnavailable => 'Деректер қазір қолжетімсіз';

  @override
  String get gradesExamOral => 'ауызша';

  @override
  String get gradesExamTest => 'тест';

  @override
  String get gradesExamMixed => 'аралас';

  @override
  String gradesExamLine(String details) {
    return 'Емтихан $details';
  }

  @override
  String get gradesKindFilter => 'Түрі';

  @override
  String get gradesAnyKind => 'Барлық түрі';

  @override
  String get gradesFilterMarks => 'Бағасы бар';

  @override
  String get gradesFilterMissed => 'Жіберілген';

  @override
  String get gradesFilterUnmarked => 'Бағасыз';

  @override
  String get gradesNoMark => 'баға жоқ';

  @override
  String gradesNeedRating(String rating, String minimum) {
    return 'Рейтинг $rating, қажеті $minimum';
  }

  @override
  String gradesNoMarksFor(String control) {
    return '$control бағасынсыз рейтинг жоқ';
  }

  @override
  String get gradesMark => 'Баға';

  @override
  String get gradesMakeup => 'Өтеу';

  @override
  String get gradesCounts => 'АБ-ға есептеледі';

  @override
  String gradesMissed(String missed, String madeUp) {
    return 'Жіберілген сабақтар: $missed, өтелгені: $madeUp';
  }

  @override
  String get gradesNoSubjects => 'Пәндер жоқ';

  @override
  String get gradesDemo => 'Демо деректер';

  @override
  String get gradesAttendanceUnavailable =>
      'Жіберілген сабақтар қазір көрінбейді';

  @override
  String get gradesMakeupsUnavailable => 'Өтелген сабақтар қазір көрінбейді';

  @override
  String gradesQuietClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Бағасыз тағы $count сабақ',
    );
    return '$_temp0';
  }

  @override
  String get gradesHideQuiet => 'Жию';

  @override
  String get gradesNoClasses => 'Бағалар әзірге жоқ';

  @override
  String get gradesAllKinds => 'Барлығы';

  @override
  String get gradesKindLecture => 'Дәріс';

  @override
  String get gradesKindPractice => 'Практика';

  @override
  String get gradesKindLab => 'Зертханалық';

  @override
  String get gradesKindSrsp => 'ОСӨЖ';

  @override
  String get gradesKindSrs => 'СӨЖ';

  @override
  String get gradesKindUnknown => 'Сабақ';

  @override
  String get gradesPresenceAbsent => 'ж';

  @override
  String get gradesPresenceExcused => 'с';

  @override
  String get gradesPresenceLate => 'к';

  @override
  String get gradesMadeUp => 'өтелді';

  @override
  String get gradesCountsZero => '0 балл';

  @override
  String get gradesErrorNotStudent => 'Тек студенттерге арналған';

  @override
  String get gradesErrorNotFound => 'Ештеңе табылмады';

  @override
  String get gradesErrorTemporary => 'Бағалар уақытша қолжетімсіз';

  @override
  String get gradesErrorNotForApp => 'Бөлім әзірге қолжетімсіз';

  @override
  String get gradesErrorGeneric => 'Бағаларды жүктеу мүмкін болмады';

  @override
  String get gradesBackToSubjects => 'Пәндер тізіміне';

  @override
  String get documentsTabServices => 'Қызметтер';

  @override
  String get documentsTabMine => 'Құжаттарым';

  @override
  String get documentsGroupNew => 'Сізге жаңа';

  @override
  String get documentsGroupCertificates => 'Анықтамалар';

  @override
  String get documentsGroupApplications => 'Өтініштер';

  @override
  String get documentsGroupUnavailable => 'Әзірге қолжетімсіз';

  @override
  String documentsUntil(String moment) {
    return '$moment дейін';
  }

  @override
  String documentsOpensOn(String day) {
    return 'Ашылады: $day';
  }

  @override
  String get documentsBlockedUnknown => 'Қазір қолжетімсіз';

  @override
  String get documentsPartial =>
      'Апелляция мен қайта тапсыру қазір көрінбеуі мүмкін';

  @override
  String get documentsSearch => 'Қызметті табу';

  @override
  String get documentsNoServices => 'Қазір тапсырыс беретін ештеңе жоқ';

  @override
  String get documentsNoMatches => 'Ештеңе табылмады';

  @override
  String get documentsNone => 'Әзірге құжат жоқ';

  @override
  String get documentsOpenServices => 'Қызметті таңдау';

  @override
  String get documentsSectionWaiting => 'Қолыңызды күтуде';

  @override
  String get documentsSectionActive => 'Жұмыста';

  @override
  String get documentsSectionDone => 'Дайын';

  @override
  String get documentsSectionClosed => 'Кері алынғандар мен бас тартулар';

  @override
  String get documentsMore => 'Тағы көрсету';

  @override
  String get documentsStatusWaiting => 'Қолыңызды күтуде';

  @override
  String get documentsStatusPreparing => 'Дайындалуда';

  @override
  String get documentsStatusReady => 'Дайын';

  @override
  String get documentsStatusReview => 'Қаралуда';

  @override
  String get documentsStatusSigned => 'Қол қойылды';

  @override
  String get documentsStatusRejected => 'Бас тартылды';

  @override
  String get documentsStatusWithdrawn => 'Қайтарып алынды';

  @override
  String get documentsStatusCertificateWithdrawn => 'Қайтарып алынды';

  @override
  String get documentsStatusInWork => 'Жұмыста';

  @override
  String documentsValidUntil(String day) {
    return 'Жарамды: $day дейін';
  }

  @override
  String documentsValidDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days күн жарамды',
    );
    return '$_temp0';
  }

  @override
  String documentsClosedReason(String reason) {
    return 'Себебі: $reason';
  }

  @override
  String get documentsWhoSigns => 'Кім қол қояды';

  @override
  String get documentsYouSign => 'Сіз, өз ЭЦҚ-ңызбен';

  @override
  String get documentsYou => 'Сіз';

  @override
  String get documentsSignerMissing => 'Тағайындалмаған';

  @override
  String get documentsProfileData => 'Профильдегі деректер';

  @override
  String get documentsPreview => 'PDF қарау';

  @override
  String get documentsOrder => 'Тапсырыс беру';

  @override
  String get documentsContinueToSign => 'Қол қоюға өту';

  @override
  String get documentsRequired => 'Өрісті толтырыңыз';

  @override
  String get documentsReasonLabel => 'Себебі';

  @override
  String documentsReasonLength(String min, String max) {
    return '$min–$max таңба';
  }

  @override
  String get documentsAppealWarning =>
      'Апелляция бойынша баға төмендеуі де мүмкін.';

  @override
  String get documentsSubmitUncertain =>
      'Жауап келмеді. Қайта жібермес бұрын «Құжаттарым» бөлімін тексеріңіз.';

  @override
  String get documentsOrdered =>
      'Анықтамаға тапсырыс берілді. Дайын болғанда хабарлама келеді.';

  @override
  String get documentsNotSentYet =>
      'Өтініш сіз қол қойғаннан кейін жіберіледі.';

  @override
  String get documentsSign => 'ЭЦҚ-мен қол қою';

  @override
  String get documentsSignResume => 'Қол қоюды жалғастыру';

  @override
  String get documentsSignOff => 'ЭЦҚ-мен қол қою қазір өшірулі';

  @override
  String get documentsResubmit => 'Қайта беру';

  @override
  String get documentsResubmitUnavailable =>
      'Қазір бұл қызметке тапсырыс беруге болмайды';

  @override
  String get documentsSigners => 'Қолтаңбалар';

  @override
  String documentsSignedAt(String moment) {
    return 'Қол қойылды: $moment';
  }

  @override
  String get documentsSignerTurn => 'Қазір қол қояды';

  @override
  String get documentsSignerNext => 'Кезекте';

  @override
  String get documentsSignerNone => 'Қол қойылмаған';

  @override
  String get documentsEcpNameDiffers =>
      'ЭЦҚ-дағы аты-жөні қол қоюшымен сәйкес келмейді';

  @override
  String get documentsCode => 'Құжат коды';

  @override
  String get documentsCopyCode => 'Кодты көшіру';

  @override
  String get documentsCodeCopied => 'Код көшірілді';

  @override
  String get documentsOpenPdf => 'PDF ашу';

  @override
  String get documentsActions => 'Әрекеттер';

  @override
  String get documentsWithdraw => 'Қайтарып алу';

  @override
  String get documentsWithdrawTitle => 'Құжатты қайтарып аласыз ба?';

  @override
  String get documentsWithdrawReason => 'Себебі (міндетті емес)';

  @override
  String get documentsReject => 'Бас тарту';

  @override
  String get documentsRejectTitle => 'Қол қоюдан бас тартасыз ба?';

  @override
  String get documentsEcpTitle => 'Менің ЭЦҚ-м';

  @override
  String get documentsEcpNone => 'ЭЦҚ байланыстырылмаған';

  @override
  String get documentsEcpPending => 'Қызметкердің тексеруін күтуде';

  @override
  String get documentsEcpRejected => 'Байланыстыру қабылданбады';

  @override
  String get documentsEcpMismatch => 'ЭЦҚ профильге сәйкес келмеді';

  @override
  String get documentsEcpConfirmed => 'ЭЦҚ байланыстырылды';

  @override
  String get documentsEcpUnknown => 'Күйі белгісіз';

  @override
  String get documentsEcpBind => 'ЭЦҚ байланыстыру';

  @override
  String get documentsEcpRebind => 'Қайта байланыстыру';

  @override
  String get documentsEcpOwner => 'Иесі';

  @override
  String get documentsEcpBoundAt => 'Байланыстырылды';

  @override
  String get documentsEcpNeeded =>
      'Байланыстырмай құжатқа қол қою мүмкін емес.';

  @override
  String get documentsSigningTitle => 'ЭЦҚ-мен қол қою';

  @override
  String get documentsBindingTitle => 'ЭЦҚ байланыстыру';

  @override
  String get documentsSigningReal =>
      'Қолтаңба нағыз, оның күшін жоюға болмайды.';

  @override
  String get documentsSigningSees =>
      'PDF-ті, аты-жөніңіз бен ЖСН-ді SIGEX сервисі көреді.';

  @override
  String get documentsBindingSees =>
      'Аты-жөніңіз бен ЖСН-ді SIGEX сервисі көреді.';

  @override
  String get documentsSigningConsent => 'Түсіндім, келісім беремін';

  @override
  String documentsSigningOwner(String name) {
    return 'Қолтаңба иесі: $name';
  }

  @override
  String get documentsOpenEgov => 'eGov mobile ашу';

  @override
  String get documentsOpenEgovBusiness => 'eGov Business ашу';

  @override
  String get documentsSigningWaiting => 'eGov mobile-де растаңыз';

  @override
  String get documentsSigningScanned => 'eGov mobile-де ашылды';

  @override
  String get documentsSigningLater =>
      'Қолданбаны жапсаңыз да, нәтиже сақталады.';

  @override
  String get documentsSigningOpenFailed =>
      'Қолданба ашылмады. QR-ды басқа телефонмен сканерлеңіз.';

  @override
  String get documentsSigningLinkFailed =>
      'Қолданба ашылмады. Оның орнатылғанын тексеріңіз.';

  @override
  String get documentsSigningQr => 'Басқа телефонға арналған QR';

  @override
  String get documentsSigningOffline =>
      'Байланыс жоқ. Өзіміз қайта тексереміз.';

  @override
  String get documentsSigningSigned => 'Құжатқа қол қойылды';

  @override
  String get documentsBindingSigned => 'ЭЦҚ жіберілді';

  @override
  String get documentsSigningCancelled => 'eGov mobile-де тоқтатылды';

  @override
  String get documentsSigningExpired => 'Уақыт бітті';

  @override
  String get documentsSigningFailed => 'Қолтаңба қабылданбады';

  @override
  String get documentsSigningAgain => 'Қайта бастау';

  @override
  String get documentsSigningBusy => 'Алдымен басталған қол қоюды аяқтаңыз';

  @override
  String get documentsSigningContinue => 'Жалғастыру';

  @override
  String get documentsSigningUnfinished => 'Қол қою аяқталмады';

  @override
  String get documentsBindingUnfinished => 'ЭЦҚ байланыстыру аяқталмады';

  @override
  String get documentsErrorForm => 'Жіберу мүмкін емес';

  @override
  String get documentsErrorEcpNotBound =>
      'ЭЦҚ байланыстырылмаған немесе тексеруді күтуде';

  @override
  String get documentsErrorEcpRejected =>
      'Басқа ЭЦҚ-мен қол қойылды, ол есептелмеді';

  @override
  String get documentsErrorCardNotReady => 'Әлі бәрі қол қойған жоқ';

  @override
  String get documentsErrorAlreadySigned => 'Сіз бұл құжатқа қол қойғансыз';

  @override
  String get documentsErrorNotYourTurn => 'Алдымен басқалар қол қояды';

  @override
  String get documentsErrorClosed => 'Құжат жабылған';

  @override
  String get documentsErrorComplete =>
      'Құжатқа бәрі қол қойды, қайтарып алуға болмайды';

  @override
  String get documentsErrorChanged =>
      'Файл бүлінген. Университетке хабарлаңыз.';

  @override
  String get documentsErrorFileMissing => 'Файл жоқ. Университетке хабарлаңыз.';

  @override
  String get documentsErrorReason => 'Себептің ұзындығын тексеріңіз';

  @override
  String get documentsErrorRequestClosed =>
      'Беру мерзімі өтті немесе баға әлі жоқ';

  @override
  String get documentsErrorRequestExists => 'Мұндай өтініш берілген';

  @override
  String get documentsErrorRequestPending =>
      'Осы емтихан бойынша басқа өтініш әлі қаралуда';

  @override
  String get documentsErrorRequestTooMany =>
      'Алдымен басталған өтініштерге қол қойыңыз немесе қайтарып алыңыз';

  @override
  String get documentsErrorTemplate =>
      'Өтініш жарияланбаған. Оқу бөліміне хабарласыңыз.';

  @override
  String get documentsErrorRateLimited => 'Тым жиі. Бір минут күтіңіз.';

  @override
  String get documentsErrorNotFound => 'Табылмады';

  @override
  String get documentsErrorForbidden => 'Рұқсат жоқ';

  @override
  String get documentsErrorTemporary => 'Құжаттар уақытша қолжетімсіз';

  @override
  String get documentsErrorGeneric => 'Болмады. Қайталап көріңіз.';
}
