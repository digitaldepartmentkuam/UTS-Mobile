import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../schedule/application/schedule_repository_providers.dart';
import '../domain/attendance_location.dart';
import '../domain/attendance_models.dart';
import 'attendance_location_provider.dart';
import 'attendance_summary_provider.dart';

export 'attendance_location_provider.dart'
    show attendanceLocationServiceProvider;

final attendanceLocationProgressProvider =
    NotifierProvider<
      AttendanceLocationProgressController,
      Map<String, AttendanceLocationProgress>
    >(AttendanceLocationProgressController.new);

class AttendanceLocationProgressController
    extends Notifier<Map<String, AttendanceLocationProgress>> {
  @override
  Map<String, AttendanceLocationProgress> build() => const {};
  void update(String session, AttendanceLocationProgress progress) {
    state = {...state, session: progress};
  }
}

final attendanceStatusProvider = FutureProvider.autoDispose
    .family<MyAttendanceStatus, String>((ref, sessionId) async {
      final status = await ref
          .read(confirmedAttendanceProvider.notifier)
          .load(sessionId);
      if (!ref.mounted) return status;
      final transition = switch (status.codeState) {
        AttendanceCodeState.open => status.codeClosesAt,
        AttendanceCodeState.notYet => status.codeOpensAt,
        _ => null,
      };
      final delay = transition?.difference(DateTime.now());
      if (delay != null && !delay.isNegative) {
        final timer = Timer(
          delay + const Duration(seconds: 1),
          ref.invalidateSelf,
        );
        ref.onDispose(timer.cancel);
      }
      return status;
    }, retry: (_, _) => null);

typedef ConfirmedAttendance = ({AttendanceCheckinStatus status, bool stale});

/// Shared, session-scoped status for cards. Reading it performs no network work.
final confirmedAttendanceProvider =
    NotifierProvider<
      ConfirmedAttendanceController,
      Map<String, ConfirmedAttendance>
    >(ConfirmedAttendanceController.new);

class ConfirmedAttendanceController
    extends Notifier<Map<String, ConfirmedAttendance>> {
  final _loads = <String, Future<MyAttendanceStatus>>{};
  final _refreshes = <String, Future<MyAttendanceStatus>>{};
  String? _recentSession;

  @override
  Map<String, ConfirmedAttendance> build() {
    _loads.clear();
    _refreshes.clear();
    _recentSession = null;
    final lifecycle = ref;
    final generations = lifecycle
        .read(sessionCoordinatorProvider)
        .generations
        .listen((_) => _invalidateAfterSessionChange(lifecycle));
    lifecycle.onDispose(() => unawaited(generations.cancel()));
    return const {};
  }

  Future<MyAttendanceStatus> load(
    String sessionId, {
    bool updateRecent = true,
  }) {
    if (updateRecent) _recentSession = sessionId;
    final pending = _loads[sessionId];
    if (pending != null) return pending;
    late final Future<MyAttendanceStatus> flight;
    flight = (() async {
      final coordinator = ref.read(sessionCoordinatorProvider);
      final generation = coordinator.generation;
      // The Future is registered before its completion can publish a snapshot.
      final load = Future.sync(
        () => ref
            .read(attendanceCheckinRepositoryProvider)
            .getAttendanceStatus(sessionId),
      );
      try {
        final result = await load;
        if (ref.mounted &&
            coordinator.isCurrent(generation) &&
            identical(_loads[sessionId], flight)) {
          final next = {...state};
          if (result.marked) {
            next[sessionId] = (
              status: AttendanceCheckinStatus.fromServer(result.status),
              stale: false,
            );
          } else {
            next.remove(sessionId);
          }
          state = next;
        }
        return result;
      } catch (_) {
        if (ref.mounted &&
            coordinator.isCurrent(generation) &&
            identical(_loads[sessionId], flight)) {
          final previous = state[sessionId];
          if (previous != null) {
            state = {
              ...state,
              sessionId: (status: previous.status, stale: true),
            };
          }
        }
        rethrow;
      } finally {
        if (identical(_loads[sessionId], flight)) {
          _loads.remove(sessionId);
        }
        if (identical(_refreshes[sessionId], flight)) {
          _refreshes.remove(sessionId);
        }
      }
    })();
    _loads[sessionId] = flight;
    return flight;
  }

  void discardEarlierLoad(String sessionId) => _loads.remove(sessionId);

  Future<MyAttendanceStatus> refreshStatus(String sessionId) {
    final active = _refreshes[sessionId];
    if (active != null && identical(_loads[sessionId], active)) return active;
    discardEarlierLoad(sessionId);
    ref.invalidate(attendanceStatusProvider(sessionId));
    final result = ref.read(attendanceStatusProvider(sessionId).future);
    final flight = _loads[sessionId];
    if (flight != null) _refreshes[sessionId] = flight;
    return result;
  }

  void accept(String sessionId, int status) {
    _loads.remove(sessionId);
    _recentSession = sessionId;
    state = {
      ...state,
      sessionId: (
        status: AttendanceCheckinStatus.fromServer(status),
        stale: false,
      ),
    };
  }

  /// The server only supports one lesson per request. Other cached marks remain
  /// visible as last known values until that lesson is opened again.
  Future<void> refreshRecent() async {
    final sessionId = _recentSession;
    if (sessionId == null) return;
    try {
      await refreshStatus(sessionId);
    } catch (_) {
      // The last known mark stays visible. Details expose the refresh error.
    }
  }
}

