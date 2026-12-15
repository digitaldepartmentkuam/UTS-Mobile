import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_storage_keys.dart';
import '../../../core/providers/api_providers.dart';
import '../data/firebase_push_gateway.dart';
import 'push_permission_coordinator.dart';
import '../domain/notification_link.dart';
import '../domain/push_gateway.dart';
import 'notifications_providers.dart';
import '../../auth/application/auth_controller.dart';
import '../../admissions/application/application/admissions_draft_providers.dart';

/// Состояние push на этом телефоне.
enum PushStatus {
  /// Firebase на этой сборке не настроен (или платформа не поддерживается).
  unavailable,

  /// Выключено пользователем или ещё не включено.
  off,

  /// Система запретила уведомления для приложения.
  denied,

  /// Включено: токен телефона зарегистрирован на сервере.
  on,
}

/// Транспорт push; в тестах подменяется.
final pushGatewayProvider = Provider<PushGateway>(
  (ref) => FirebasePushGateway(),
);

final pushPermissionCoordinatorProvider = Provider(
  (ref) => PushPermissionCoordinator(ref.watch(pushGatewayProvider)),
);

/// Входящее push, пока приложение открыто: оболочка показывает баннер.
final incomingPushProvider =
    NotifierProvider<IncomingPushNotifier, PushMessage?>(
      IncomingPushNotifier.new,
    );

class IncomingPushNotifier extends Notifier<PushMessage?> {
  @override
  PushMessage? build() => null;
  void show(PushMessage message) => state = message;
  void clear() => state = null;
}

/// Запрос на переход (нажатие на push или на уведомление); исполняет оболочка студента.
final notificationNavigationProvider =
    NotifierProvider<NotificationNavigation, NotificationTarget?>(
      NotificationNavigation.new,
    );

class NotificationNavigation extends Notifier<NotificationTarget?> {
  @override
  NotificationTarget? build() => null;
  void request(NotificationTarget target) => state = target;
  void clear() => state = null;
}

final pushControllerProvider = NotifierProvider<PushController, PushStatus>(
  PushController.new,
);

final class _PushScope {
  _PushScope(this.generation);

  final int generation;
}

/// Регистрация этого телефона для push и реакция на сообщения.
///
/// Правила уведомлений (разделы, тихие часы, сводка) применяет сервер.
/// Здесь только: разрешение системы, токен Firebase, его регистрация на сервере
/// под текущей учётной записью и снятие при выходе.
class PushController extends Notifier<PushStatus> {
  StreamSubscription<String>? _refreshSub;
  StreamSubscription<PushMessage>? _foregroundSub;
  StreamSubscription<PushMessage>? _openedSub;
  bool _started = false;
  String? _registeredToken;
  int _lastVersion = 0;
  bool _publicMode = false;
  bool _suspended = false;
  _PushScope? _scope;
  Future<void> _publicQueue = Future<void>.value();
  final _foregroundTags = <String>{};
  final _openedTags = <String>{};

  PushGateway get _gateway => ref.read(pushGatewayProvider);

  bool _isCurrent(_PushScope scope) =>
      ref.mounted &&
      identical(_scope, scope) &&
      ref.read(sessionCoordinatorProvider).isCurrent(scope.generation);

  _PushScope _sessionScope() {
    final generation = ref.read(sessionCoordinatorProvider).generation;
    final current = _scope;
    if (current != null && current.generation == generation) return current;
    _started = false;
    _registeredToken = null;
    return _replaceScope(generation);
  }

  // Cancel Push work on a mode change or logout, before Auth advances the session.
  _PushScope _replaceScope(int generation) {
    _cancelListeners();
    _publicQueue = Future<void>.value();
    return _scope = _PushScope(generation);
  }

