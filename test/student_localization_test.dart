import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/syllabus/data/syllabus_dto.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_failure.dart';
import 'package:flutter_application_1/features/student/profile/data/person_card_dto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_summary_screen.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_card_forms.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_detail_screens.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_labels.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_material_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_application_1/core/constants/app_storage_keys.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';

import 'syllabus/syllabus_fixture.dart';
import 'helpers/localized_app.dart';

class _Card extends PersonCardController {
  @override
  Future<PersonCard> build() async => PersonCardDto.fromJson({
    'state': 'Incomplete',
    'can': {'editContacts': true},
    'personal': {'firstNameLatin': 'Ali', 'sex': 'Male'},
  });
}

class _References extends ScheduleReferencesController {
  @override
  Future<ScheduleReferences> build() async => const ScheduleReferences();
}

class _LoginTextState extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();

  @override
  Future<void> checkSession() async {}
}

class _StudentAuthState extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    AuthUser(
      userType: 'STUDENT',
      username: 'test_student',
      fullName: 'Test Student',
      phoneNumber: '77000000000',
    ),
  );

  @override
  Future<void> checkSession() async {}
}

Widget _app(Locale locale, Widget home, {bool authenticated = false}) =>
    ProviderScope(
      overrides: [
        personCardProvider.overrideWith(_Card.new),
        cardListsProvider.overrideWith((ref) async => {}),
        scheduleReferencesProvider.overrideWith(_References.new),
        authStateProvider.overrideWith(
          authenticated ? _StudentAuthState.new : _LoginTextState.new,
        ),
        syllabusDetailsProvider('test').overrideWith(
          (ref) async => SyllabusDetailsDto.fromJson(syntheticSyllabusData()),
        ),
        myAttendanceSummaryProvider('term').overrideWith(
          (ref) async => const MyAttendanceSummary(
            termIdEnc: 'term',
            subjects: [],
            absences: [],
          ),
        ),
      ],
      child: localizedTestApp(locale: locale, home: home),
    );

