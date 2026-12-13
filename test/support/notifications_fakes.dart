import 'dart:async';

import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_models.dart';
import 'package:flutter_application_1/features/notifications/domain/notifications_repository.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';

/// Scriptable push transport: no Firebase involved.
class FakePushGateway implements PushGateway {
  FakePushGateway({
    this.available = true,
    this.permissionState = PushPermission.granted,
    this.promptResult = PushPermission.granted,
    this.currentToken = 'fcm-token-1',
    this.initial,
  });

  bool available;
  PushPermission permissionState;
  PushPermission promptResult;
  String? currentToken;
  PushMessage? initial;

  /// Simulates Firebase failing on the early lookups (the real gateway turns timeouts into these).
  bool initialMessageThrows = false;

  int initializeCalls = 0;
  int requestPermissionCalls = 0;
  int deleteTokenCalls = 0;
  int openSettingsCalls = 0;

  final refresh = StreamController<String>.broadcast();
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();

  @override
  String get platform => 'android';

  @override
  Future<bool> initialize() async {
    initializeCalls++;
    return available;
  }

  @override
  Future<PushPermission> permission() async => permissionState;

  @override
  Future<PushPermission> requestPermission() async {
    requestPermissionCalls++;
    permissionState = promptResult;
    return promptResult;
  }

  @override
  Future<String?> token() async => currentToken;

  @override
  Future<void> deleteToken() async {
    deleteTokenCalls++;
    currentToken = null;
  }

  @override
  Stream<String> get tokenRefreshes => refresh.stream;

  @override
  Stream<PushMessage> get foregroundMessages => foreground.stream;

  @override
  Stream<PushMessage> get openedMessages => opened.stream;

  @override
  Future<PushMessage?> initialMessage() async {
    if (initialMessageThrows) throw TimeoutException('slow Firebase');
    return initial;
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCalls++;
    return true;
  }
}

NotificationPrefs defaultPrefs({
  Set<int> muted = const {},
  PushMode mode = PushMode.instant,
  bool quiet = true,
  int devices = 0,
}) => NotificationPrefs(
  muted: muted,
  categories: [for (var i = 0; i <= 12; i++) i],
  unmutable: const {9},
  pushMode: mode,
  quietEnabled: quiet,
  quietFrom: 22 * 60,
  quietTo: 8 * 60,
  digestHour: 19,
  pushDevices: devices,
);

AppNotification sampleNotification(
  String id, {
  String title = 'Занятие отменено',
  String text = 'Физика, 25.11 09:00',
  int category = 7,
  String? link = '/home/timetable/my',
  bool read = false,
  bool needsConfirmation = false,
  bool confirmed = false,
  bool high = false,
  bool emergency = false,
  int count = 1,
  String? from,
  DateTime? at,
}) => AppNotification(
  idEnc: id,
  categoryId: category,
  type: 'test',
  title: title,
  text: text,
  at: at ?? DateTime.utc(2026, 11, 24, 8, 30),
  link: link,
  isHigh: high,
  isEmergency: emergency,
  needsConfirmation: needsConfirmation,
  confirmedAt: confirmed ? DateTime.utc(2026, 11, 24, 9) : null,
  readAt: read ? DateTime.utc(2026, 11, 24, 9) : null,
  count: count,
  from: from,
);

