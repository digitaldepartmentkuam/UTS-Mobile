import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../../notifications/application/notifications_providers.dart';
import '../data/api_support_repository.dart';
import '../data/notifications_realtime.dart';
import '../../../core/config/app_config.dart';
import '../domain/support_models.dart';
import '../domain/support_repository.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => ApiSupportRepository(ref.watch(apiHandlerProvider)),
);

/// Как часто открытый чат спрашивает сервер о новых строках. В версии 1 это
/// опрос дополняет SignalR и остаётся резервом при недоступном WebSocket.
final supportPollIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 5),
);

/// Идентификатор, которым экран метит свою строку: повтор с тем же
/// идентификатором сервер принимает один раз.
final supportClientIdProvider = Provider<String Function()>(
  (ref) => _newClientId,
);

final supportRealtimeProvider = StreamProvider.autoDispose<int>((ref) {
  final client = ref.watch(apiClientProvider);
  // Screens expose this stream only to confirmed mobile users. Depending on
  // AuthController here would form a cycle with its session-cache invalidation.
  if (!client.hasAccessToken) {
    return const Stream.empty();
  }
  final sessions = ref.watch(sessionCoordinatorProvider);
  final generation = sessions.generation;
  final live = NotificationsRealtime(
    endpoint: AppConfig.endpoints.notificationsRealtime,
    accessToken: () async =>
        (await client.restoreAccessToken()).tokens?.accessToken,
    isCurrent: () => ref.mounted && sessions.isCurrent(generation),
  );
  ref.onDispose(live.dispose);
  var revision = 0;
  return live.events.map((_) => ++revision);
});

String _newClientId() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Включён ли чат, телефон и часы колл-центра, последнее обращение и число
/// непрочитанных. Ошибка → значок скрыт, экран работает без него.
final supportStateProvider = FutureProvider.autoDispose<SupportState>((ref) {
  ref.watch(supportRealtimeProvider);
  return ref
      .watch(supportRepositoryProvider)
      .state(lang: ref.watch(notificationsLangProvider));
}, retry: (_, _) => null);

enum SupportChatStatus { loading, ready, failed }

class SupportChatState {
  const SupportChatState({
    this.messages = const [],
    this.conversation,
    this.status = SupportChatStatus.loading,
    this.failure,
    this.sendFailure,
    this.disabled = false,
    this.hasOlder = false,
  });

  /// Строки переписки по времени: подтверждённые сервером и собственные,
  /// которые ещё отправляются или не отправились.
  final List<SupportMessage> messages;
  final SupportConversation? conversation;
  final SupportChatStatus status;

  /// Почему не загрузилось (при [status] == failed).
  final SupportFailure? failure;

  /// Почему не ушла последняя строка (лимит, выключенный чат, текст).
  final SupportFailure? sendFailure;

  /// Сервер ответил, что чат выключен.
  final bool disabled;
  final bool hasOlder;

  bool get isClosed => conversation?.isClosed ?? false;

  SupportChatState copyWith({
    List<SupportMessage>? messages,
    SupportConversation? conversation,
    SupportChatStatus? status,
    SupportFailure? failure,
    bool clearFailure = false,
    SupportFailure? sendFailure,
    bool clearSendFailure = false,
    bool? disabled,
    bool? hasOlder,
  }) => SupportChatState(
    messages: messages ?? this.messages,
    conversation: conversation ?? this.conversation,
    status: status ?? this.status,
    failure: clearFailure ? null : (failure ?? this.failure),
    sendFailure: clearSendFailure ? null : (sendFailure ?? this.sendFailure),
    disabled: disabled ?? this.disabled,
    hasOlder: hasOlder ?? this.hasOlder,
  );
}

final supportChatProvider =
    NotifierProvider.autoDispose<SupportChatController, SupportChatState>(
      SupportChatController.new,
    );

/// Чат со службой поддержки: чтение, опрос, отправка, «прочитано», завершение.
///
/// Свою строку показывает сразу и подтверждает ответом сервера; при ошибке
/// она остаётся в переписке с «Повторить» (тот же `clientId`, поэтому повтор
/// не задвоит строку). Опрос идёт только пока экран на виду
/// ([setActive]); пока чат закрыт, о новом ответе сообщает push.
class SupportChatController extends Notifier<SupportChatState> {
  static const _firstPage = 50;

