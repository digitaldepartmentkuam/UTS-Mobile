import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../../../core/providers/locale_provider.dart';
import '../data/api_notifications_repository.dart';
import '../domain/notification_link.dart';
import '../domain/notification_models.dart';
import '../domain/notifications_repository.dart';
import '../domain/push_gateway.dart';
import 'notifications_lang.dart';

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

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return ApiNotificationsRepository(ref.watch(apiHandlerProvider));
});

/// Язык для запросов уведомлений (`ru` / `kz` / `en`): выбранный в приложении,
/// иначе язык системы.
final notificationsLangProvider = Provider<String>((ref) {
  final locale = ref.watch(localeProvider);
  return notificationsServerLang(
    locale?.languageCode ?? PlatformDispatcher.instance.locale.languageCode,
  );
});

/// Число непрочитанных для значка на колокольчике. Ошибка → значок скрыт.
final unreadCountProvider = FutureProvider.autoDispose<InboxCount>(
  (ref) => ref.watch(notificationsRepositoryProvider).count(),
  retry: (_, _) => null,
);

/// Состояние списка входящих.
class InboxState {
  const InboxState({
    this.items = const [],
    this.scope = NotificationScope.all,
    this.category,
    this.total = 0,
    this.unread = 0,
    this.needConfirm = 0,
    this.page = 1,
    this.loading = true,
    this.loadingMore = false,
    this.failure,
  });

  final List<AppNotification> items;
  final NotificationScope scope;
  final NotificationCategory? category;
  final int total;
  final int unread;
  final int needConfirm;
  final int page;
  final bool loading;
  final bool loadingMore;
  final NotificationsFailure? failure;

  bool get hasMore => items.length < total;

