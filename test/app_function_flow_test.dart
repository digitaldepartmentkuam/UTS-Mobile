import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/admissions/documents/data/applicant_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/admissions/application/application/admissions_draft_providers.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/admission_notice_dialog.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_status_screen.dart';
import 'package:flutter_application_1/features/admissions/calendar/application/public_calendar_providers.dart';
import 'package:flutter_application_1/features/admissions/calendar/presentation/admission_calendar_screen.dart';
import 'package:flutter_application_1/features/admissions/contacts/application/campus_contacts_provider.dart';
import 'package:flutter_application_1/features/admissions/contacts/data/campus_contacts.dart';
import 'package:flutter_application_1/features/admissions/contacts/presentation/contacts_screen.dart';
import 'package:flutter_application_1/features/admissions/documents/presentation/documents_screen.dart';
import 'package:flutter_application_1/features/admissions/dormitory/application/dormitory_providers.dart';
import 'package:flutter_application_1/features/admissions/dormitory/presentation/dormitory_screen.dart';
import 'package:flutter_application_1/features/admissions/faq/application/faq_providers.dart';
import 'package:flutter_application_1/features/admissions/faq/presentation/faq_screen.dart';
import 'package:flutter_application_1/features/admissions/presentation/admissions_home_screen.dart';
import 'package:flutter_application_1/features/admissions/presentation/applicant_card_metrics.dart';
import 'package:flutter_application_1/features/admissions/programs/application/program_providers.dart';
import 'package:flutter_application_1/features/admissions/programs/presentation/programs_screen.dart';
import 'package:flutter_application_1/features/admissions/account/application/applicant_account_controller.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';
import 'package:flutter_application_1/features/admissions/content/application/public_content_providers.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';
import 'package:flutter_application_1/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/support/presentation/support_hub_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_link.dart';

import 'admissions/draft_fixture.dart';
import 'app_lock/lock_fixture.dart';
import 'support/notifications_fakes.dart';

class _NoApplicantAccount extends ApplicantAccountController {
  @override
  Future<ApplicantAccount?> build() async => null;
}

class _UnauthenticatedAuth extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();

  @override
  Future<void> checkSession() async {}
}

class _PendingDraft extends MemoryAdmissionsDraftRepository {
  final result = Completer<AdmissionsDraft>();
  bool reading = false;

  @override
  Future<AdmissionsDraft> read() {
    reading = true;
    return result.future;
  }
}

class _HomeCarousel implements PublicContentRepository {
  @override
  Future<List<PublicContentItem>> carousel({required String language}) async =>
      const [];
}

class _RussianLocaleNotifier extends LocaleNotifier {
  @override
  Locale? build() => const Locale('ru');
}