/// In-memory server: records every call and applies the same rules the real one does
/// (muting, read state), so screens can be exercised without a network.
class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({
    List<AppNotification>? items,
    NotificationPrefs? prefs,
  }) : items = items ?? [],
       prefs = prefs ?? defaultPrefs();

  List<AppNotification> items;
  NotificationPrefs prefs;
  int unreadOverride = -1;

  bool failList = false;
  bool failPrefs = false;
  bool failRegister = false;
  bool failRemove = false;
  bool failCount = false;
  bool testPushDelivered = true;
  bool confirmSucceeds = true;

  final calls = <String>[];
  final listQueries =
      <
        ({
          NotificationScope scope,
          NotificationCategory? category,
          int page,
          String lang,
        })
      >[];
  final registered =
      <
        ({
          String token,
          String platform,
          String deviceKey,
          int version,
          String locale,
          String? appVersion,
        })
      >[];
  final removed = <String>[];
  final read = <String>[];
  final confirmed = <String>[];
  int markAllReadCalls = 0;

  @override
  Future<InboxPage> list({
    NotificationScope scope = NotificationScope.all,
    NotificationCategory? category,
    int page = 1,
    int pageSize = 30,
    required String lang,
  }) async {
    calls.add('list');
    listQueries.add((scope: scope, category: category, page: page, lang: lang));
    if (failList) {
      throw const NotificationsFailure(kind: NotificationsFailureKind.network);
    }
    var visible = items.where((n) {
      if (scope == NotificationScope.unread && n.isRead) return false;
      if (scope == NotificationScope.confirm && !n.awaitsConfirmation) {
        return false;
      }
      if (category != null && n.categoryId != category.id) return false;
      return true;
    }).toList();
    final start = (page - 1) * pageSize;
    final slice = start >= visible.length
        ? <AppNotification>[]
        : visible.sublist(start, (start + pageSize).clamp(0, visible.length));
    return InboxPage(
      items: slice,
      total: visible.length,
      unread: items.where((n) => !n.isRead).length,
      needConfirm: items.where((n) => n.awaitsConfirmation).length,
    );
  }

  @override
  Future<InboxCount> count() async {
    calls.add('count');
    if (failCount) {
      throw const NotificationsFailure(kind: NotificationsFailureKind.network);
    }
    return InboxCount(
      unread: unreadOverride >= 0
          ? unreadOverride
          : items.where((n) => !n.isRead).length,
      needConfirm: items.where((n) => n.awaitsConfirmation).length,
    );
  }

  @override
  Future<void> markRead(List<String> idsEnc) async {
    calls.add('markRead');
    read.addAll(idsEnc);
    items = [
      for (final n in items)
        if (idsEnc.contains(n.idEnc))
          n.copyWith(readAt: DateTime.utc(2026, 11, 24, 10))
        else
          n,
    ];
  }

  @override
  Future<void> markAllRead({NotificationCategory? category}) async {
    calls.add('markAllRead');
    markAllReadCalls++;
    items = [
      for (final n in items)
        if (n.isRead || (category != null && n.categoryId != category.id))
          n
        else
          n.copyWith(readAt: DateTime.utc(2026, 11, 24, 10)),
    ];
  }

  @override
  Future<void> confirm(String idEnc) async {
    calls.add('confirm');
    if (!confirmSucceeds) {
      throw const NotificationsFailure(kind: NotificationsFailureKind.network);
    }
    confirmed.add(idEnc);
    items = [
      for (final n in items)
        if (n.idEnc == idEnc)
          n.copyWith(
            confirmedAt: DateTime.utc(2026, 11, 24, 10),
            readAt: DateTime.utc(2026, 11, 24, 10),
          )
        else
          n,
    ];
  }

  @override
  Future<NotificationPrefs> getPrefs() async {
    calls.add('getPrefs');
    if (failPrefs) {
      throw const NotificationsFailure(kind: NotificationsFailureKind.network);
    }
    return prefs;
  }

  final savedPrefs =
      <
        ({
          Set<int>? muted,
          PushMode? pushMode,
          bool? quietEnabled,
          int? quietFrom,
          int? quietTo,
        })
      >[];

  @override
  Future<NotificationPrefs> savePrefs({
    Set<int>? muted,
    PushMode? pushMode,
    bool? quietEnabled,
    int? quietFrom,
    int? quietTo,
  }) async {
    calls.add('savePrefs');
    savedPrefs.add((
      muted: muted,
      pushMode: pushMode,
      quietEnabled: quietEnabled,
      quietFrom: quietFrom,
      quietTo: quietTo,
    ));
    if (failPrefs) {
      throw const NotificationsFailure(kind: NotificationsFailureKind.network);
    }
    prefs = prefs.copyWith(
      muted: muted,
      pushMode: pushMode,
      quietEnabled: quietEnabled,
      quietFrom: quietFrom,
      quietTo: quietTo,
    );
    return prefs;
  }

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String deviceKey,
    required int version,
    required String locale,
    String? appVersion,
  }) async {
    calls.add('registerDevice');
    if (failRegister) {
      throw const NotificationsFailure(kind: NotificationsFailureKind.network);
    }
    registered.add((
      token: token,
      platform: platform,
      deviceKey: deviceKey,
      version: version,
      locale: locale,
      appVersion: appVersion,
    ));
  }

  @override
  Future<void> removeDevice(
    String token, {
    required String deviceKey,
    required int version,
  }) async {
    calls.add('removeDevice');
    if (failRemove) {
      throw const NotificationsFailure(kind: NotificationsFailureKind.network);
    }
    removed.add(token);
  }

  @override
  Future<bool> sendTestPush() async {
    calls.add('sendTestPush');
    return testPushDelivered;
  }
}

class FakeDeviceIdentity implements DeviceIdentityService {
  @override
  Future<String> getOrCreateDeviceKey() async =>
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ';
}

class FakeDeviceInfo implements MobileDeviceInfoService {
  @override
  Future<MobileDeviceInfo> read() async => const MobileDeviceInfo(
    clientType: 'Android',
    deviceModel: 'Test',
    osVersion: 'Android 15',
    appVersion: '1.0.0+1',
  );
}