  InboxState copyWith({
    List<AppNotification>? items,
    NotificationScope? scope,
    NotificationCategory? category,
    bool clearCategory = false,
    int? total,
    int? unread,
    int? needConfirm,
    int? page,
    bool? loading,
    bool? loadingMore,
    NotificationsFailure? failure,
    bool clearFailure = false,
  }) => InboxState(
    items: items ?? this.items,
    scope: scope ?? this.scope,
    category: clearCategory ? null : (category ?? this.category),
    total: total ?? this.total,
    unread: unread ?? this.unread,
    needConfirm: needConfirm ?? this.needConfirm,
    page: page ?? this.page,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

final inboxProvider = NotifierProvider.autoDispose<InboxController, InboxState>(
  InboxController.new,
);

/// Входящие: загрузка страницами, фильтры, «прочитано» и «ознакомлен(а)».
///
/// Изменения сначала показываются локально, затем подтверждаются сервером;
/// при ошибке список перечитывается, чтобы не расходиться с сервером.
class InboxController extends Notifier<InboxState> {
  static const _pageSize = 30;
  int _request = 0;

  NotificationsRepository get _repo =>
      ref.read(notificationsRepositoryProvider);

  @override
  InboxState build() {
    Future.microtask(load);
    return const InboxState();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final request = ++_request;
    final current = state;
    state = current.copyWith(
      loading: true,
      loadingMore: false,
      clearFailure: true,
    );
    try {
      final page = await _repo.list(
        scope: current.scope,
        category: current.category,
        page: 1,
        pageSize: _pageSize,
        lang: ref.read(notificationsLangProvider),
      );
      if (_stale(request)) return;
      state = state.copyWith(
        items: page.items,
        total: page.total,
        unread: page.unread,
        needConfirm: page.needConfirm,
        page: 1,
        loading: false,
        loadingMore: false,
      );
    } on NotificationsFailure catch (error) {
      if (_stale(request)) return;
      state = state.copyWith(loading: false, failure: error);
    }
  }

  /// Superseded by a newer request, or the inbox was closed meanwhile.
  bool _stale(int request) => !ref.mounted || request != _request;

  /// Keeps the closed inbox alive until the server answers [action], so that
  /// the unread badge is still refreshed.
  Future<T> _whileAlive<T>(Future<T> Function() action) async {
    final link = ref.keepAlive();
    try {
      return await action();
    } finally {
      link.close();
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (current.loading || current.loadingMore || !current.hasMore) return;
    final request = _request;
    state = current.copyWith(loadingMore: true);
    try {
      final next = current.page + 1;
      final page = await _repo.list(
        scope: current.scope,
        category: current.category,
        page: next,
        pageSize: _pageSize,
        lang: ref.read(notificationsLangProvider),
      );
      if (_stale(request)) return;
      final known = {for (final item in state.items) item.idEnc};
      state = state.copyWith(
        items: [
          ...state.items,
          for (final item in page.items)
            if (!known.contains(item.idEnc)) item,
        ],
        total: page.total,
        page: next,
        loadingMore: false,
      );
    } on NotificationsFailure {
      if (_stale(request)) return;
      state = state.copyWith(loadingMore: false);
    }
  }

  Future<void> setScope(NotificationScope scope) {
    if (scope == state.scope) return Future.value();
    state = state.copyWith(scope: scope, items: const [], total: 0);
    return load();
  }

  Future<void> setCategory(NotificationCategory? category) {
    if (category == state.category) return Future.value();
    state = state.copyWith(
      category: category,
      clearCategory: category == null,
      items: const [],
      total: 0,
    );
    return load();
  }

  Future<void> markRead(AppNotification item) => _whileAlive(() async {
    if (item.isRead) return;
    _replace(item.idEnc, (n) => n.copyWith(readAt: DateTime.now().toUtc()));
    state = state.copyWith(unread: (state.unread - 1).clamp(0, 1 << 30));
    try {
      await _repo.markRead([item.idEnc]);
      if (ref.mounted) ref.invalidate(unreadCountProvider);
    } on NotificationsFailure {
      await load();
    }
  });

  Future<void> markAllRead() => _whileAlive(() async {
    final now = DateTime.now().toUtc();
    final category = state.category;
    state = state.copyWith(
      items: [
        for (final n in state.items)
          if (n.isRead || (category != null && n.categoryId != category.id))
            n
          else
            n.copyWith(readAt: now),
      ],
      unread: 0,
    );
    try {
      await _repo.markAllRead(category: category);
      if (ref.mounted) ref.invalidate(unreadCountProvider);
    } on NotificationsFailure {
      await load();
    }
    if (ref.mounted && state.scope == NotificationScope.unread) await load();
  });

  /// «Ознакомлен(а)». Возвращает `false`, если сервер отказал.
  Future<bool> confirm(AppNotification item) => _whileAlive(() async {
    try {
      await _repo.confirm(item.idEnc);
      if (!ref.mounted) return true;
      final now = DateTime.now().toUtc();
      _replace(item.idEnc, (n) => n.copyWith(confirmedAt: now, readAt: now));
      ref.invalidate(unreadCountProvider);
      return true;
    } on NotificationsFailure {
      return false;
    }
  });

  void _replace(String idEnc, AppNotification Function(AppNotification) f) {
    state = state.copyWith(
      items: [
        for (final n in state.items)
          if (n.idEnc == idEnc) f(n) else n,
      ],
    );
  }
}

final notificationPrefsProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationPrefsController,
      NotificationPrefs
    >(NotificationPrefsController.new);

/// Настройки уведомлений. Сервер — источник правды: после сохранения берём его ответ.
class NotificationPrefsController extends AsyncNotifier<NotificationPrefs> {
  NotificationsRepository get _repo =>
      ref.read(notificationsRepositoryProvider);

  @override
  Future<NotificationPrefs> build() => _repo.getPrefs();

  Future<bool> setMuted(int categoryId, {required bool muted}) {
    final current = state.value;
    if (current == null || !current.canMute(categoryId)) {
      return Future.value(false);
    }
    final next = {...current.muted};
    muted ? next.add(categoryId) : next.remove(categoryId);
    return _save(current.copyWith(muted: next), muted: next);
  }

  Future<bool> setPushMode(PushMode mode) {
    final current = state.value;
    if (current == null) return Future.value(false);
    return _save(current.copyWith(pushMode: mode), pushMode: mode);
  }

  Future<bool> setQuietEnabled(bool enabled) {
    final current = state.value;
    if (current == null) return Future.value(false);
    return _save(
      current.copyWith(quietEnabled: enabled),
      quietEnabled: enabled,
    );
  }

  Future<bool> setQuietRange({required int from, required int to}) {
    final current = state.value;
    if (current == null) return Future.value(false);
    return _save(
      current.copyWith(quietFrom: from, quietTo: to),
      quietFrom: from,
      quietTo: to,
    );
  }

  /// Перечитывает настройки (например, после включения push на этом телефоне).
  Future<void> refresh() async {
    try {
      final prefs = await _repo.getPrefs();
      if (ref.mounted) state = AsyncData(prefs);
    } on NotificationsFailure {
      // Keep what is shown.
    }
  }

  Future<bool> _save(
    NotificationPrefs optimistic, {
    Set<int>? muted,
    PushMode? pushMode,
    bool? quietEnabled,
    int? quietFrom,
    int? quietTo,
  }) async {
    final previous = state.value;
    state = AsyncData(optimistic);
    try {
      final saved = await _repo.savePrefs(
        muted: muted,
        pushMode: pushMode,
        quietEnabled: quietEnabled,
        quietFrom: quietFrom,
        quietTo: quietTo,
      );
      // The screen may have been closed before the answer.
      if (ref.mounted) state = AsyncData(saved);
      return true;
    } on NotificationsFailure {
      if (previous != null && ref.mounted) state = AsyncData(previous);
      return false;
    }
  }
}