  @override
  PushStatus build() {
    ref.onDispose(() {
      _scope = null;
      _cancelListeners();
    });
    ref.listen(notificationsLangProvider, (_, _) {
      final scope = _scope;
      if (scope != null && (_started || _publicMode) && !_suspended) {
        unawaited(_register(scope));
      }
    });
    return PushStatus.off;
  }

  /// Вызывается оболочкой студента после входа. Повторные вызовы безопасны.
  Future<void> start() async {
    var scope = _sessionScope();
    if (_publicMode || _suspended) {
      scope = _replaceScope(scope.generation);
      _started = false;
      _publicMode = false;
      _suspended = false;
    }
    if (_started && state == PushStatus.on) return;
    _started = true;
    try {
      if (!await _initialize(scope)) return;
      _listen(scope);
      await _openInitialMessage(scope);
      if (!_isCurrent(scope)) return;

      final enabled = await _storedEnabled();
      if (!_isCurrent(scope)) return;
      if (enabled == false) {
        state = PushStatus.off;
        return;
      }
      final permission = await ref
          .read(pushPermissionCoordinatorProvider)
          .requestOnce();
      if (!_isCurrent(scope)) return;
      if (permission == PushPermission.granted) {
        if (enabled == null) await _storeEnabled(scope, true);
        await _register(scope);
      } else {
        state = PushStatus.denied;
      }
    } catch (_) {
      if (_isCurrent(scope)) state = PushStatus.off;
    }
  }

  /// Включает push на этом телефоне (запрашивает разрешение при необходимости).
  Future<PushStatus> enable() async {
    final scope = _sessionScope();
    if (_suspended) return PushStatus.off;
    try {
      if (await _initialize(scope)) {
        final permission = await ref
            .read(pushPermissionCoordinatorProvider)
            .requestFromUser();
        if (!_isCurrent(scope)) return PushStatus.off;
        if (permission != PushPermission.granted) {
          return state = PushStatus.denied;
        }
        await _storeEnabled(scope, true);
        if (!_isCurrent(scope)) return PushStatus.off;
        _listen(scope);
        await _register(scope);
      }
    } catch (_) {
      if (_isCurrent(scope)) state = PushStatus.off;
    }
    return _isCurrent(scope) ? state : PushStatus.off;
  }

  /// Listen before login through the same transport, without a fake session.
  Future<void> startGuest() async {
    var scope = _sessionScope();
    if (_started && !_publicMode) return;
    if (!_publicMode || _suspended) scope = _replaceScope(scope.generation);
    _publicMode = true;
    _suspended = false;
    try {
      if (!await _initialize(scope)) return;
      _listen(scope);
      await _openInitialMessage(scope);
      if (!_isCurrent(scope)) return;
      await ref.read(pushPermissionCoordinatorProvider).requestOnce();
      if (!_isCurrent(scope)) return;
      await _queueApplication(scope, null, false);
    } catch (_) {}
  }

  Future<bool> _initialize(_PushScope scope) async {
    final available = await _gateway.initialize();
    if (!_isCurrent(scope)) return false;
    if (!available) state = PushStatus.unavailable;
    return available;
  }

  Future<void> _openInitialMessage(_PushScope scope) async {
    try {
      final initial = await _gateway.initialMessage();
      if (initial != null && _isCurrent(scope)) _handleOpened(initial);
    } catch (_) {
      // Opening from a push is a convenience; it must not stop registration.
    }
  }

  Future<void> registerApplication([String? refreshed, bool remove = false]) =>
      _queueApplication(_sessionScope(), refreshed, remove);

  Future<void> _queueApplication(
    _PushScope scope,
    String? refreshed,
    bool remove,
  ) {
    final next = _publicQueue.then(
      (_) => _registerApplication(scope, refreshed, remove),
    );
    _publicQueue = next.catchError((_) {});
    return next;
  }

