import 'dart:async';

import 'package:dio/dio.dart';

const sessionPolicyExtraKey = 'uts.session.policy';
const sessionGenerationExtraKey = 'uts.session.generation';
const sessionNoAuthReplayExtraKey = 'uts.session.noAuthReplay';

/// Контекст запроса, определяющий допустимую семантику HTTP 401.
enum SessionRequestPolicy { public, login, protected, logout }

final protectedSessionOptions = Options(
  extra: const {sessionPolicyExtraKey: SessionRequestPolicy.protected},
);

Options sessionOptions(SessionRequestPolicy policy) =>
    Options(extra: {sessionPolicyExtraKey: policy});

/// Однократное уведомление об истечении конкретного поколения сессии.
class SessionExpiredEvent {
  const SessionExpiredEvent(this.generation);

  final int generation;
}

/// Координирует жизненный цикл пользовательских сессий через поколения.
///
/// Поколение монотонно увеличивается при очистке сессии. Запросы, storage
/// operations и HTTP 401 от старых поколений не могут повлиять на новое.
class SessionCoordinator {
  static final process = SessionCoordinator();
  int _generation = 0;
  final _expired = StreamController<SessionExpiredEvent>.broadcast(sync: true);
  final _generations = StreamController<int>.broadcast(sync: true);
  final Set<int> _reportedGenerations = <int>{};
  static Future<void> _storageTail = Future<void>.value();

  int get generation => _generation;
  Stream<SessionExpiredEvent> get expiredSessions => _expired.stream;
  Stream<int> get generations => _generations.stream;

  bool isCurrent(int generation) => generation == _generation;

  void reportUnauthorized(int generation) {
    if (!isCurrent(generation) || !_reportedGenerations.add(generation)) return;
    _expired.add(SessionExpiredEvent(generation));
  }

  int? advance(int expectedGeneration) {
    if (!isCurrent(expectedGeneration)) return null;
    _generation++;
    _reportedGenerations.removeWhere((value) => value < _generation);
    _generations.add(_generation);
    return _generation;
  }

  Future<T?> runStorage<T>(int generation, Future<T> Function() operation) {
    final completer = Completer<T?>();
    _storageTail = _storageTail.catchError((_) {}).then((_) async {
      if (!isCurrent(generation)) {
        completer.complete(null);
        return;
      }
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> dispose() async {
    _generation++;
    _generations.add(_generation);
    await _generations.close();
    await _expired.close();
  }
}