ServerApplication _stored(String status) =>
    ServerApplication('secret', <String, dynamic>{
      'application': <String, dynamic>{
        'number': 'APP-1',
        'programmeName': 'Педагогика',
        'status': status,
        'submittedAt': '2026-12-08T10:00:00Z',
      },
      'card': ApplicantPersonalCard().toJson(),
      'contractReviewed': true,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'a new guest push opens without waiting for a route from the old session',
    (tester) async {
      final draft = _PendingDraft();
      final container = ProviderContainer(
        overrides: [
          localeProvider.overrideWith(_RussianLocaleNotifier.new),
          authStateProvider.overrideWith(_UnauthenticatedAuth.new),
          appLockRepositoryProvider.overrideWithValue(FakeLockRepository()),
          admissionsDraftRepositoryProvider.overrideWithValue(draft),
          publicContentRepositoryProvider.overrideWithValue(_HomeCarousel()),
          pushGatewayProvider.overrideWithValue(
            FakePushGateway(available: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const UtsApp()),
      );
      await tester.pumpAndSettle();

      final navigation = container.read(
        notificationNavigationProvider.notifier,
      );
      navigation.request(const InboxTarget());
      await tester.pump();
      expect(draft.reading, isTrue);

      final sessions = container.read(sessionCoordinatorProvider);
      sessions.advance(sessions.generation);
      navigation.request(const SupportTarget());
      await tester.pumpAndSettle();
      final login = find.byType(LoginScreen);
      expect(login, findsOneWidget);
      expect(
        tester.widget<LoginScreen>(login).initialNotificationTarget,
        isA<SupportTarget>(),
      );
      expect(appNavigatorKey.currentState!.canPop(), isTrue);

      draft.result.complete(AdmissionsDraft(history: [_stored('submitted')]));
      await tester.pumpAndSettle();
      expect(find.byType(ApplicationStatusScreen), findsNothing);
      expect(
        tester.widget<LoginScreen>(login).initialNotificationTarget,
        isA<SupportTarget>(),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<LoginScreen>(login).initialNotificationTarget,
        isNull,
      );
      expect(appNavigatorKey.currentState!.canPop(), isFalse);
    },
  );

  group('unit: application rules', () {
    test('an empty card still has sixteen unfinished groups', () {
      final card = ApplicantPersonalCard();
      expect(card.completedGroups, hasLength(16));
      expect(card.remainingCount, 16);
      expect(card.isComplete, isFalse);
      expect(completePersonalCard().remainingCount, 0);
    });

    test('only a non-rejected history blocks a new application', () {
      expect(AdmissionsDraft().hasSubmittedApplication, isFalse);
      for (final status in ['submitted', 'accepted', 'awaiting_contact']) {
        expect(
          AdmissionsDraft(history: [_stored(status)]).hasSubmittedApplication,
          isTrue,
          reason: status,
        );
      }
      final rejected = AdmissionsDraft(history: [_stored('rejected')]);
      expect(rejected.hasSubmittedApplication, isFalse);
      expect(rejected.editable, isFalse);
      expect(rejected.copy(reapplying: true).editable, isTrue);
    });

    test('status tone, icon and badge stay distinct from the card surface', () {
      expect(admissionVisualTone('rejected'), AdmissionVisualTone.rejected);
      expect(admissionVisualTone('submitted'), AdmissionVisualTone.waiting);
      expect(admissionVisualTone('accepted'), AdmissionVisualTone.success);
      expect(
        admissionVisualTone('awaiting_contact'),
        AdmissionVisualTone.success,
      );
      expect(admissionStatusIcon('rejected'), Icons.close_rounded);
      expect(admissionStatusIcon('submitted'), Icons.schedule_outlined);
      expect(
        admissionStatusIcon('accepted'),
        Icons.check_circle_outline_rounded,
      );
      expect(
        admissionStatusAccent(AdmissionVisualTone.rejected),
        AppColors.error,
      );
      expect(
        admissionStatusContainer(AdmissionVisualTone.waiting),
        AppColors.warningContainer,
      );
      expect(
        admissionStatusContainer(AdmissionVisualTone.success),
        AppColors.successContainer,
      );
    });

    test('a locked draft explains the real reason', () async {
      final l = await AppLocalizations.delegate.load(const Locale('ru'));
      expect(admissionApplyBlock(l, AdmissionsDraft()), isNull);
      expect(
        admissionApplyBlock(
          l,
          AdmissionsDraft(history: [_stored('rejected')], reapplying: true),
        ),
        isNull,
      );

      final submitted = admissionApplyBlock(
        l,
        AdmissionsDraft(history: [_stored('submitted')]),
      )!;
      expect(submitted.title, l.admissionAlreadyCreatedTitle);
      expect(submitted.message, l.admissionAlreadyCreatedBody);

      final pending = admissionApplyBlock(
        l,
        AdmissionsDraft(pending: const {'requestId': 'same'}),
      )!;
      expect(pending.message, l.admissionPending);

      final rejected = admissionApplyBlock(
        l,
        AdmissionsDraft(history: [_stored('rejected')]),
      )!;
      expect(rejected.title, l.admissionRejected);
      expect(rejected.message, l.admissionRejectedBody);
    });
  });

  for (final (orientation, size, padding, keyboardHeight) in [
    (
      'portrait',
      const Size(390, 680),
      const FakeViewPadding(bottom: 34),
      220.0,
    ),
    (
      'landscape',
      const Size(680, 390),
      const FakeViewPadding(left: 36, top: 20, right: 28, bottom: 26),
      110.0,
    ),
  ]) {
    testWidgets(
      'admissions home clears the dock with keyboard ($orientation)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.padding = padding;
        tester.view.viewPadding = padding;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith(_UnauthenticatedAuth.new),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: AdmissionsHomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final list = find.byKey(const PageStorageKey('admissions-home-scroll'));
        final scrollable = find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(scrollable).position;
        final dock = find.byKey(const Key('admissions-navigation-bar'));
        final last = find.widgetWithText(
          ListTile,
          AppLocalizations.of(tester.element(list))!.supportHubFaqTitle,
        );

        Future<void> expectClearance() async {
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(
            tester.getTopLeft(dock).dy - tester.getBottomLeft(last).dy,
            closeTo(26, 1),
          );
          expect(last.hitTestable(), findsOneWidget);
        }

        await expectClearance();
        tester.view.padding = FakeViewPadding(
          left: padding.left,
          top: padding.top,
          right: padding.right,
        );
        tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomLeft(dock).dy,
          closeTo(size.height - keyboardHeight - 10, 1),
        );
        await expectClearance();
      },
    );
  }

  testWidgets(
    'end to end: login, every applicant section, and an empty application',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localeProvider.overrideWith(_RussianLocaleNotifier.new),
            faqProvider.overrideWith((ref) async => []),
            admissionsDraftRepositoryProvider.overrideWithValue(
              MemoryAdmissionsDraftRepository(),
            ),
            admissionsDraftProgramsProvider(1)
                .overrideWith((ref) async => draftCatalogPage()),
            programsProvider(1).overrideWith((ref) async => draftCatalogPage()),
            publicDocumentsProvider('bachelor').overrideWith((ref) async => []),
            admissionYearsProvider.overrideWith((ref) async => []),
            publicCalendarProvider(null).overrideWith((ref) async => []),
            applicantContractProvider.overrideWith((_) async => null),
            dormitoryBuildingsProvider.overrideWith((ref) async => []),
            campusContactsProvider.overrideWith(
              (ref) async => const CampusContacts(
                callCenter: null,
                phones: ['+7 700 000 00 00'],
                places: [],
              ),
            ),
            authStateProvider.overrideWith(_UnauthenticatedAuth.new),
            applicantAccountProvider.overrideWith(_NoApplicantAccount.new),
            publicContentRepositoryProvider.overrideWithValue(_HomeCarousel()),
            appLockRepositoryProvider.overrideWithValue(FakeLockRepository()),
          ],
          child: const UtsApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('auth-applicant-button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('admissions-navigation-bar')).hitTestable(),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('admissions-tab-applications')));
      await tester.pumpAndSettle();
      expect(find.text('Ознакомьтесь с договором'), findsOneWidget);
      expect(find.text('Осталось 16 полей'), findsOneWidget);
      expect(find.text('Осталось 3'), findsOneWidget);
      for (final key in const [
        'admission-program-card',
        'admission-personal-card',
        'admission-send-card',
      ]) {
        expect(
          tester.getSize(find.byKey(Key(key))).height,
          kApplicantCardHeight,
        );
      }
      final contract = find.byKey(const Key('admission-contract-card'));
      final surface = tester.widget<StudentGlassCard>(
        find.descendant(of: contract, matching: find.byType(StudentGlassCard)),
      );
      expect(surface.color, isNull);
      expect(surface.borderColor, isNull);
      expect(
        find.descendant(
          of: contract,
          matching: find.byIcon(Icons.check_circle_outline_rounded),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: find.byKey(const Key('admission-send-card')),
                matching: find.byIcon(Icons.chevron_right_rounded),
              ),
            )
            .color,
        AppColors.primary,
      );

      await tester.tap(find.byKey(const Key('admissions-tab-home')));
      await tester.pumpAndSettle();
      final homeCards = find.descendant(
        of: find.byKey(const PageStorageKey<String>('admissions-home-scroll')),
        matching: find.byType(StudentGlassCard),
      );
      expect(homeCards, findsNWidgets(6));
      for (var i = 0; i < 6; i++) {
        expect(tester.getSize(homeCards.at(i)).height, kApplicantCardHeight);
      }

      Future<void> open(String title, Type screen) async {
        await tester.scrollUntilVisible(
          find.text(title),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text(title).hitTestable());
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
        expect(
          find.byKey(const Key('admissions-navigation-bar')).hitTestable(),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsNothing);
      }

      await open('Образовательные программы', ProgramsScreen);
      await open('Календарь поступления', AdmissionCalendarScreen);
      await open('Необходимые документы', DocumentsScreen);

      await open('Общежитие', DormitoryScreen);

      await open('Контакты', ContactsScreen);
      await open('Частые вопросы', FaqScreen);
      await tester.tap(find.byKey(const Key('universal-header-back')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      // Exercise the public support route with the same signed-out session.
      Navigator.of(tester.element(find.byType(LoginScreen)))
          .push(supportRoute());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('support-hub-faq')), findsOneWidget);
      expect(find.byKey(const Key('support-hub-contacts')), findsOneWidget);
      final chat = find.byKey(const Key('support-hub-chat'));

      expect(chat, findsOneWidget);

      await tester.tap(chat);
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      expect(
        tester
            .widget<LoginScreen>(find.byType(LoginScreen))
            .initialNotificationTarget,
        isA<SupportTarget>(),
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(SupportHubScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );
}