  Future<void> _registerApplication(
    _PushScope scope,
    String? refreshed,
    bool remove,
  ) async {
    if (!_isCurrent(scope) || !_publicMode || _suspended) return;
    bool current() => _isCurrent(scope);
    try {
      final draft = await ref.read(admissionsDraftProvider.future);
      if (!current()) return;
      if (draft.pushHandedOff) {
        return;
      }
      if (draft.history.isEmpty) {
        return;
      }
      final entry = draft.history.first;
      if (entry.applicationToken == null || entry.applicationToken!.isEmpty) {
        return;
      }
      if (!remove) {
        final enabled = await _storedEnabled();
        if (!current() || enabled == false) return;
        final permission = await ref
            .read(pushPermissionCoordinatorProvider)
            .requestOnce();
        if (!current()) return;
        if (permission != PushPermission.granted) {
          state = PushStatus.denied;
          return;
        }
      }
      final fcmToken = remove ? null : refreshed ?? await _gateway.token();
      if (!current()) return;
      if (!remove && (fcmToken == null || fcmToken.isEmpty)) {
        state = PushStatus.off;
        return;
      }
      final deviceKey = await ref
          .read(deviceIdentityProvider)
          .getOrCreateDeviceKey();
      if (!current()) return;
      final desired = <String, dynamic>{
        'number': entry.number,
        'token': entry.applicationToken,
        'deviceKey': deviceKey,
        'remove': remove,
        if (!remove) 'fcmToken': fcmToken,
        if (!remove) 'platform': _gateway.platform,
        'locale': ref.read(notificationsLangProvider),
      };
      final old = draft.pushSubscription;
      final repository = ref.read(mobileAdmissionsRepositoryProvider);
      if (old != null && old['acknowledged'] != true) {
        await repository.push(
          Map<String, dynamic>.from(old)..remove('acknowledged'),
        );
        if (!current()) return;
        await ref.read(admissionsDraftProvider.notifier).savePushSubscription({
          ...old,
          'acknowledged': true,
        }, isCurrent: current);
        if (!current()) return;
      }
      final oldContent = old == null
          ? null
          : (Map<String, dynamic>.from(old)
              ..remove('version')
              ..remove('acknowledged'));
      if (jsonEncode(oldContent) != jsonEncode(desired)) {
        final body = {
          ...desired,
          'version': ((old?['version'] as int?) ?? 0) + 1,
        };
        await ref
            .read(admissionsDraftProvider.notifier)
            .savePushSubscription(body, isCurrent: current);
        if (!current()) return;
        await repository.push(body);
        if (!current()) return;
        await ref.read(admissionsDraftProvider.notifier).savePushSubscription({
          ...body,
          'acknowledged': true,
        }, isCurrent: current);
      }
      if (current()) state = remove ? PushStatus.off : PushStatus.on;
    } catch (_) {
      if (current()) state = PushStatus.off;
    }
  }

  /// Revocation preserves the separate admissions consent and installation.
  Future<void> suspendForSessionEnd() async {
    _replaceScope(_sessionScope().generation);
    _suspended = true;
    _started = false;
    _registeredToken = null;
    if (state != PushStatus.unavailable) state = PushStatus.off;
  }

  /// Открывает системные настройки приложения, чтобы разрешить уведомления.
  Future<bool> openSettings() => _gateway.openSystemSettings();

  /// Вернулись из системных настроек: подхватывает изменившееся разрешение.
  ///
  /// Разрешили, а push не был выключен пользователем → включаем и регистрируем
  /// телефон. Запретили в настройках → показываем «запрещено».
  Future<void> refreshPermission() async {
    final scope = _sessionScope();
    if (_publicMode) {
      await _queueApplication(scope, null, false);
      return;
    }
    if (!_started) return;
    if (state == PushStatus.unavailable) {
      await start();
      return;
    }
    try {
      final permission = await _gateway.permission();
      if (!_isCurrent(scope)) return;
      if (permission == PushPermission.granted && state != PushStatus.on) {
        final enabled = await _storedEnabled();
        if (!_isCurrent(scope) || enabled == false) return;
        await _storeEnabled(scope, true);
        if (!_isCurrent(scope)) return;
        _listen(scope);
        await _register(scope);
      } else if (permission == PushPermission.denied &&
          state == PushStatus.on) {
        state = PushStatus.denied;
      }
    } catch (_) {
      // Keep the current state.
    }
  }

