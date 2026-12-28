import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/notifications/application/notifications_providers.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_models.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';

import 'support/notifications_fakes.dart';

class _SlowRepository extends FakeNotificationsRepository {
  _SlowRepository({super.items});

  Completer<void>? holdList;
  Completer<void>? holdRead;
  Completer<void>? holdPrefs;

  @override
  Future<NotificationPrefs> savePrefs({
    Set<int>? muted,
    PushMode? pushMode,
    bool? quietEnabled,
    int? quietFrom,
    int? quietTo,
  }) async {
    await holdPrefs?.future;
    return super.savePrefs(
      muted: muted,
      pushMode: pushMode,
      quietEnabled: quietEnabled,
      quietFrom: quietFrom,
      quietTo: quietTo,
    );
  }

  @override
  Future<InboxPage> list({
    NotificationScope scope = NotificationScope.all,
    NotificationCategory? category,
    int page = 1,
    int pageSize = 30,
    required String lang,
  }) async {
    await holdList?.future;
    return super.list(
      scope: scope,
      category: category,
      page: page,
      pageSize: pageSize,
      lang: lang,
    );
  }

  @override
  Future<void> markRead(List<String> idsEnc) async {
    await holdRead?.future;
    return super.markRead(idsEnc);
  }
}

ProviderContainer _container(
  FakeNotificationsRepository repo, [
  FakePushGateway? gateway,
]) {
  final container = ProviderContainer(
    overrides: [
      notificationsRepositoryProvider.overrideWithValue(repo),
      notificationsLangProvider.overrideWithValue('ru'),
      pushGatewayProvider.overrideWithValue(gateway ?? FakePushGateway()),
      deviceIdentityProvider.overrideWithValue(FakeDeviceIdentity()),
      mobileDeviceInfoProvider.overrideWithValue(FakeDeviceInfo()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a push refreshes the open inbox and keeps the filters', () async {
    final repo = FakeNotificationsRepository(items: [sampleNotification('n1')]);
    final gateway = FakePushGateway();
    final c = _container(repo, gateway);
    c.listen(inboxProvider, (_, _) {});
    await c.read(pushControllerProvider.notifier).start();
    await pumpEventQueue();
    final inbox = c.read(inboxProvider.notifier);
    await inbox.setScope(NotificationScope.unread);
    await inbox.setCategory(NotificationCategory.fromId(7));

    for (final stream in [gateway.foreground, gateway.opened]) {
      final id = 'n${repo.items.length + 1}';
      repo.items = [...repo.items, sampleNotification(id)];
      stream.add(PushMessage(title: 'New', body: '', tag: id));
      await pumpEventQueue();

      final state = c.read(inboxProvider);
      expect(state.scope, NotificationScope.unread);
      expect(state.category?.id, 7);
      expect(state.items.map((n) => n.idEnc), contains(id));
    }
  });

  test('a push does not load an inbox that is not open', () async {
    final repo = FakeNotificationsRepository();
    final gateway = FakePushGateway();
    final c = _container(repo, gateway);
    await c.read(pushControllerProvider.notifier).start();
    gateway.foreground.add(const PushMessage(title: 'New', body: ''));
    await pumpEventQueue();
    expect(repo.listQueries, isEmpty);
  });

  // An unhandled asynchronous error fails these tests by itself.
  test('closing the inbox before the list arrives is harmless', () async {
    final repo = _SlowRepository()..holdList = Completer<void>();
    final c = _container(repo);
    final open = c.listen(inboxProvider, (_, _) {});
    await pumpEventQueue();
    open.close();
    await pumpEventQueue();
    expect(c.exists(inboxProvider), isFalse);
    repo.holdList!.complete();
    await pumpEventQueue();
  });

  for (final fails in [false, true]) {
    test('closing the settings during a ${fails ? 'failed ' : ''}save is '
        'harmless', () async {
      final repo = _SlowRepository();
      final c = _container(repo);
      final open = c.listen(notificationPrefsProvider, (_, _) {});
      await c.read(notificationPrefsProvider.future);
      final hold = repo.holdPrefs = Completer<void>();
      final saved = c
          .read(notificationPrefsProvider.notifier)
          .setPushMode(PushMode.off);
      open.close();
      await pumpEventQueue();
      expect(c.exists(notificationPrefsProvider), isFalse);
      repo.failPrefs = fails;
      hold.complete();
      expect(await saved, !fails);
    });
  }

  test('closing the inbox during "read" still refreshes the badge', () async {
    final item = sampleNotification('n1');
    final repo = _SlowRepository(items: [item]);
    final c = _container(repo);
    c.listen(unreadCountProvider, (_, _) {});
    final open = c.listen(inboxProvider, (_, _) {});
    await pumpEventQueue();
    expect(c.read(unreadCountProvider).value?.unread, 1);

    repo.holdRead = Completer<void>();
    final read = c.read(inboxProvider.notifier).markRead(item);
    open.close();
    await pumpEventQueue();
    repo.holdRead!.complete();
    await read;
    await pumpEventQueue();

    expect(c.read(unreadCountProvider).value?.unread, 0);
    expect(c.exists(inboxProvider), isFalse);
  });
}
