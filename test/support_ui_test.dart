import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/app/app_login_routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_link.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';
import 'package:flutter_application_1/features/support/domain/support_models.dart';
import 'package:flutter_application_1/features/support/domain/support_repository.dart';
import 'package:flutter_application_1/features/support/presentation/support_chat_screen.dart';
import 'package:flutter_application_1/features/support/presentation/support_entry_button.dart';
import 'package:flutter_application_1/features/support/presentation/support_hub_screen.dart';

import 'support/support_fakes.dart';

class _SignedIn extends AuthController {
  _SignedIn(this.role);
  final String role;
  @override
  AuthState build() =>
      AuthState.authenticated(AuthUser(userType: role, username: 'person'));
}

class _SignedOut extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();

  @override
  Future<void> checkSession() async {}
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  required FakeSupportRepository repo,
  bool signedIn = true,
  String role = 'STUDENT',
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('ru'),
}) async {
  var n = 0;
  await tester.pumpWidget(
    ProviderScope(
      // Replacing the fixture must dispose the old chat and its polling timer.
      key: UniqueKey(),
      overrides: [
        authStateProvider.overrideWith(
          signedIn ? () => _SignedIn(role) : _SignedOut.new,
        ),
        supportRepositoryProvider.overrideWithValue(repo),
        supportPollIntervalProvider.overrideWithValue(const Duration(days: 1)),
        supportClientIdProvider.overrideWithValue(
          () => 'client${(++n).toString().padLeft(4, '0')}',
        ),
        notificationsLangProvider.overrideWithValue('ru'),
      ],
      child: MaterialApp(
        builder: (_, child) => AppLoginRoutes(child: child!),
        locale: locale,
        theme: ThemeData(brightness: brightness),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

FakeSupportRepository _chat({
  int unread = 0,
  SupportStatus status = SupportStatus.pending,
  SupportState? state,
}) => FakeSupportRepository(
  stateValue: state,
  conversation: supportConversation(status: status, unread: unread),
  lines: [
    serverLine('m1', SupportSender.person, 'Как получить справку?', minute: 0),
    serverLine('m2', SupportSender.system, 'Мы отвечаем с 9 до 18', minute: 1),
    serverLine(
      'm3',
      SupportSender.operator,
      'Закажите её в личном кабинете',
      minute: 2,
    ),
  ],
);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('support-composer')), text);
  await tester.pump();
}

void main() {
  testWidgets('Guest chat proposes login and preserves the support target', (
    tester,
  ) async {
    final repo = _chat();
    final nested = GlobalKey<NavigatorState>();
    await _pump(
      tester,
      NavigatorPopHandler<Object?>(
        onPopWithResult: (result) => nested.currentState!.pop(result),
        child: Navigator(
          key: nested,
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => const SupportHubScreen()),
        ),
      ),
      repo: repo,
      signedIn: false,
    );
    await tester.tap(find.byKey(const Key('support-hub-chat')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<LoginScreen>(find.byType(LoginScreen))
          .initialNotificationTarget,
      isA<SupportTarget>(),
    );
    expect(nested.currentState!.canPop(), isTrue);
    final login = tester.element(find.byType(LoginScreen));
    expect(Navigator.of(login, rootNavigator: true).canPop(), isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(SupportHubScreen), findsOneWidget);
    expect(repo.stateCalls, 0);
    expect(repo.threadCursors, isEmpty);
  });

  for (final locale in ['ru', 'kk', 'en']) {
    for (final brightness in Brightness.values) {
      testWidgets('Applicant uses shared chat $locale $brightness', (
        tester,
      ) async {
        final repo = _chat(unread: 2);
        await _pump(
          tester,
          const SupportHubScreen(),
          repo: repo,
          role: 'APPLICANT',
          locale: Locale(locale),
          brightness: brightness,
        );
        expect(find.text('2'), findsOneWidget);
        await tester.tap(find.byKey(const Key('support-hub-chat')));
        await tester.pumpAndSettle();
        expect(find.byType(SupportChatScreen), findsOneWidget);
        expect(repo.reads, isNotEmpty);
        await _type(tester, 'Applicant question');
        await tester.tap(find.byKey(const Key('support-send')));
        await tester.pumpAndSettle();
        expect(repo.sends.single.text, 'Applicant question');
        expect(find.text('Applicant question'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  group('hub', () {
    testWidgets(
      'a signed-in person sees the FAQ, the chat with its badge, the phone and the hours',
      (tester) async {
        final repo = _chat(unread: 2);
        await _pump(tester, const SupportHubScreen(), repo: repo);

        expect(find.text('Служба поддержки'), findsOneWidget);
        expect(find.byKey(const Key('support-hub-faq')), findsOneWidget);
        expect(find.text('Написать в поддержку'), findsOneWidget);
        expect(find.text('2'), findsOneWidget); // the unread badge
        expect(find.text('+7 700 000 00 00'), findsOneWidget);
        expect(find.text('Часы работы: Пн–Пт 9:00–18:00'), findsOneWidget);
        expect(find.byKey(const Key('support-hub-contacts')), findsNothing);
      },
    );

    testWidgets('a switched-off chat is said so on its tile', (tester) async {
      final repo = _chat(state: supportState(enabled: false));
      await _pump(tester, const SupportHubScreen(), repo: repo);
      expect(find.text('Чат временно недоступен'), findsOneWidget);
    });

    testWidgets('without a phone there is no call tile', (tester) async {
      final repo = _chat(
        state: supportState(phone: '', hours: ''),
      );
      await _pump(tester, const SupportHubScreen(), repo: repo);
      expect(find.byKey(const Key('support-hub-call')), findsNothing);
      expect(find.byKey(const Key('support-hub-hours')), findsNothing);
    });

    testWidgets(
      'someone not signed in gets the questions and the contacts, and the server is not asked',
      (tester) async {
        final repo = _chat();
        await _pump(
          tester,
          const SupportHubScreen(),
          repo: repo,
          signedIn: false,
        );

        expect(find.byKey(const Key('support-hub-faq')), findsOneWidget);
        expect(find.byKey(const Key('support-hub-contacts')), findsOneWidget);
        expect(
          find.text('Войдите в аккаунт, чтобы написать в поддержку'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('support-hub-chat')), findsOneWidget);
        expect(repo.stateCalls, 0);
      },
    );

    testWidgets(
      'when the settings cannot be loaded the chat tile is still there',
      (tester) async {
        final repo = _chat()
          ..stateFailure = const SupportFailure(
            kind: SupportFailureKind.network,
          );
        await _pump(tester, const SupportHubScreen(), repo: repo);
        expect(find.byKey(const Key('support-hub-chat')), findsOneWidget);
        expect(
          find.text('Не удалось загрузить данные поддержки'),
          findsOneWidget,
        );
      },
    );

    testWidgets('the chat tile opens the chat', (tester) async {
      await _pump(tester, const SupportHubScreen(), repo: _chat());
      await tester.tap(find.byKey(const Key('support-hub-chat')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('support-composer')), findsOneWidget);
    });

    testWidgets('the same screens in Kazakh and English', (tester) async {
      await _pump(
        tester,
        const SupportHubScreen(),
        repo: _chat(),
        locale: const Locale('kk'),
      );
      expect(find.text('Қолдау қызметіне жазу'), findsOneWidget);
      await _pump(
        tester,
        const SupportHubScreen(),
        repo: _chat(),
        locale: const Locale('en'),
      );
      expect(find.text('Message support'), findsOneWidget);
    });
  });

  group('entry button', () {
    testWidgets('shows how many replies are unread and opens the hub', (
      tester,
    ) async {
      await _pump(
        tester,
        const Scaffold(body: Center(child: SupportEntryButton())),
        repo: _chat(unread: 3),
      );
      expect(find.byKey(const Key('support-entry')), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('support-entry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('support-hub-faq')), findsOneWidget);
    });

    testWidgets(
      'no badge when nothing is unread or when the number cannot be had',
      (tester) async {
        await _pump(
          tester,
          const Scaffold(body: Center(child: SupportEntryButton())),
          repo: _chat(),
        );
        expect(find.byType(Badge), findsOneWidget);
        expect(
          tester.widget<Badge>(find.byType(Badge)).isLabelVisible,
          isFalse,
        );

        final broken = _chat(unread: 5)
          ..stateFailure = const SupportFailure(
            kind: SupportFailureKind.network,
          );
        await _pump(
          tester,
          const Scaffold(body: Center(child: SupportEntryButton())),
          repo: broken,
        );
        expect(
          tester.widget<Badge>(find.byType(Badge)).isLabelVisible,
          isFalse,
        );
        expect(
          find.byKey(const Key('support-entry')),
          findsOneWidget,
        ); // still works
      },
    );
  });

  group('chat', () {
    testWidgets('shows the person\'s lines, support\'s and the auto-reply', (
      tester,
    ) async {
      await _pump(
        tester,
        const SupportChatScreen(signedOut: SupportHubScreen()),
        repo: _chat(),
      );

      expect(find.text('Как получить справку?'), findsOneWidget);
      expect(find.text('Закажите её в личном кабинете'), findsOneWidget);
      expect(find.text('Автоответ: Мы отвечаем с 9 до 18'), findsOneWidget);
      expect(
        find.text('Поддержка'),
        findsOneWidget,
      ); // the label over support's line
      // Their own line on the right, support's on the left.
      final mine = tester.getCenter(find.text('Как получить справку?')).dx;
      final theirs = tester
          .getCenter(find.text('Закажите её в личном кабинете'))
          .dx;
      expect(mine, greaterThan(theirs));
    });

    testWidgets('nothing written yet: an invitation and the working hours', (
      tester,
    ) async {
      await _pump(
        tester,
        const SupportChatScreen(signedOut: SupportHubScreen()),
        repo: FakeSupportRepository(),
      );
      expect(
        find.text('Напишите нам — сотрудник ответит в рабочее время'),
        findsOneWidget,
      );
      expect(find.text('Часы работы: Пн–Пт 9:00–18:00'), findsOneWidget);
    });

    testWidgets('sending needs text; the line appears and the box empties', (
      tester,
    ) async {
      final repo = _chat();
      await _pump(
        tester,
        const SupportChatScreen(signedOut: SupportHubScreen()),
        repo: repo,
      );

      final send = find.byKey(const Key('support-send'));
      expect(tester.widget<IconButton>(send).onPressed, isNull);
      await _type(tester, '   ');
      expect(tester.widget<IconButton>(send).onPressed, isNull);

      await _type(tester, 'Спасибо, а сколько ждать?');
      expect(tester.widget<IconButton>(send).onPressed, isNotNull);
      await tester.tap(send);
      await tester.pumpAndSettle();

      expect(find.text('Спасибо, а сколько ждать?'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('support-composer')))
            .controller!
            .text,
        isEmpty,
      );
      expect(repo.sends.single.text, 'Спасибо, а сколько ждать?');
    });

    testWidgets('what was written is shown as text, never as markup', (
      tester,
    ) async {
      final repo = _chat();
      await _pump(
        tester,
        const SupportChatScreen(signedOut: SupportHubScreen()),
        repo: repo,
      );
      await _type(tester, '<b>жирный</b> & <script>x()</script>');
      await tester.tap(find.byKey(const Key('support-send')));
      await tester.pumpAndSettle();
      expect(find.text('<b>жирный</b> & <script>x()</script>'), findsOneWidget);
    });

    testWidgets(
      'a line that did not go stays with "Повторить", which sends it again',
      (tester) async {
        final repo = _chat()
          ..sendFailures.add(
            const SupportFailure(kind: SupportFailureKind.network),
          );
        await _pump(
          tester,
          const SupportChatScreen(signedOut: SupportHubScreen()),
          repo: repo,
        );

        await _type(tester, 'Алло');
        await tester.tap(find.byKey(const Key('support-send')));
        await tester.pumpAndSettle();
        expect(find.text('Не отправлено'), findsOneWidget);
        expect(find.byKey(const Key('support-retry')), findsOneWidget);
        expect(find.byKey(const Key('support-send-error')), findsOneWidget);

        await tester.tap(find.byKey(const Key('support-retry')));
        await tester.pumpAndSettle();

        expect(find.text('Не отправлено'), findsNothing);
        expect(find.byKey(const Key('support-send-error')), findsNothing);
        expect(find.text('Алло'), findsOneWidget);
        expect(
          repo.sends.map((s) => s.clientId).toSet(),
          hasLength(1),
        ); // the same id both times
      },
    );

    testWidgets('"too fast" and "invalid text" are told in words', (
      tester,
    ) async {
      final repo = _chat()
        ..sendFailures.addAll([
          const SupportFailure(
            kind: SupportFailureKind.rateLimited,
            retryAfter: Duration(seconds: 30),
          ),
          const SupportFailure(kind: SupportFailureKind.invalidText),
        ]);
      await _pump(
        tester,
        const SupportChatScreen(signedOut: SupportHubScreen()),
        repo: repo,
      );

      await _type(tester, 'раз');
      await tester.tap(find.byKey(const Key('support-send')));
      await tester.pumpAndSettle();
      expect(
        find.text('Слишком часто. Подождите немного и повторите.'),
        findsOneWidget,
      );

      await _type(tester, 'два');
      await tester.tap(find.byKey(const Key('support-send')));
      await tester.pumpAndSettle();
      expect(
        find.text('Проверьте сообщение: оно пустое или слишком длинное.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'a closed conversation says so and the next line starts a new one',
      (tester) async {
        final repo = _chat(status: SupportStatus.closed);
        await _pump(
          tester,
          const SupportChatScreen(signedOut: SupportHubScreen()),
          repo: repo,
        );

        expect(
          find.text(
            'Обращение завершено. Новое сообщение начнёт новое обращение.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('support-menu')),
          findsNothing,
        ); // nothing left to end

        await _type(tester, 'Новый вопрос');
        await tester.tap(find.byKey(const Key('support-send')));
        await tester.pumpAndSettle();

        expect(find.text('Новый вопрос'), findsOneWidget);
        expect(
          find.text('Как получить справку?'),
          findsNothing,
        ); // the old conversation is not mixed in
        expect(
          find.text(
            'Обращение завершено. Новое сообщение начнёт новое обращение.',
          ),
          findsNothing,
        );
      },
    );

    testWidgets('ending the conversation asks first', (tester) async {
      final repo = _chat();
      await _pump(
        tester,
        const SupportChatScreen(signedOut: SupportHubScreen()),
        repo: repo,
      );

      await tester.tap(find.byKey(const Key('support-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-end')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Завершить обращение? Вы сможете написать снова — начнётся новое.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(repo.closes, 0);

      await tester.tap(find.byKey(const Key('support-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-end')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-end-confirm')));
      await tester.pumpAndSettle();

      expect(repo.closes, 1);
      expect(
        find.text(
          'Обращение завершено. Новое сообщение начнёт новое обращение.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a switched-off chat shows the phone instead of the box', (
      tester,
    ) async {
      final repo = _chat(state: supportState(enabled: false));
      await _pump(
        tester,
        const SupportChatScreen(signedOut: SupportHubScreen()),
        repo: repo,
      );

      expect(find.byKey(const Key('support-off')), findsOneWidget);
      expect(find.text('+7 700 000 00 00'), findsOneWidget);
      expect(find.byKey(const Key('support-composer')), findsNothing);
      expect(
        find.text('Как получить справку?'),
        findsOneWidget,
      ); // the history is still readable
    });

    testWidgets(
      'a conversation that cannot be loaded says so and can be reloaded',
      (tester) async {
        final repo = _chat()
          ..threadFailures.add(
            const SupportFailure(kind: SupportFailureKind.network),
          );
        await _pump(
          tester,
          const SupportChatScreen(signedOut: SupportHubScreen()),
          repo: repo,
        );

        expect(find.byKey(const Key('support-load-failed')), findsOneWidget);
        expect(find.text('Не удалось загрузить переписку'), findsOneWidget);

        await tester.tap(find.byKey(const Key('support-load-retry')));
        await tester.pumpAndSettle();
        expect(find.text('Как получить справку?'), findsOneWidget);
      },
    );

    testWidgets(
      'an expired session asks to sign in again, with no pointless retry',
      (tester) async {
        final repo = _chat()
          ..threadFailures.add(
            const SupportFailure(
              kind: SupportFailureKind.unauthorized,
              statusCode: 401,
            ),
          );
        await _pump(
          tester,
          const SupportChatScreen(signedOut: SupportHubScreen()),
          repo: repo,
        );

        expect(find.text('Войдите в аккаунт заново.'), findsOneWidget);
        expect(find.byKey(const Key('support-load-retry')), findsNothing);
      },
    );
  });
}