  /// Выключает push на этом телефоне и снимает его токен на сервере.
  Future<void> disable() async {
    final scope = _sessionScope();
    if (_suspended) return;
    if (_publicMode) {
      await _queueApplication(scope, null, true);
      await _storeEnabled(scope, false);
      return;
    }
    await _storeEnabled(scope, false);
    await _removeFromServer(scope);
    if (_isCurrent(scope) && state != PushStatus.unavailable) {
      state = PushStatus.off;
    }
  }

  /// Перед выходом из аккаунта: убрать токен телефона, пока сессия ещё действует.
  ///
  /// Токен на устройстве удаляется всегда, поэтому даже если сервер не ответил,
  /// старый токен перестанет принимать уведомления этой учётной записи.
  Future<void> prepareForLogout() async {
    final scope = _replaceScope(_sessionScope().generation);
    _suspended = true;
    _started = false;
    try {
      if (state == PushStatus.unavailable) return;
      // No token lookup here: it may wait for Apple's push token and must not delay logging out.
      await _removeFromServer(scope, lookup: false);
      await _clearStoredEnabled(scope);
      if (_isCurrent(scope)) state = PushStatus.off;
    } catch (_) {
      // Logging out must always proceed.
    }
  }

  /// Сессия закончилась без обращения к серверу (истекла, отозвана с другого устройства).
  ///
  /// Снять токен на сервере уже нельзя (нужна сессия), поэтому удаляем токен на самом
  /// телефоне: сервер получит от FCM отказ и сам забудет его, а телефон перестанет
  /// получать уведомления прежней учётной записи. Без сети и без ожидания.
  Future<void> discardLocalToken() async {
    final scope = _replaceScope(_sessionScope().generation);
    _suspended = true;
    _started = false;
    _registeredToken = null;
    try {
      if (state == PushStatus.unavailable) return;
      await _gateway.deleteToken();
      await _clearStoredEnabled(scope);
      if (_isCurrent(scope)) state = PushStatus.off;
    } catch (_) {
      // Ending the session must always proceed.
    }
  }

  void _listen(_PushScope scope) {
    _refreshSub ??= _gateway.tokenRefreshes.listen(
      (token) => unawaited(_register(scope, token)),
      onError: (_) {},
    );
    _foregroundSub ??= _gateway.foregroundMessages.listen((message) {
      if (_isCurrent(scope)) _handleForeground(message);
    }, onError: (_) {});
    _openedSub ??= _gateway.openedMessages.listen((message) {
      if (_isCurrent(scope)) _handleOpened(message);
    }, onError: (_) {});
  }

  void _cancelListeners() {
    _refreshSub?.cancel();
    _foregroundSub?.cancel();
    _openedSub?.cancel();
    _refreshSub = _foregroundSub = _openedSub = null;
  }

  void _handleForeground(PushMessage message) {
    if (message.tag case final tag?) {
      if (!_foregroundTags.add(tag)) return;
      if (_foregroundTags.length > 128) {
        _foregroundTags.remove(_foregroundTags.first);
      }
    }
    if (_publicMode || _suspended) {
      ref.read(incomingPushProvider.notifier).show(message);
      return;
    }
    ref.invalidate(unreadCountProvider);
    ref.invalidate(inboxProvider);
    ref.read(incomingPushProvider.notifier).show(message);
  }

