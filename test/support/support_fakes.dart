import 'dart:async';

import 'package:flutter_application_1/features/support/domain/support_models.dart';
import 'package:flutter_application_1/features/support/domain/support_repository.dart';

final _base = DateTime.utc(2026, 12, 10, 9);

/// A line the server holds. [minute] orders lines in time.
SupportMessage serverLine(
  String id,
  SupportSender sender,
  String text, {
  int minute = 0,
}) => SupportMessage(
  idEnc: id,
  sender: sender,
  text: text,
  at: _base.add(Duration(minutes: minute)),
);

SupportConversation supportConversation({
  String id = 'c1',
  SupportStatus status = SupportStatus.open,
  int unread = 0,
}) => SupportConversation(
  idEnc: id,
  status: status,
  startedAt: _base,
  lastMessageAt: _base,
  unread: unread,
);

SupportState supportState({
  bool enabled = true,
  String phone = '+7 700 000 00 00',
  String hours = 'Пн–Пт 9:00–18:00',
  int maxLength = 2000,
  SupportConversation? conversation,
}) => SupportState(
  enabled: enabled,
  callCenterPhone: phone,
  workingHours: hours,
  maxLength: maxLength,
  conversation: conversation,
);

/// A scriptable server for the support chat: it keeps one conversation's lines
/// and answers the way the real service does (page without a cursor, newer lines
/// with one, a repeated `clientId` is taken once, `unread` counts support's lines).
class FakeSupportRepository implements SupportRepository {
  FakeSupportRepository({
    this.stateValue,
    List<SupportMessage>? lines,
    this.conversation,
  }) : lines = lines ?? [];

  SupportState? stateValue;
  final List<SupportMessage> lines;
  SupportConversation? conversation;

  /// What the next calls throw, in order (a call with an empty queue succeeds).
  final List<SupportFailure> sendFailures = [];
  final List<SupportFailure> threadFailures = [];
  SupportFailure? stateFailure;
  SupportFailure? readFailure;
  SupportFailure? closeFailure;

  /// Held back until completed, to test in-flight behaviour.
  Completer<void>? holdSend;
  Completer<void>? holdThread;

  final List<String?> threadCursors = [];
  final List<({String text, String clientId, String lang})> sends = [];
  final List<String?> reads = [];
  int closes = 0;
  int stateCalls = 0;

  int _next = 100;
  int _minute = 50;
  final Map<String, SupportMessage> _byClientId = {};

  /// A line the other side writes between two polls.
  void arrives(SupportSender sender, String text) {
    lines.add(serverLine('m${_next++}', sender, text, minute: _minute++));
    final c = conversation ?? supportConversation();
    conversation = supportConversation(
      id: c.idEnc,
      status: sender == SupportSender.person
          ? SupportStatus.open
          : SupportStatus.pending,
      unread: sender == SupportSender.person ? c.unread : c.unread + 1,
    );
  }

  @override
  Future<SupportState> state({required String lang}) async {
    stateCalls++;
    if (stateFailure != null) throw stateFailure!;
    return stateValue ?? supportState(conversation: conversation);
  }

  @override
  Future<SupportThread> thread({String? afterIdEnc, int? limit}) async {
    threadCursors.add(afterIdEnc);
    if (holdThread != null) await holdThread!.future;
    if (threadFailures.isNotEmpty) throw threadFailures.removeAt(0);
    var result = List<SupportMessage>.of(lines);
    if (afterIdEnc != null) {
      final i = result.indexWhere((m) => m.idEnc == afterIdEnc);
      result = result.sublist(i + 1);
    } else if (limit != null && result.length > limit) {
      result = result.sublist(result.length - limit);
    }
    return SupportThread(conversation: conversation, messages: result);
  }

  @override
  Future<SupportSendResult> send({
    required String text,
    required String clientId,
    required String lang,
  }) async {
    sends.add((text: text, clientId: clientId, lang: lang));
    // A refused send leaves nothing behind; an accepted one is recorded BEFORE the answer
    // travels back (holdSend = the answer is slow), so a poll can already see the line.
    if (sendFailures.isNotEmpty) throw sendFailures.removeAt(0);
    final known = _byClientId[clientId];
    if (known != null) {
      if (holdSend != null) await holdSend!.future;
      return SupportSendResult(
        message: known,
        conversation: conversation!,
        duplicate: true,
      );
    }
    final message = serverLine(
      'm${_next++}',
      SupportSender.person,
      text,
      minute: _minute++,
    );
    lines.add(message);
    _byClientId[clientId] = message;
    final c = conversation;
    final starting = c == null || c.isClosed;
    conversation = supportConversation(
      id: starting ? 'c${_next++}' : c.idEnc,
      status: SupportStatus.open,
      unread: starting ? 0 : c.unread,
    );
    if (starting) {
      // A new conversation: the old lines are not part of it any more.
      lines
        ..clear()
        ..add(message);
    }
    if (holdSend != null) await holdSend!.future;
    return SupportSendResult(
      message: message,
      conversation: conversation!,
      duplicate: false,
    );
  }

  @override
  Future<int> read({String? upToIdEnc}) async {
    reads.add(upToIdEnc);
    if (readFailure != null) throw readFailure!;
    final c = conversation;
    if (c != null) {
      conversation = supportConversation(id: c.idEnc, status: c.status);
    }
    return 0;
  }

  @override
  Future<void> close() async {
    closes++;
    if (closeFailure != null) throw closeFailure!;
    final c = conversation;
    if (c != null) {
      conversation = supportConversation(
        id: c.idEnc,
        status: SupportStatus.closed,
        unread: c.unread,
      );
    }
  }
}
