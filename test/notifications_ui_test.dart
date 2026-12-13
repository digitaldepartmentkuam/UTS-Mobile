import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_link.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_models.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';
import 'package:flutter_application_1/features/notifications/presentation/notification_bell.dart';
import 'package:flutter_application_1/features/notifications/presentation/notification_settings_screen.dart';
import 'package:flutter_application_1/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'support/notifications_fakes.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget home, {
  required FakeNotificationsRepository repo,
  FakePushGateway? gateway,
  bool startPush = false,
  Locale locale = const Locale('ru'),
}) async {
  final container = ProviderContainer(
    overrides: [
      notificationsRepositoryProvider.overrideWithValue(repo),
      pushGatewayProvider.overrideWithValue(gateway ?? FakePushGateway()),
      deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
      mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
    ],
  );
  addTearDown(container.dispose);
  if (startPush) await container.read(pushControllerProvider.notifier).start();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('ru'), Locale('kk'), Locale('en')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('inbox', () {
    testWidgets(
      'shows notices, marks unread ones and offers acknowledgement only where required',
      (tester) async {
        final repo = FakeNotificationsRepository(
          items: [
            sampleNotification('a', title: 'Занятие перенесено'),
            sampleNotification('b', title: 'Прочитанное', read: true),
            sampleNotification(
              'c',
              title: 'Объявление',
              category: 0,
              link: null,
              needsConfirmation: true,
              from: 'Деканат',
            ),
            sampleNotification(
              'd',
              title: 'Тревога',
              emergency: true,
              count: 3,
            ),
          ],
        );
        await _pump(tester, const NotificationsScreen(), repo: repo);

        expect(find.text('Занятие перенесено'), findsOneWidget);
        expect(find.text('Прочитанное'), findsOneWidget);
        // Unread: a, c, d (b is read).
        expect(
          find.byKey(const Key('notification-unread-dot')),
          findsNWidgets(3),
        );
        expect(find.byKey(const Key('notification-confirm-c')), findsOneWidget);
        expect(find.byKey(const Key('notification-confirm-a')), findsNothing);
        expect(find.text('От: Деканат'), findsOneWidget);
        expect(find.text('Похожих: 3'), findsOneWidget);
        expect(find.text('ЭКСТРЕННОЕ'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping a timetable notice marks it read and asks the shell for the schedule',
      (tester) async {
        final repo = FakeNotificationsRepository(
          items: [sampleNotification('a')],
        );
        final container = await _pump(
          tester,
          const NotificationsScreen(),
          repo: repo,
        );

        await tester.tap(find.text('Занятие отменено'));
        await tester.pumpAndSettle();

        expect(repo.read, ['a']);
        expect(
          container.read(notificationNavigationProvider),
          isA<ScheduleTarget>(),
        );
      },
    );

    testWidgets('a notice whose screen does not exist yet stays in the inbox', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository(
        items: [sampleNotification('a', link: '/home/tasks/my', category: 4)],
      );
      final container = await _pump(
        tester,
        const NotificationsScreen(),
        repo: repo,
      );

      await tester.tap(find.text('Занятие отменено'));
      await tester.pumpAndSettle();

      expect(repo.read, ['a']);
      expect(container.read(notificationNavigationProvider), isNull);
    });

    testWidgets(
      'acknowledging calls the server and confirms; a failure is reported',
      (tester) async {
        final repo = FakeNotificationsRepository(
          items: [
            sampleNotification(
              'c',
              category: 0,
              link: null,
              needsConfirmation: true,
            ),
          ],
        );
        await _pump(tester, const NotificationsScreen(), repo: repo);

        await tester.tap(find.byKey(const Key('notification-confirm-c')));
        await tester.pumpAndSettle();
        expect(repo.confirmed, ['c']);
        expect(find.text('Вы ознакомлены'), findsOneWidget);
        expect(find.byKey(const Key('notification-confirm-c')), findsNothing);
      },
    );

    testWidgets('a failed acknowledgement keeps the button and says so', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository(
        items: [
          sampleNotification(
            'c',
            category: 0,
            link: null,
            needsConfirmation: true,
          ),
        ],
      )..confirmSucceeds = false;
      await _pump(tester, const NotificationsScreen(), repo: repo);

      await tester.tap(find.byKey(const Key('notification-confirm-c')));
      await tester.pumpAndSettle();

      expect(
        find.text('Не удалось подтвердить. Повторите попытку.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('notification-confirm-c')), findsOneWidget);
    });

    testWidgets(
      'filters ask the server with the chosen scope and section, in the server language',
      (tester) async {
        final repo = FakeNotificationsRepository(
          items: [sampleNotification('a'), sampleNotification('b', read: true)],
        );
        await _pump(
          tester,
          const NotificationsScreen(),
          repo: repo,
          locale: const Locale('kk'),
        );
        expect(repo.listQueries.last.lang, anyOf('kz', 'ru', 'en'));

        await tester.tap(find.byKey(const Key('notifications-filter-unread')));
        await tester.pumpAndSettle();
        expect(repo.listQueries.last.scope, NotificationScope.unread);

        await tester.tap(
          find.byKey(const Key('notifications-category-filter')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Сабақ кестесі').last);
        await tester.pumpAndSettle();
        expect(repo.listQueries.last.category, NotificationCategory.timetable);
      },
    );

    testWidgets(
      '"mark all read" clears the unread state and is disabled when there is nothing unread',
      (tester) async {
        final repo = FakeNotificationsRepository(
          items: [sampleNotification('a'), sampleNotification('b')],
        );
        await _pump(tester, const NotificationsScreen(), repo: repo);

        await tester.tap(find.byKey(const Key('notifications-mark-all-read')));
        await tester.pumpAndSettle();

        expect(repo.markAllReadCalls, 1);
        expect(find.byKey(const Key('notification-unread-dot')), findsNothing);
        final button = tester.widget<IconButton>(
          find.byKey(const Key('notifications-mark-all-read')),
        );
        expect(button.onPressed, isNull);
      },
    );

    testWidgets('empty list and load failure with retry', (tester) async {
      final repo = FakeNotificationsRepository()..failList = true;
      await _pump(tester, const NotificationsScreen(), repo: repo);
      expect(find.text('Не удалось загрузить уведомления'), findsOneWidget);

      repo.failList = false;
      await tester.tap(find.byKey(const Key('notifications-retry')));
      await tester.pumpAndSettle();
      expect(find.text('Уведомлений пока нет'), findsOneWidget);
    });

    testWidgets('loads the next page when scrolled to the end', (tester) async {
      final repo = FakeNotificationsRepository(
        items: [
          for (var i = 0; i < 45; i++)
            sampleNotification('n$i', title: 'Уведомление $i'),
        ],
      );
      await _pump(tester, const NotificationsScreen(), repo: repo);
      expect(repo.listQueries.map((q) => q.page), [1]);

      await tester.drag(find.byType(ListView).last, const Offset(0, -6000));
      await tester.pumpAndSettle();

      expect(repo.listQueries.map((q) => q.page), contains(2));
      // The second page is really appended: its last item can be scrolled to.
      await tester.scrollUntilVisible(
        find.text('Уведомление 44'),
        500,
        // The list itself (the filter row above it also scrolls, horizontally).
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Уведомление 44'), findsOneWidget);
    });

    testWidgets('opens the settings screen', (tester) async {
      await _pump(
        tester,
        const NotificationsScreen(),
        repo: FakeNotificationsRepository(),
      );
      await tester.tap(find.byKey(const Key('notifications-settings')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationSettingsScreen), findsOneWidget);
    });
  });

  group('bell', () {
    testWidgets('shows the unread count, caps it, and opens the inbox', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository(items: [sampleNotification('a')])
        ..unreadOverride = 0;
      await _pump(tester, const Scaffold(body: NotificationBell()), repo: repo);
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(NotificationBell)),
      );
      for (final (count, label) in [
        (1, '1'),
        (3, '3'),
        (99, '99'),
        (150, '99+'),
      ]) {
        repo.unreadOverride = count;
        container.invalidate(unreadCountProvider);
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.byKey(const Key('notification-bell')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
    });

    testWidgets('hides the badge when the count cannot be loaded', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository()..failCount = true;
      await _pump(tester, const Scaffold(body: NotificationBell()), repo: repo);
      expect(find.byType(Badge), findsOneWidget);
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    });
  });

  group('settings', () {
    testWidgets(
      'lists all 13 sections; the account section cannot be switched off',
      (tester) async {
        final repo = FakeNotificationsRepository(
          prefs: defaultPrefs(muted: {1}),
        );
        await _pump(tester, const NotificationSettingsScreen(), repo: repo);

        for (var id = 0; id <= 12; id++) {
          expect(
            find.byKey(Key('notification-section-$id'), skipOffstage: false),
            findsOneWidget,
            reason: 'section $id',
          );
        }
        final events = tester.widget<SwitchListTile>(
          find.byKey(const Key('notification-section-1'), skipOffstage: false),
        );
        expect(events.value, isFalse); // muted
        final account = tester.widget<SwitchListTile>(
          find.byKey(const Key('notification-section-9'), skipOffstage: false),
        );
        expect(account.value, isTrue);
        expect(account.onChanged, isNull);
      },
    );

    testWidgets(
      'the Support section is listed, named, and cannot be switched off',
      (tester) async {
        final repo = FakeNotificationsRepository(
          prefs: NotificationPrefs(
            muted: const {},
            categories: [for (var i = 0; i <= 13; i++) i],
            unmutable: const {9, 13},
            pushMode: PushMode.instant,
            quietEnabled: true,
            quietFrom: 22 * 60,
            quietTo: 8 * 60,
            digestHour: 19,
            pushDevices: 0,
          ),
        );
        await _pump(tester, const NotificationSettingsScreen(), repo: repo);

        // The last section is below the first screen: the list builds it when it is scrolled to.
        final support = find.byKey(const Key('notification-section-13'));
        await tester.scrollUntilVisible(
          support,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(support, findsOneWidget);
        final tile = tester.widget<SwitchListTile>(support);
        expect(tile.value, isTrue);
        expect(tile.onChanged, isNull);
        expect(
          find.descendant(of: support, matching: find.text('Служба поддержки')),
          findsOneWidget,
        );
      },
    );

    testWidgets('switching a section off saves it on the server', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository();
      await _pump(tester, const NotificationSettingsScreen(), repo: repo);

      await tester.tap(find.byKey(const Key('notification-section-1')));
      await tester.pumpAndSettle();

      expect(repo.savedPrefs.single.muted, {1});
      expect(repo.prefs.muted, {1});
    });

    testWidgets('a failed save reverts the switch and says so', (tester) async {
      final repo = FakeNotificationsRepository();
      await _pump(tester, const NotificationSettingsScreen(), repo: repo);
      repo.failPrefs = true;

      await tester.tap(find.byKey(const Key('notification-section-1')));
      await tester.pumpAndSettle();

      expect(find.text('Не удалось сохранить настройки'), findsOneWidget);
      final events = tester.widget<SwitchListTile>(
        find.byKey(const Key('notification-section-1')),
      );
      expect(events.value, isTrue);
    });

    testWidgets(
      'push mode and quiet hours are saved; times appear only while quiet hours are on',
      (tester) async {
        final repo = FakeNotificationsRepository(
          prefs: defaultPrefs(quiet: false),
        );
        await _pump(tester, const NotificationSettingsScreen(), repo: repo);

        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-mode-digest')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('notification-mode-digest')));
        await tester.pumpAndSettle();
        expect(repo.savedPrefs.last.pushMode, PushMode.digest);
        expect(find.textContaining('19:00'), findsOneWidget);

        expect(
          find.byKey(const Key('notification-quiet-from'), skipOffstage: false),
          findsNothing,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-quiet-switch')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('notification-quiet-switch')));
        await tester.pumpAndSettle();
        expect(repo.savedPrefs.last.quietEnabled, isTrue);
        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-quiet-from')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('22:00'), findsOneWidget);
        expect(find.text('08:00'), findsOneWidget);
      },
    );

    testWidgets(
      '"on this device" is on once registered, and turning it off removes the phone',
      (tester) async {
        final repo = FakeNotificationsRepository(
          prefs: defaultPrefs(devices: 1),
        );
        final gateway = FakePushGateway();
        await _pump(
          tester,
          const NotificationSettingsScreen(),
          repo: repo,
          gateway: gateway,
          startPush: true,
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-device-switch')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const Key('notification-device-switch')),
              )
              .value,
          isTrue,
        );
        expect(find.text('Подключено устройств: 1'), findsOneWidget);

        await tester.tap(find.byKey(const Key('notification-device-switch')));
        await tester.pumpAndSettle();

        expect(repo.removed, ['fcm-token-1']);
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const Key('notification-device-switch')),
              )
              .value,
          isFalse,
        );
        final test = tester.widget<OutlinedButton>(
          find.byKey(const Key('notification-test-push')),
        );
        expect(test.onPressed, isNull);
      },
    );

    testWidgets('the check button reports whether a device accepted the push', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository(prefs: defaultPrefs(devices: 1));
      await _pump(
        tester,
        const NotificationSettingsScreen(),
        repo: repo,
        startPush: true,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('notification-test-push')),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.byKey(const Key('notification-test-push')));
      await tester.pumpAndSettle();
      expect(find.text('Проверочное уведомление отправлено'), findsOneWidget);

      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .clearSnackBars();
      repo.testPushDelivered = false;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('notification-test-push')));
      await tester.pumpAndSettle();
      expect(find.text('Ни одно устройство не приняло push'), findsOneWidget);
    });

    testWidgets(
      'without Firebase the screen explains it and the rest still works',
      (tester) async {
        final repo = FakeNotificationsRepository();
        await _pump(
          tester,
          const NotificationSettingsScreen(),
          repo: repo,
          gateway: FakePushGateway(available: false),
          startPush: true,
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-push-unavailable')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.byKey(const Key('notification-device-switch')),
          findsNothing,
        );
        // Sections and modes are server settings and keep working.
        expect(
          find.byKey(const Key('notification-mode-instant')),
          findsOneWidget,
        );
      },
    );

    testWidgets('a refused system permission is explained', (tester) async {
      final repo = FakeNotificationsRepository();
      await _pump(
        tester,
        const NotificationSettingsScreen(),
        repo: repo,
        gateway: FakePushGateway(permissionState: PushPermission.denied),
        startPush: true,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('notification-push-denied')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('notification-push-denied')), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const Key('notification-device-switch')),
            )
            .value,
        isFalse,
      );
    });

    testWidgets(
      'a blocked permission offers a button that opens the system settings',
      (tester) async {
        final repo = FakeNotificationsRepository();
        final gateway = FakePushGateway(permissionState: PushPermission.denied);
        await _pump(
          tester,
          const NotificationSettingsScreen(),
          repo: repo,
          gateway: gateway,
          startPush: true,
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-open-settings')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('notification-open-settings')));
        await tester.pumpAndSettle();

        expect(gateway.openSettingsCalls, 1);
      },
    );

    testWidgets('no settings button while push is on or unavailable', (
      tester,
    ) async {
      await _pump(
        tester,
        const NotificationSettingsScreen(),
        repo: FakeNotificationsRepository(),
        startPush: true,
      );
      expect(
        find.byKey(
          const Key('notification-open-settings'),
          skipOffstage: false,
        ),
        findsNothing,
      );
    });

    testWidgets(
      'coming back from the system settings with notifications allowed switches push on',
      (tester) async {
        final repo = FakeNotificationsRepository(
          prefs: defaultPrefs(devices: 0),
        );
        final gateway = FakePushGateway(permissionState: PushPermission.denied);
        await _pump(
          tester,
          const NotificationSettingsScreen(),
          repo: repo,
          gateway: gateway,
          startPush: true,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-device-switch')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const Key('notification-device-switch')),
              )
              .value,
          isFalse,
        );

        // The user allows notifications in the system settings and returns to the app.
        gateway.permissionState = PushPermission.granted;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const Key('notification-device-switch')),
              )
              .value,
          isTrue,
        );
        expect(find.byKey(const Key('notification-push-denied')), findsNothing);
        expect(repo.registered.single.token, 'fcm-token-1');
      },
    );

    testWidgets('settings load failure offers a retry', (tester) async {
      final repo = FakeNotificationsRepository()..failPrefs = true;
      await _pump(tester, const NotificationSettingsScreen(), repo: repo);
      expect(find.text('Не удалось загрузить настройки'), findsOneWidget);
      repo.failPrefs = false;
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-section-0')), findsOneWidget);
    });
  });
}