enum AttendanceVerification {
  checking,
  unconfirmed,
  checkFailed,
  retryAvailable,
}

class AttendanceCheckinOutcome {
  const AttendanceCheckinOutcome.receipt(CheckinResult this.receipt)
    : verified = null,
      verification = null;
  const AttendanceCheckinOutcome.verified(MyAttendanceStatus this.verified)
    : receipt = null,
      verification = null;
  const AttendanceCheckinOutcome.verification(
    AttendanceVerification this.verification,
  ) : receipt = null,
      verified = null;

  final CheckinResult? receipt;
  final MyAttendanceStatus? verified;
  final AttendanceVerification? verification;
  CheckinVerdict? get verdict => receipt?.verdict;
}

final attendanceActionProvider =
    NotifierProvider<
      AttendanceActionController,
      Map<String, AsyncValue<AttendanceCheckinOutcome>>
    >(AttendanceActionController.new);

/// Выполняет QR/PIN check-in и защищает UI от параллельной отправки.
class AttendanceActionController
    extends Notifier<Map<String, AsyncValue<AttendanceCheckinOutcome>>> {
  static const locationWindow = Duration(minutes: 10);
  final Map<String, ({DateTime at, int generation})> _locationPending = {};
  final Set<String> _locationSent = {};
  bool _locationBusy = false;
  int _epoch = 0;
  final _unmarkedReads = <String>{};
  @override
  Map<String, AsyncValue<AttendanceCheckinOutcome>> build() {
    ++_epoch;
    _locationPending.clear();
    _locationSent.clear();
    _locationBusy = false;
    _unmarkedReads.clear();
    final location = ref.read(attendanceLocationServiceProvider);
    final lifecycle = ref;
    final generations = lifecycle
        .read(sessionCoordinatorProvider)
        .generations
        .listen((_) {
          location.cancel();
          _invalidateAfterSessionChange(lifecycle);
        });
    ref.onDispose(() {
      ++_epoch;
      location.cancel();
      unawaited(generations.cancel());
    });
    return const {};
  }

  bool _current(int epoch, int generation) =>
      ref.mounted &&
      epoch == _epoch &&
      ref.read(sessionCoordinatorProvider).isCurrent(generation);

  Future<void> sendRequestedLocation(
    String sessionId, {
    required Future<bool> Function() explain,
  }) async {
    if (!ref.mounted) return;
    final pending = _locationPending[sessionId];
    if (pending == null || _locationSent.contains(sessionId) || _locationBusy) {
      return;
    }
    final epoch = _epoch;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    if (pending.generation != generation) return;
    final service = ref.read(attendanceLocationServiceProvider);
    if (!service.isForeground) return;
    final repository = ref.read(attendanceLocationRepositoryProvider);
    bool active() =>
        _current(epoch, generation) &&
        service.isForeground &&
        DateTime.now().difference(pending.at) < locationWindow;
    if (!active()) return;
    _locationBusy = true;
    _locationSent.add(sessionId);
    ref
        .read(attendanceLocationProgressProvider.notifier)
        .update(sessionId, AttendanceLocationProgress.requesting);
    try {
      final consent = await explain();
      if (!active()) return;
      AttendanceLocation location;
      try {
        location = consent
            ? await service.locate()
            : const AttendanceLocation(AttendanceLocationStatus.denied);
      } on TimeoutException {
        location = const AttendanceLocation(AttendanceLocationStatus.timeout);
      } catch (_) {
        location = const AttendanceLocation(
          AttendanceLocationStatus.unavailable,
        );
      }
      if (!active()) return;
      final receipt = await repository.sendLocation(
        sessionIdEnc: sessionId,
        location: location,
      );
      if (!active()) return;
      ref
          .read(attendanceLocationProgressProvider.notifier)
          .update(
            sessionId,
            receipt.saved
                ? AttendanceLocationProgress.saved
                : AttendanceLocationProgress.notSaved,
          );
    } catch (_) {
      if (_current(epoch, generation)) {
        ref
            .read(attendanceLocationProgressProvider.notifier)
            .update(sessionId, AttendanceLocationProgress.notSaved);
      }
    } finally {
      if (epoch == _epoch) _locationBusy = false;
      if (_current(epoch, generation) &&
          ref.read(attendanceLocationProgressProvider)[sessionId] ==
              AttendanceLocationProgress.requesting) {
        ref
            .read(attendanceLocationProgressProvider.notifier)
            .update(sessionId, AttendanceLocationProgress.notSaved);
      }
    }
  }

  Future<CheckinResult?> submitPin(String sessionId, String code) =>
      _submit(sessionId, () {
        if (!isValidAttendancePin(code)) {
          throw const AttendanceFailure(
            statusCode: null,
            code: AttendanceFailureCode.digits,
          );
        }
        return ref
            .read(attendanceCheckinRepositoryProvider)
            .checkinWithPin(sessionIdEnc: sessionId, code: code);
      });

  Future<CheckinResult?> submitQr(String sessionId, String token) => _submit(
    sessionId,
    () => ref
        .read(attendanceCheckinRepositoryProvider)
        .checkinWithQr(sessionIdEnc: sessionId, token: token),
  );

  Future<CheckinResult?> _submit(
    String sessionId,
    Future<CheckinResult> Function() request,
  ) async {
    if (!ref.mounted) return null;
    final current = state[sessionId];
    if (current?.isLoading == true ||
        current?.value?.verification != null ||
        _waitingForRetry(current?.error)) {
      return null;
    }
    final epoch = _epoch;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    state = {...state, sessionId: const AsyncLoading()};
    try {
      final result = await request();
      if (!_current(epoch, generation)) return null;
      ref
          .read(confirmedAttendanceProvider.notifier)
          .accept(sessionId, result.status);
      state = {
        ...state,
        sessionId: AsyncData(AttendanceCheckinOutcome.receipt(result)),
      };
      if (result.askLocation && !_locationSent.contains(sessionId)) {
        _locationPending[sessionId] = (
          at: DateTime.now(),
          generation: generation,
        );
      }
      ref.invalidate(attendanceStatusProvider(sessionId));
      ref.invalidate(myAttendanceSummaryProvider);
      // A failed status refresh must not undo an accepted check-in.
      unawaited(
        ref
            .read(attendanceStatusProvider(sessionId).future)
            .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
      );
      return result;
    } catch (error, stackTrace) {
      if (_current(epoch, generation)) {
        if (error is TimeoutException ||
            error is AttendanceFailure && error.mayHaveCommitted) {
          ref
              .read(confirmedAttendanceProvider.notifier)
              .discardEarlierLoad(sessionId);
          await _verify(sessionId, epoch, generation);
        } else {
          state = {...state, sessionId: AsyncError(error, stackTrace)};
        }
      }
      return null;
    }
  }

  Future<void> checkStatus(String sessionId) async {
    final verification = state[sessionId]?.value?.verification;
    if (verification == null ||
        verification == AttendanceVerification.checking) {
      return;
    }
    await _verify(
      sessionId,
      _epoch,
      ref.read(sessionCoordinatorProvider).generation,
    );
  }

  bool allowRetryAfterVerification(String sessionId) {
    if (state[sessionId]?.value?.verification !=
        AttendanceVerification.retryAvailable) {
      return false;
    }
    _unmarkedReads.remove(sessionId);
    state = {...state}..remove(sessionId);
    return true;
  }

  bool _waitingForRetry(Object? error) =>
      error is AttendanceFailure &&
      error.retryAt?.isAfter(DateTime.now()) == true;

  void dismissResult(String sessionId) {
    final result = state[sessionId];
    if (result == null ||
        result.isLoading ||
        result.value?.verification != null ||
        _waitingForRetry(result.error)) {
      return;
    }
    state = {...state}..remove(sessionId);
  }

  Future<void> _verify(String sessionId, int epoch, int generation) async {
    var verification = AttendanceVerification.unconfirmed;
    state = {
      ...state,
      sessionId: const AsyncData(
        AttendanceCheckinOutcome.verification(AttendanceVerification.checking),
      ),
    };
    if (sessionId.isNotEmpty) {
      try {
        final status = await ref
            .read(confirmedAttendanceProvider.notifier)
            .refreshStatus(sessionId);
        if (!_current(epoch, generation)) return;
        if (status.marked &&
            AttendanceCheckinStatus.fromServer(status.status) !=
                AttendanceCheckinStatus.unknown) {
          _unmarkedReads.remove(sessionId);
          state = {
            ...state,
            sessionId: AsyncData(AttendanceCheckinOutcome.verified(status)),
          };
          ref.invalidate(myAttendanceSummaryProvider);
          return;
        }
        if (!status.marked) {
          if (!_unmarkedReads.add(sessionId)) {
            verification = AttendanceVerification.retryAvailable;
          }
        } else {
          _unmarkedReads.remove(sessionId);
        }
      } catch (_) {
        if (!_current(epoch, generation)) return;
        _unmarkedReads.remove(sessionId);
        verification = AttendanceVerification.checkFailed;
      }
    }
    if (_current(epoch, generation)) {
      state = {
        ...state,
        sessionId: AsyncData(
          AttendanceCheckinOutcome.verification(verification),
        ),
      };
    }
  }
}

void _invalidateAfterSessionChange(Ref lifecycle) {
  // The coordinator also emits synchronously during container disposal.
  scheduleMicrotask(() {
    if (lifecycle.mounted) lifecycle.invalidateSelf();
  });
}