void main() {
  test(
    'a saved startup locale cannot overwrite an in-session choice',
    () async {
      SharedPreferences.setMockInitialValues({AppStorageKeys.locale: 'ru'});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(localeProvider.notifier);
      final restoring = notifier.loadLocale();
      await notifier.changeLocale(const Locale('kk'));
      await restoring;
      expect(container.read(localeProvider), const Locale('kk'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppStorageKeys.locale), 'kk');
    },
  );

  for (final language in ['ru', 'kk', 'en']) {
    final locale = Locale(language);
    final l10n = lookupAppLocalizations(locale);

    test('fixed codes and profile errors use $language', () {
      expect(l10n.authRetryAfter(12), contains('12'));
      expect(l10n.authRecoveryRequired, isNotEmpty);
      expect(l10n.authSessionNotFound, isNotEmpty);
      expect(l10n.authUnknownDevice, isNotEmpty);
      expect(sexLabels(l10n).keys, {'Male', 'Female'});
      expect(sexLabels(l10n)['Male'], l10n.studentUiMale);
      expect(documentKindLabels(l10n)['Passport'], l10n.studentUiPassport);
      expect(relativeKindLabels(l10n)['Mother'], l10n.studentUiMother);
      expect(cardStateLabels(l10n)['Verified'], l10n.studentUiVerifiedRecord);
      expect(languageLabels(l10n)['Kazakh'], l10n.studentUiKazakh);
      expect(
        labelOf(sexLabels(l10n), 'unrecognized-code'),
        'unrecognized-code',
      );
      expect(
        cardFailureText(
          const PersonCardFailure(PersonCardFailureType.iinInvalid),
          l10n,
        ),
        l10n.studentUiInvalidIin,
      );
      expect(
        cardFailureText(
          const PersonCardFailure(
            PersonCardFailureType.invalid,
            fields: {'birthDate': 'server detail'},
          ),
          l10n,
        ),
        l10n.studentUiInvalidFields(cardFieldLabels(l10n)['birthDate']!),
      );
    });

    for (final screen in <(Widget, String)>[
      (const ProfilePersonalDataScreen(), l10n.studentUiPersonalData),
      (const ProfileDocumentScreen(), l10n.studentUiIdentityDocument),
      (const ProfileContactsScreen(), l10n.studentUiContacts),
      (const ProfileStudyScreen(), l10n.studentUiStudy),
    ]) {
      testWidgets('profile ${screen.$1.runtimeType} uses $language', (
        tester,
      ) async {
        await tester.pumpWidget(_app(locale, screen.$1));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(screen.$2),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('login texts and validators use $language', (tester) async {
      await tester.pumpWidget(_app(locale, const LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text(l10n.studentUiLoginTitle), findsOneWidget);
      await tester.tap(find.text(l10n.studentUiSignIn));
      await tester.pump();
      expect(find.text(l10n.studentUiEnterUsername), findsOneWidget);
      expect(find.text(l10n.studentUiEnterPassword), findsOneWidget);
    });

    testWidgets('contact dialog localizes relationship codes in $language', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(locale, const ProfileContactsScreen(), authenticated: true),
      );

      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(l10n.studentUiAddContactPerson),
        300,
      );
      await tester.tap(find.text(l10n.studentUiAddContactPerson));
      await tester.pumpAndSettle();
      expect(find.text(l10n.studentUiNewContactPerson), findsOneWidget);
      expect(find.text(l10n.studentUiRelationship), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('schedule labels and formatting use $language', (tester) async {
      final session = TimetableSessionDto.tryFromJson({
        'sessionID_Enc': 'class-1',
        'date': '2026-12-15',
        'timeStart': '13:05',
        'timeEnd': '14:00',
        'state': 1,
        'subjectID_Enc': 'subject-1',
        'activityType': 0,
      })!;
      await tester.pumpWidget(
        _app(
          locale,
          Scaffold(
            body: ListView(
              children: [
                LessonCard(
                  session: session,
                  references: const AsyncData(ScheduleReferences()),
                  onTap: () {},
                ),
                Builder(
                  builder: (context) => Text(
                    '${localizedNumber(context, 1.5)} / ${localizedDate(context, '2026-12-15')}',
                    key: const Key('localized-formats'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.studentUiSubjectNameMissing), findsOneWidget);
      expect(find.text(l10n.studentUiLessonCancelled), findsOneWidget);
      final context = tester.element(
        find.byKey(const Key('localized-formats')),
      );
      expect(studentLessonType(context, 0), l10n.studentUiLecture);
      expect(studentTermName(context, '2'), l10n.studentUiSemesterNumber('2'));
      expect(localizedNumber(context, 1.5), language == 'en' ? '1.5' : '1,5');
      expect(
        localizedTime(context, '13:05'),
        language == 'en' ? '1:05 PM' : '13:05',
      );
      expect(
        localizedDate(context, 'arbitrary server text'),
        'arbitrary server text',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('syllabus and attendance use $language', (tester) async {
      await tester.pumpWidget(
        _app(
          locale,
          const SyllabusDetailsScreen(
            syllabusId: 'test',
            subject: 'Сервер атауы / Server title',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(l10n.studentUiGeneralInfo), findsOneWidget);
      expect(find.text(l10n.studentUiCreditCount(5)), findsOneWidget);
      expect(find.text('Сервер атауы / Server title'), findsWidgets);
      await tester.pumpWidget(
        _app(
          locale,
          const Scaffold(body: AttendanceSummaryScreen(termIdEnc: 'term')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.attendanceRate), findsOneWidget);
      expect(find.text(l10n.attendanceExcusedCount), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('long learning material fits narrow screen in $language', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(340, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final topic = SyllabusTopicDto.fromJson({
        'title': 'Ұзақ тақырып / A long subject title ' * 5,
        'activityType': 0,
        'weekFrom': 2,
      });
      await tester.pumpWidget(
        _app(locale, SyllabusMaterialScreen(topic: topic, activityType: 0)),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.studentUiLessonMaterial), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  test('Russian credit and subject counts use ICU plural', () {
    final ru = lookupAppLocalizations(const Locale('ru'));
    expect(ru.studentUiCreditCount(1), '1 кредит');
    expect(ru.studentUiCreditCount(2), '2 кредита');
    expect(ru.studentUiCreditCount(5), '5 кредитов');
    expect(ru.studentUiCreditCount(21), '21 кредит');
    expect(ru.studentUiDisciplineCount(1), '1 дисциплина');
    expect(ru.studentUiDisciplineCount(12), '12 дисциплин');
  });

  testWidgets('locale switches update existing profile and are persisted', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        personCardProvider.overrideWith(_Card.new),
        cardListsProvider.overrideWith((ref) async => {}),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeProvider) ?? const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ProfilePersonalDataScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final language in ['kk', 'en', 'ru']) {
      await container
          .read(localeProvider.notifier)
          .changeLocale(Locale(language));
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(Locale(language));
      expect(find.text(l10n.studentUiPersonalData), findsWidgets);
      final reloaded = ProviderContainer();
      await reloaded.read(localeProvider.notifier).loadLocale();
      expect(reloaded.read(localeProvider), Locale(language));
      reloaded.dispose();
    }
  });
}
