import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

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
class FirebasePushGateway implements PushGateway {
  FirebasePushGateway();

  Future<bool>? _ready;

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
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      return true;
    } catch (_) {
      // No platform config (or no Play services): notifications stay off.
      return false;
    }
  }

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  @override
  Future<PushPermission> permission() async =>
      _map((await _fcm.getNotificationSettings()).authorizationStatus);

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
      if (Platform.isIOS) {
        // iOS hands out the FCM token only after Apple's push token exists.
        for (var i = 0; i < 5 && await _fcm.getAPNSToken() == null; i++) {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
      }
      // ignore: deprecated_member_use
      return await _fcm.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteToken() async {
    try {
      // ignore: deprecated_member_use
      await _fcm.deleteToken();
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
    final message = await _fcm.getInitialMessage();
    return message == null ? null : _message(message);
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
    );
  }
}
