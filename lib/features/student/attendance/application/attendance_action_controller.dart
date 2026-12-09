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

final attendanceStatusProvider =
    FutureProvider.autoDispose.family<MyAttendanceStatus, String>((ref, sessionId) async {
      final status = await ref.watch(attendanceCheckinRepositoryProvider)
          .getAttendanceStatus(sessionId);
      if (!ref.mounted) return status;
      final transition = switch (status.codeState) {
        AttendanceCodeState.open => status.codeClosesAt,
        AttendanceCodeState.notYet => status.codeOpensAt,
        _ => null,
      };
      final delay = transition?.difference(DateTime.now());
      if (delay != null && !delay.isNegative) {
        final timer = Timer(delay + const Duration(seconds: 1), ref.invalidateSelf);
        ref.onDispose(timer.cancel);
      }
      return status;
    }, retry: (_, _) => null);

final attendanceActionProvider =
    NotifierProvider<
      AttendanceActionController,
      Map<String, AsyncValue<CheckinResult?>>
    >(AttendanceActionController.new);

/// Выполняет QR/PIN check-in и защищает UI от параллельной отправки.
class AttendanceActionController
    extends Notifier<Map<String, AsyncValue<CheckinResult?>>> {
  static const locationWindow = Duration(minutes: 10);
  final Map<String, ({DateTime at, int generation})> _locationPending = {};
  final Set<String> _locationSent = {};
  bool _locationBusy = false;
  int _epoch = 0;
  @override
  Map<String, AsyncValue<CheckinResult?>> build() {
    ++_epoch;
    _locationPending.clear();
    _locationSent.clear();
    _locationBusy = false;
    final location = ref.read(attendanceLocationServiceProvider);
    final generations = ref
        .read(sessionCoordinatorProvider)
        .generations
        .listen((_) => location.cancel());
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
    if (state[sessionId]?.isLoading == true) return null;
    final epoch = _epoch;
    final generation = ref.read(sessionCoordinatorProvider).generation;
    state = {...state, sessionId: const AsyncLoading()};
    try {
      final result = await request();
      if (!_current(epoch, generation)) return null;
      state = {...state, sessionId: AsyncData(result)};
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
        state = {...state, sessionId: AsyncError(error, stackTrace)};
      }
      return null;
    }
  }
}