  Timer? _timer;
  bool _active = true;

  /// Generation of the poll in flight. A reload starts a new generation, so a
  /// poll left over from the previous one never blocks the next polls.
  int? _polling;
  bool _disposed = false;
  int _generation = 0;

  /// Changes only when the chat itself is rebuilt (another account), not on a
  /// reload: a line being sent must still get its answer after a reload.
  int _lifetime = 0;

  /// Последняя строка, подтверждённая сервером, — курсор опроса. Отправка его
  /// НЕ двигает: строка, которую колл-центр написал чуть раньше нашей, должна
  /// прийти следующим опросом.
  String? _cursor;

  SupportRepository get _repo => ref.read(supportRepositoryProvider);
  String get _lang => ref.read(notificationsLangProvider);

  @override
  SupportChatState build() {
    _generation++;
    _lifetime++;
    _cursor = null;
    _active = true;
    _polling = null;
    _disposed = false;
    _timer = Timer.periodic(
      ref.read(supportPollIntervalProvider),
      (_) => poll(),
    );
    ref.onDispose(() {
      _disposed = true;
      _generation++;
      _timer?.cancel();
    });
    ref.listen(supportRealtimeProvider, (_, next) {
      if (next.hasValue) unawaited(poll().then((_) => _markRead()));
    });
    Future.microtask(load);
    return const SupportChatState();
  }

  bool _stale(int generation) => _disposed || generation != _generation;

  /// Экран на виду (true) или приложение свёрнуто (false). Возврат сразу
  /// опрашивает и отмечает прочитанным.
  void setActive(bool active) {
    if (_active == active) return;
    _active = active;
    if (active && state.status == SupportChatStatus.ready) {
      unawaited(poll().then((_) => _markRead()));
    }
  }

  Future<void> load() async {
    if (_disposed || !ref.mounted) return;
    final generation = ++_generation;
    state = state.copyWith(
      status: SupportChatStatus.loading,
      clearFailure: true,
    );
    try {
      final thread = await _repo.thread(limit: _firstPage);
      if (_stale(generation)) return;
      // What this phone has not got confirmed yet stays in the conversation.
      final local = state.messages.where(
        (m) => m.idEnc == null && m.delivery != SupportDelivery.sent,
      );
      _cursor = thread.messages.isEmpty ? null : thread.messages.last.idEnc;
      state = SupportChatState(
        messages: _ordered([...thread.messages, ...local]),
        conversation: thread.conversation,
        status: SupportChatStatus.ready,
        hasOlder: thread.hasOlder,
        disabled: state.disabled,
      );
      await _markRead();
    } on SupportFailure catch (error) {
      if (_stale(generation)) return;
      state = state.copyWith(status: SupportChatStatus.failed, failure: error);
    }
  }

  /// Новые строки (и состояние обращения) после [_cursor]. Ошибки молчат:
  /// следующий опрос повторит.
  Future<void> poll() async {
    if (_disposed ||
        !_active ||
        _polling == _generation ||
        state.status != SupportChatStatus.ready) {
      return;
    }
    final generation = _polling = _generation;
    var reload = false;
    try {
      final thread = await _repo.thread(afterIdEnc: _cursor);
      if (_stale(generation)) return;
      final known = state.conversation;
      final now = thread.conversation;
      // Another conversation began (this person wrote from another device, or after closing).
      if (known != null && now != null && now.idEnc != known.idEnc) {
        reload = true;
        return;
      }
      final have = {for (final m in state.messages) ?m.idEnc};
      final fresh = [
        for (final m in thread.messages)
          if (!have.contains(m.idEnc)) m,
      ];
      if (thread.messages.isNotEmpty) _cursor = thread.messages.last.idEnc;
      if (fresh.isEmpty && (now == null || now.status == known?.status)) return;
      // The server's conversation is the truth for status and unread; new lines join the list.
      state = state.copyWith(
        messages: fresh.isEmpty
            ? null
            : _ordered([...state.messages, ...fresh]),
        conversation: now,
      );
      if (fresh.any((m) => !m.isMine)) await _markRead();
    } on SupportFailure {
      // quiet: the next poll asks again
    } finally {
      if (_polling == generation) _polling = null;
      if (reload && !_stale(generation)) unawaited(load());
    }
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    final line = SupportMessage(
      clientId: ref.read(supportClientIdProvider)(),
      sender: SupportSender.person,
      text: text,
      at: DateTime.now().toUtc(),
      delivery: SupportDelivery.sending,
    );
    state = state.copyWith(
      messages: _ordered([...state.messages, line]),
      clearSendFailure: true,
    );
    await _deliver(line);
  }

