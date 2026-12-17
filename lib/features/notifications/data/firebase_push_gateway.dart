import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

import '../domain/push_gateway.dart';

/// [PushGateway] поверх Firebase Cloud Messaging.
///
/// Firebase настраивается платформенными файлами (`google-services.json` на
/// Android, `GoogleService-Info.plist` на iOS). Если их нет, [initialize]
/// возвращает `false`, и приложение работает без push — остальные функции не
/// затрагиваются.
///
/// Токен берётся классическим `getToken()` (регистрационный токен FCM): именно
/// его принимает серверная отправка FCM HTTP v1 в notifications-api. Новый
/// `register()/onRegistered` в firebase_messaging 17 выдаёт Firebase
/// Installation ID для другого сценария («direct-send»), поэтому
/// предупреждения об устаревании ниже подавлены осознанно.
///
/// Каждый вызов Firebase ограничен по времени: при неверной конфигурации или
/// недоступных сервисах Google (эмулятор без Play Services) вызовы могут
/// «висеть», а push не должен тормозить приложение. По таймауту push просто
/// остаётся выключенным, остальное приложение работает.
class FirebasePushGateway implements PushGateway {
  FirebasePushGateway();

  static const _initTimeout = Duration(seconds: 10);
  static const _callTimeout = Duration(seconds: 8);
  static const _tokenTimeout = Duration(seconds: 15);

  Future<bool>? _ready;
  bool _discardInitialMessage = false;

  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';

  @override
  Future<bool> initialize() {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return Future.value(false);
    }
    return _ready ??= _init();
  }

  Future<bool> _init() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(_initTimeout);
      }
      return true;
    } on TimeoutException catch (_) {
      // May be transient (services still starting): allow a later retry.
      _ready = null;
      return false;
    } catch (_) {
      _ready = null;
      // No platform config (or no Play services): notifications stay off.
      return false;
    }
  }

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  @override
  Future<PushPermission> permission() async => _map(
    (await _fcm.getNotificationSettings().timeout(_callTimeout))
        .authorizationStatus,
  );

  @override
  Future<PushPermission> requestPermission() async =>
      _map((await _fcm.requestPermission()).authorizationStatus);

  PushPermission _map(AuthorizationStatus status) => switch (status) {
    AuthorizationStatus.authorized ||
    AuthorizationStatus.provisional => PushPermission.granted,
    AuthorizationStatus.denied ||
    AuthorizationStatus.deniedPermanently => PushPermission.denied,
    AuthorizationStatus.notDetermined => PushPermission.notDetermined,
  };

  @override
  Future<String?> token() async {
    try {
      return await _fetchToken().timeout(_tokenTimeout);
    } catch (_) {
      // Includes a timeout: no token now, registration is retried on the next start / refresh.
      return null;
    }
  }

  Future<String?> _fetchToken() async {
    if (Platform.isIOS) {
      // iOS hands out the FCM token only after Apple's push token exists.
      for (var i = 0; i < 5 && await _fcm.getAPNSToken() == null; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
    // ignore: deprecated_member_use
    return _fcm.getToken();
  }

  @override
  Future<void> deleteToken() async {
    try {
      // ignore: deprecated_member_use
      await _fcm.deleteToken().timeout(_callTimeout);
    } catch (_) {
      // Best effort: the server also drops tokens FCM reports as dead.
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefreshes => _fcm.onTokenRefresh;

  @override
  Stream<PushMessage> get foregroundMessages =>
      FirebaseMessaging.onMessage.map(_message);

  @override
  Stream<PushMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp.map(_message);

  @override
  Future<PushMessage?> initialMessage() async {
    if (_discardInitialMessage) return null;
    return _readInitialMessage();
  }

  Future<void> resetForEnvironmentChange() async {
    _discardInitialMessage = true;
    if (!await initialize()) return;
    // Consume a launch notification without routing it. Token deletion can
    // only address the Firebase project in the current build.
    await Future.wait([_readInitialMessage(), deleteToken()]);
  }

  Future<PushMessage?> _readInitialMessage() async {
    try {
      final message = await _fcm.getInitialMessage().timeout(_callTimeout);
      return message == null ? null : _message(message);
    } catch (_) {
      // Opening from a push is a convenience: never let it block registering the phone.
      return null;
    }
  }

  @override
  Future<bool> openSystemSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  PushMessage _message(RemoteMessage message) {
    final data = message.data;
    String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
    return PushMessage(
      title: message.notification?.title ?? text(data['title']) ?? '',
      body: message.notification?.body ?? text(data['body']) ?? '',
      link: text(data['link']),
      idEnc: text(data['id']),
      urgent: data['urgent'] == '1',
      tag: text(data['tag']),
    );
  }
}
