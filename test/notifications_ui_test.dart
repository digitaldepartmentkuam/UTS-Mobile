import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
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
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/features/notifications/presentation/notification_category_ui.dart';

import 'support/notifications_fakes.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget home, {
  required FakeNotificationsRepository repo,
  FakePushGateway? gateway,
  bool startPush = false,
  Locale locale = const Locale('ru'),
  Brightness brightness = Brightness.light,
  double textScale = 1,
  bool disableAnimations = false,
  EdgeInsets safePadding = EdgeInsets.zero,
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
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
            padding: safePadding,
            viewPadding: safePadding,
          ),
          child: child!,
        ),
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

  testWidgets(
    'cards use standard borders and announce read state without labels',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        Scaffold(
          body: Column(
            children: [
              for (final item in [
                sampleNotification('new', title: 'New', text: ''),
                sampleNotification(
                  'read',
                  title: 'Seen',
                  text: '',
                  read: true,
                  high: true,
                ),
                sampleNotification(
                  'urgent',
                  title: 'Alert',
                  text: '',
                  read: true,
                  emergency: true,
                ),
              ])
                NotificationTile(
                  key: ValueKey(item.idEnc),
                  item: item,
                  onTap: () {},
                ),
            ],
          ),
        ),
        repo: FakeNotificationsRepository(),
        locale: const Locale('en'),
      );
      for (final card in tester.widgetList<StudentGlassCard>(
        find.byType(StudentGlassCard),
      )) {
        expect(card.borderColor, isNull);
      }
      final unread = tester.widget<StudentGlassCard>(
        find.descendant(
          of: find.byKey(const ValueKey('new')),
          matching: find.byType(StudentGlassCard),
        ),
      );
      expect(unread.color, AppColors.primaryContainer.withValues(alpha: .62));
      expect(find.byKey(const Key('notification-unread-dot')), findsOneWidget);
      expect(find.text('Read'), findsNothing);
      expect(find.text('Unread'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Unread')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Read')), findsWidgets);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.warning_amber_rounded)).color,
        AppColors.error,
      );
      semantics.dispose();
    },
  );

  test(
    'sorting compares instants across offsets and preserves equal-time order',
    () {
      final items = [
        sampleNotification(
          'older',
          at: DateTime.parse('2026-12-14T00:30:00+05:00'),
        ),
        sampleNotification(
          'newer',
          at: DateTime.parse('2026-12-13T23:30:00-02:00'),
        ),
        sampleNotification('same', at: DateTime.parse('2026-12-14T01:30:00Z')),
      ];
      expect(notificationsNewestFirst(items).map((n) => n.idEnc), [
        'newer',
        'same',
        'older',
      ]);
      expect(items.first.idEnc, 'older');
    },
  );

  testWidgets(
    'shuffled notices have chronological groups without repeated days',
    (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      final repo = FakeNotificationsRepository(
        items: [
          sampleNotification(
            'early',
            title: 'Early',
            text: '',
            at: today.add(const Duration(hours: 1)).toUtc(),
          ),
          sampleNotification(
            'old',
            title: 'Old',
            text: '',
            at: DateUtils.addDaysToDate(today, -1).toUtc(),
          ),
          sampleNotification(
            'late',
            title: 'Late',
            text: '',
            at: today.add(const Duration(hours: 12)).toUtc(),
          ),
        ],
      );
      await _pump(
        tester,
        const NotificationsScreen(),
        repo: repo,
        locale: const Locale('en'),
      );
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Late')).dy,
        lessThan(tester.getTopLeft(find.text('Early')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Early')).dy,
        lessThan(tester.getTopLeft(find.text('Old')).dy),
      );
    },
  );

  for (final language in ['ru', 'kk', 'en']) {
    testWidgets('settings clear the dock at 320dp and 200% ($language)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final prefs = defaultPrefs(muted: {9});
      final repo = FakeNotificationsRepository(prefs: prefs);
      await _pump(
        tester,
        Builder(
          builder: (context) => Stack(
            children: [
              FloatingGlassDock.positionedContent(
                child: const NotificationSettingsScreen(),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: FloatingGlassDock.bottomOffset(context),
                child: FloatingGlassDock(
                  tabs: [
                    GlassDockTab(
                      label: 'Home',
                      icon: (color, _) =>
                          Icon(Icons.home_outlined, color: color),
                    ),
                    GlassDockTab(
                      label: 'Study',
                      icon: (color, _) =>
                          Icon(Icons.school_outlined, color: color),
                    ),
                  ],
                  selectedIndex: 0,
                  onSelected: (_) {},
                ),
              ),
            ],
          ),
        ),
        repo: repo,
        locale: Locale(language),
        textScale: 2,
        safePadding: const EdgeInsets.only(top: 24, bottom: 34),
      );
      final list = find.descendant(
        of: find.byKey(const Key('notification-settings-list')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(list).position;
      for (var i = 0; i < 6; i++) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
      }
      final last = find.byKey(const Key('notification-quiet-to'));
      expect(
        tester.getSize(last).width,
        tester.getSize(find.byKey(const Key('notification-quiet-from'))).width,
      );
      final timeStyle = tester.widget<Text>(find.text('08:00')).style!;
      expect(timeStyle.fontSize, 24);
      expect(timeStyle.fontWeight, FontWeight.w600);
      expect(
        tester.getBottomLeft(last).dy,
        lessThan(tester.getTopLeft(find.byType(FloatingGlassDock)).dy),
      );
      expect(last.hitTestable(), findsOneWidget);
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'filter last row clears safe area at 320dp and 200% ($language)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 680));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await _pump(
          tester,
          const NotificationsScreen(),
          repo: FakeNotificationsRepository(),
          locale: Locale(language),
          textScale: 2,
          safePadding: const EdgeInsets.only(top: 24, bottom: 34),
        );
        await tester.tap(
          find.byKey(const Key('notifications-category-filter')),
        );
        await tester.pumpAndSettle();
        final list = find.descendant(
          of: find.byKey(const Key('notification-category-list')),
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(list).position;
        final handle = find.byKey(
          const Key('notification-sections-drag-handle'),
        );
        final heading = find.text(
          lookupAppLocalizations(Locale(language)).notificationsSections,
        );
        final handleRect = tester.getRect(handle);
        final headingRect = tester.getRect(heading);
        final viewport = find.byKey(const Key('notification-category-list'));
        final inkSurface = tester.widget<Material>(
          find.ancestor(of: viewport, matching: find.byType(Material)).first,
        );
        expect(inkSurface.clipBehavior, Clip.hardEdge);
        final sheetCard = find
            .ancestor(of: viewport, matching: find.byType(StudentGlassCard))
            .first;
        expect(tester.getSize(sheetCard).height, lessThanOrEqualTo(680 * .85));
        expect(tester.getTopLeft(sheetCard).dy, greaterThanOrEqualTo(24));
        for (var i = 0; i < 6; i++) {
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
        }
        expect(tester.getRect(handle), handleRect);
        expect(tester.getRect(heading), headingRect);
        expect(
          tester.getTopLeft(viewport).dy,
          greaterThanOrEqualTo(headingRect.bottom),
        );
        final last = find.byKey(const Key('notification-category-13'));
        expect(tester.getBottomLeft(last).dy, lessThanOrEqualTo(680 - 34));
        expect(last.hitTestable(), findsOneWidget);
        expect(
          find.descendant(
            of: last,
            matching: find.byIcon(Icons.support_agent_outlined),
          ),
          findsOneWidget,
        );
        await tester.tap(last);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('notification-category-list')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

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
        await tester.binding.setSurfaceSize(const Size(800, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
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
      'section selection, dismissal and clearing preserve the unread scope',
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

        final sections = find.byKey(const Key('notifications-category-filter'));
        final clear = find.byKey(const Key('notifications-clear-category'));
        final sheet = find.byKey(const Key('notification-category-list'));
        final timetable = find.byKey(const Key('notification-category-7'));
        final allSections = find.byKey(const Key('notification-category--1'));
        final sheetScroll = find.descendant(
          of: sheet,
          matching: find.byType(Scrollable),
        );

        final queriesBeforeDismiss = repo.listQueries.length;
        await tester.tap(sections);
        await tester.pumpAndSettle();
        expect(tester.widget<ListTile>(allSections).selected, isTrue);
        expect(tester.getSize(allSections).height, kMinInteractiveDimension);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(clear, findsNothing);
        expect(repo.listQueries, hasLength(queriesBeforeDismiss));

        await tester.tap(sections);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          timetable.hitTestable(),
          100,
          scrollable: sheetScroll,
        );
        await tester.tap(timetable);
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(clear, findsOneWidget);
        expect(find.text('Сабақ кестесі'), findsWidgets);
        expect(repo.listQueries.last.category, NotificationCategory.timetable);
        expect(repo.listQueries.last.scope, NotificationScope.unread);

        await tester.tap(sections);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          timetable.hitTestable(),
          100,
          scrollable: sheetScroll,
        );
        expect(tester.widget<ListTile>(timetable).selected, isTrue);
        expect(
          find.descendant(of: timetable, matching: find.byIcon(Icons.check)),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          allSections.hitTestable(),
          -100,
          scrollable: sheetScroll,
        );
        await tester.tap(allSections);
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(clear, findsNothing);
        expect(repo.listQueries.last.category, isNull);
        expect(repo.listQueries.last.scope, NotificationScope.unread);

        await tester.tap(sections);
        await tester.pumpAndSettle();
        final lastSection = find.byKey(const Key('notification-category-13'));
        await tester.scrollUntilVisible(
          lastSection.hitTestable(),
          100,
          scrollable: sheetScroll,
        );
        await tester.tap(lastSection);
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(repo.listQueries.last.category, NotificationCategory.support);
        expect(
          tester.getTopLeft(clear).dy,
          greaterThan(tester.getBottomLeft(sections).dy),
        );
        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(clear, findsNothing);
        expect(repo.listQueries.last.category, isNull);
        expect(repo.listQueries.last.scope, NotificationScope.unread);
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

    testWidgets('empty results distinguish unread and section filters', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository(
        items: [sampleNotification('a', read: true)],
      );
      final container = await _pump(
        tester,
        const NotificationsScreen(),
        repo: repo,
      );
      await tester.tap(find.byKey(const Key('notifications-filter-unread')));
      await tester.pumpAndSettle();
      expect(find.text('Непрочитанных уведомлений нет'), findsOneWidget);
      expect(find.byType(NotificationTile), findsNothing);

      await container
          .read(inboxProvider.notifier)
          .setCategory(NotificationCategory.events);
      await tester.pumpAndSettle();
      expect(find.text('В этом разделе нет уведомлений'), findsOneWidget);
      expect(find.byType(NotificationTile), findsNothing);
    });

    testWidgets('loads the next page when scrolled to the end', (tester) async {
      final today = DateTime.now();
      final repo = FakeNotificationsRepository(
        items: [
          for (var i = 0; i < 45; i++)
            sampleNotification('n$i', title: 'Уведомление $i', at: today),
        ],
      );
      await _pump(tester, const NotificationsScreen(), repo: repo);
      expect(repo.listQueries.map((q) => q.page), [1]);
      expect(find.text('Сегодня'), findsOneWidget);

      final scrollable = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(repo.listQueries.map((q) => q.page), contains(2));
      await tester.scrollUntilVisible(
        find.text('Уведомление 30'),
        140,
        scrollable: scrollable,
      );
      expect(find.text('Сегодня'), findsNothing);
      // The second page is really appended: its last item can be scrolled to.
      await tester.scrollUntilVisible(
        find.text('Уведомление 44'),
        500,
        // The list itself (the filter row above it also scrolls, horizontally).
        scrollable: scrollable,
      );
      expect(find.text('Уведомление 44'), findsOneWidget);
    });

    testWidgets('groups local dates and includes the year for older notices', (
      tester,
    ) async {
      final now = DateTime.now();
      final yesterday = DateUtils.addDaysToDate(now, -1);
      final repo = FakeNotificationsRepository(
        items: [
          sampleNotification('today', title: 'Today notice', at: now.toUtc()),
          sampleNotification(
            'yesterday',
            title: 'Earlier notice',
            at: yesterday.toUtc(),
          ),
          sampleNotification(
            'old',
            title: 'Old notice',
            at: DateTime(now.year - 1, 8, 11, 12),
          ),
        ],
      );
      await _pump(
        tester,
        const NotificationsScreen(),
        repo: repo,
        locale: const Locale('en'),
      );
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('August 11, ${now.year - 1}'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Today')).dy,
        lessThan(tester.getTopLeft(find.text('Today notice')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Yesterday')).dy,
        lessThan(tester.getTopLeft(find.text('Earlier notice')).dy),
      );
    });

    for (final (language, size, brightness) in [
      for (final language in ['ru', 'kk', 'en'])
        for (final brightness in Brightness.values)
          (language, const Size(320, 680), brightness),
      ('en', const Size(640, 320), Brightness.dark),
    ]) {
      testWidgets(
        'fits $language filters and full content at 200% on $size ($brightness)',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final l10n = lookupAppLocalizations(Locale(language));
          final title = List.filled(4, l10n.notificationsTitle).join(' ');
          const messageDate = '11.12.2026';
          final message =
              '$messageDate ${List.filled(24, l10n.notificationsMarkAllRead).join(' ')}';
          final repo = FakeNotificationsRepository(
            items: [
              sampleNotification(
                'long',
                title: title,
                text: message,
                from: title,
                emergency: true,
                at: DateTime(2026, 12, 11, 14, 23),
              ),
            ],
          );
          await _pump(
            tester,
            Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () =>
                      Navigator.of(context).push(notificationsRoute()),
                  child: const Text('Open'),
                ),
              ),
            ),
            repo: repo,
            locale: Locale(language),
            brightness: brightness,
            textScale: 2,
            disableAnimations: true,
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          final heading = find.text(l10n.notificationsTitle);
          expect(tester.getCenter(heading).dx, closeTo(size.width / 2, 1));
          final back = find.byKey(const Key('universal-header-back'));
          final markRead = find.byKey(const Key('notifications-mark-all-read'));
          expect(
            tester.getRect(heading).overlaps(tester.getRect(back)),
            isFalse,
          );
          expect(
            tester.getRect(heading).overlaps(tester.getRect(markRead)),
            isFalse,
          );
          expect(find.byType(StudentGlassCard), findsOneWidget);
          expect(tester.widget<Text>(find.text(message)).maxLines, isNull);
          expect(find.text('14:23'), findsOneWidget);
          expect(find.text('$messageDate 14:23'), findsNothing);

          final category = find.byKey(
            const Key('notifications-category-filter'),
          );
          final all = find.byKey(const Key('notifications-filter-all'));
          final unread = find.byKey(const Key('notifications-filter-unread'));
          for (final scope in [all, unread]) {
            expect(
              tester.getCenter(scope).dy,
              closeTo(tester.getCenter(category).dy, 1),
            );
          }
          expect(find.byType(SingleChildScrollView), findsNothing);
          expect(tester.getRect(all).overlaps(tester.getRect(unread)), isFalse);
          expect(
            tester.getRect(unread).overlaps(tester.getRect(category)),
            isFalse,
          );
          expect(
            tester.getRect(category).right,
            lessThanOrEqualTo(size.width - 16),
          );
          await tester.tap(category);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'opening the sections sheet',
          );
          expect(find.text(l10n.notificationsSections), findsOneWidget);
          expect(find.text(l10n.notificationsAllSections), findsOneWidget);
          final sheet = find.byKey(const Key('notification-category-list'));
          final scheme = Theme.of(tester.element(sheet)).colorScheme;
          final dark = brightness == Brightness.dark;
          final surface = tester.widget<StudentGlassCard>(
            find.ancestor(of: sheet, matching: find.byType(StudentGlassCard)),
          );
          expect(
            surface.color,
            dark ? scheme.surfaceContainerHigh : AppColors.background,
          );
          final handle = find.byKey(
            const Key('notification-sections-drag-handle'),
          );
          expect(tester.getSize(handle), const Size(40, 4));
          final decoration =
              tester.widget<Container>(handle).decoration as BoxDecoration;
          expect(
            decoration.color,
            dark ? scheme.outline : AppColors.dragHandle,
          );
          expect(
            tester.getBottomLeft(handle).dy,
            lessThan(
              tester.getTopLeft(find.text(l10n.notificationsSections)).dy,
            ),
          );
          expect(
            tester
                .getSize(find.byKey(const Key('notification-category--1')))
                .height,
            greaterThanOrEqualTo(kMinInteractiveDimension),
          );
          final lastSection = find.byKey(const Key('notification-category-13'));
          await tester.scrollUntilVisible(
            lastSection.hitTestable(),
            150,
            scrollable: find.descendant(
              of: sheet,
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'scrolling the sections sheet',
          );
          await tester.tap(lastSection);
          await tester.pumpAndSettle();
          expect(sheet, findsNothing);
          expect(
            find.byKey(const Key('notifications-clear-category')),
            findsOneWidget,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: 'applying the section filter',
          );
        },
      );
    }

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

        for (final id in [3, 4, 5, 6, 7, 8, 0, 1, 2, 10, 11, 12, 9]) {
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.byKey(Key('notification-section-$id')).hitTestable(),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(
            find.byKey(Key('notification-section-$id'), skipOffstage: false),
            findsOneWidget,
            reason: 'section $id',
          );
        }
        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-section-1')).hitTestable(),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        final events = tester.widget<SwitchListTile>(
          find.byKey(const Key('notification-section-1'), skipOffstage: false),
        );
        expect(events.value, isFalse); // muted
        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-section-9')).hitTestable(),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final account = tester.widget<ListTile>(
          find.byKey(const Key('notification-section-9'), skipOffstage: false),
        );
        expect(account.enabled, isTrue);
        expect(account.onTap, isNull);
        expect(
          find.descendant(
            of: find.byKey(const Key('notification-section-9')),
            matching: find.byIcon(Icons.lock_outline),
          ),
          findsOneWidget,
        );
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
          support.hitTestable(),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(support, findsOneWidget);
        final tile = tester.widget<ListTile>(support);
        expect(tile.enabled, isTrue);
        expect(tile.onTap, isNull);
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

      await tester.scrollUntilVisible(
        find.byKey(const Key('notification-section-1')).hitTestable(),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('notification-section-1')));
      await tester.pumpAndSettle();

      expect(repo.savedPrefs.single.muted, {1});
      expect(repo.prefs.muted, {1});
    });

    testWidgets('a failed save reverts the switch and says so', (tester) async {
      final repo = FakeNotificationsRepository();
      await _pump(tester, const NotificationSettingsScreen(), repo: repo);
      repo.failPrefs = true;

      await tester.scrollUntilVisible(
        find.byKey(const Key('notification-section-1')).hitTestable(),
        200,
        scrollable: find.byType(Scrollable).first,
      );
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
          find.byKey(const Key('notification-mode-digest')).hitTestable(),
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
          find.byKey(const Key('notification-quiet-switch')).hitTestable(),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('notification-quiet-switch')));
        await tester.pumpAndSettle();
        expect(repo.savedPrefs.last.quietEnabled, isTrue);
        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-quiet-from')).hitTestable(),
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
          find.byKey(const Key('notification-device-switch')).hitTestable(),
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
        find.byKey(const Key('notification-test-push')).hitTestable(),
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
          find.byKey(const Key('notification-push-unavailable')).hitTestable(),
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
        gateway: FakePushGateway(
          permissionState: PushPermission.denied,
          promptResult: PushPermission.denied,
        ),
        startPush: true,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('notification-push-denied')).hitTestable(),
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
        final gateway = FakePushGateway(
          permissionState: PushPermission.denied,
          promptResult: PushPermission.denied,
        );
        await _pump(
          tester,
          const NotificationSettingsScreen(),
          repo: repo,
          gateway: gateway,
          startPush: true,
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-open-settings')).hitTestable(),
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
        final gateway = FakePushGateway(
          permissionState: PushPermission.denied,
          promptResult: PushPermission.denied,
        );
        await _pump(
          tester,
          const NotificationSettingsScreen(),
          repo: repo,
          gateway: gateway,
          startPush: true,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('notification-device-switch')).hitTestable(),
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