  void _handleOpened(PushMessage message) {
    if (message.tag case final tag?) {
      if (!_openedTags.add(tag)) return;
      if (_openedTags.length > 128) _openedTags.remove(_openedTags.first);
    }
    ref.invalidate(unreadCountProvider);
    ref.invalidate(inboxProvider);
    ref
        .read(notificationNavigationProvider.notifier)
        .request(
          resolveNotificationLink(
            message.link,
            trustedHost: Uri.parse(AppConfig.apiBaseUrl).host,
          ),
        );
  }

  /// Номер регистрации: строго растёт (время в мс), сервер отбрасывает устаревшие.
  int _nextVersion() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastVersion = now > _lastVersion ? now : _lastVersion + 1;
    return _lastVersion;
  }

  Future<void> _register(_PushScope scope, [String? refreshed]) async {
    if (!_isCurrent(scope) || _suspended) return;
    if (_publicMode) {
      await _queueApplication(scope, refreshed, false);
      return;
    }
    try {
      final token = refreshed ?? await _gateway.token();
      if (!_isCurrent(scope)) return;
      if (token == null || token.isEmpty) {
        state = PushStatus.off;
        return;
      }
      final deviceKey = await ref
          .read(deviceIdentityProvider)
          .getOrCreateDeviceKey();
      if (!_isCurrent(scope)) return;
      String? appVersion;
      try {
        appVersion =
            (await ref.read(mobileDeviceInfoProvider).read()).appVersion;
      } catch (_) {
        appVersion = null;
      }
      if (!_isCurrent(scope)) return;
      await ref
          .read(notificationsRepositoryProvider)
          .registerDevice(
            token: token,
            platform: _gateway.platform,
            deviceKey: deviceKey,
            version: _nextVersion(),
            locale: ref.read(notificationsLangProvider),
            appVersion: appVersion,
          );
      if (!_isCurrent(scope)) return;
      _registeredToken = token;
      try {
        if (ref.read(authStateProvider).user?.isApplicant == true) {
          await ref.read(admissionsDraftProvider.future);
        }
        if (!_isCurrent(scope)) return;
        if (ref.exists(admissionsDraftProvider) &&
            ref.read(admissionsDraftProvider).hasValue) {
          await ref
              .read(admissionsDraftProvider.notifier)
              .completePushHandoff(isCurrent: () => _isCurrent(scope));
        }
      } catch (_) {}
      if (!_isCurrent(scope)) return;
      if (ref.read(authStateProvider).user?.isApplicant != true) {
        ref.invalidate(notificationPrefsProvider);
      }
      state = PushStatus.on;
    } catch (_) {
      if (_isCurrent(scope)) state = PushStatus.off;
    }
  }

  Future<void> _removeFromServer(_PushScope scope, {bool lookup = true}) async {
    if (!_isCurrent(scope)) return;
    final token = _registeredToken ?? (lookup ? await _gateway.token() : null);
    if (!_isCurrent(scope)) return;
    if (token != null && token.isNotEmpty) {
      try {
        final deviceKey = await ref
            .read(deviceIdentityProvider)
            .getOrCreateDeviceKey();
        if (!_isCurrent(scope)) return;
        await ref
            .read(notificationsRepositoryProvider)
            .removeDevice(token, deviceKey: deviceKey, version: _nextVersion())
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        // Best effort — see prepareForLogout.
      }
    }
    if (!_isCurrent(scope)) return;
    _registeredToken = null;
    await _gateway.deleteToken();
    if (_isCurrent(scope)) ref.invalidate(notificationPrefsProvider);
  }

  Future<bool?> _storedEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(AppStorageKeys.pushEnabled);
    } catch (_) {
      return null;
    }
  }

  Future<void> _storeEnabled(_PushScope scope, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_isCurrent(scope)) {
        await prefs.setBool(AppStorageKeys.pushEnabled, value);
      }
    } catch (_) {}
  }

  Future<void> _clearStoredEnabled(_PushScope scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_isCurrent(scope)) await prefs.remove(AppStorageKeys.pushEnabled);
    } catch (_) {}
  }
}