  /// Повтор не отправившейся строки с тем же `clientId`.
  Future<void> retry(String clientId) async {
    final line = state.messages
        .where(
          (m) => m.clientId == clientId && m.delivery == SupportDelivery.failed,
        )
        .firstOrNull;
    if (line == null) return;
    _setDelivery(clientId, SupportDelivery.sending);
    state = state.copyWith(clearSendFailure: true);
    await _deliver(line);
  }

  Future<void> _deliver(SupportMessage line) async {
    final lifetime = _lifetime;
    bool gone() => _disposed || lifetime != _lifetime;
    final clientId = line.clientId!;
    try {
      final result = await _repo.send(
        text: line.text,
        clientId: clientId,
        lang: _lang,
      );
      if (gone()) return;
      final known = state.conversation;
      final switched =
          known != null && known.idEnc != result.conversation.idEnc;
      if (switched) {
        // The previous conversation was closed, this line began a new one: show that one.
        state = state.copyWith(
          messages: [
            for (final m in state.messages)
              if (m.clientId != clientId) m,
          ],
        );
        ref.invalidate(supportStateProvider);
        await load();
        return;
      }
      final have = {for (final m in state.messages) ?m.idEnc};
      state = state.copyWith(
        messages: _ordered([
          for (final m in state.messages)
            if (m.clientId != clientId) m,
          if (!have.contains(result.message.idEnc)) result.message,
        ]),
        conversation: result.conversation.copyWith(
          unread: state.conversation?.unread,
        ),
      );
      ref.invalidate(supportStateProvider);
    } on SupportFailure catch (error) {
      if (gone()) return;
      _setDelivery(clientId, SupportDelivery.failed);
      state = state.copyWith(
        sendFailure: error,
        disabled: error.kind == SupportFailureKind.disabled ? true : null,
      );
    }
  }

  /// Человек завершает обращение. Следующая его строка начнёт новое.
  Future<bool> close() async {
    final generation = _generation;
    final conversation = state.conversation;
    if (conversation == null || conversation.isClosed) return false;
    try {
      await _repo.close();
      if (_stale(generation)) return true;
      state = state.copyWith(
        conversation: conversation.copyWith(status: SupportStatus.closed),
      );
      ref.invalidate(supportStateProvider);
      return true;
    } on SupportFailure catch (error) {
      if (_stale(generation)) return false;
      state = state.copyWith(sendFailure: error);
      return false;
    }
  }

  Future<void> _markRead() async {
    final generation = _generation;
    final conversation = state.conversation;
    if (!_active || _disposed || conversation == null) return;
    if (conversation.unread == 0) return;
    try {
      await _repo.read(upToIdEnc: _cursor);
      if (_stale(generation)) return;
      final current = state.conversation;
      if (current != null) {
        state = state.copyWith(conversation: current.copyWith(unread: 0));
      }
      ref.invalidate(supportStateProvider);
    } on SupportFailure {
      // the next poll tries again
    }
  }

  void _setDelivery(String clientId, SupportDelivery delivery) {
    state = state.copyWith(
      messages: [
        for (final m in state.messages)
          if (m.clientId == clientId && m.idEnc == null)
            m.copyWith(delivery: delivery)
          else
            m,
      ],
    );
  }

  /// By time, and — for lines at the same instant — as they were added.
  List<SupportMessage> _ordered(List<SupportMessage> messages) {
    final indexed = [
      for (var i = 0; i < messages.length; i++) (i, messages[i]),
    ];
    indexed.sort((a, b) {
      final byTime = a.$2.at.compareTo(b.$2.at);
      return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
    });
    return [for (final entry in indexed) entry.$2];
  }
}
