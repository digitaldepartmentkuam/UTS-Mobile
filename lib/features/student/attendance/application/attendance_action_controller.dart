import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/attendance_models.dart';
import '../../schedule/application/schedule_repository_providers.dart';
import 'attendance_summary_provider.dart';

final attendanceStatusProvider =
    FutureProvider.family<MyAttendanceStatus, String>((ref, sessionId) {
      return ref
          .watch(attendanceCheckinRepositoryProvider)
          .getAttendanceStatus(sessionId);
    }, retry: (_, _) => null);

final attendanceActionProvider =
    NotifierProvider<
      AttendanceActionController,
      Map<String, AsyncValue<CheckinResult?>>
    >(AttendanceActionController.new);

/// Выполняет QR/PIN check-in и защищает UI от параллельной отправки.
class AttendanceActionController
    extends Notifier<Map<String, AsyncValue<CheckinResult?>>> {
  @override
  Map<String, AsyncValue<CheckinResult?>> build() => const {};

  Future<CheckinResult?> submitPin(String sessionId, String code) => _submit(
    sessionId,
    () => ref
        .read(attendanceCheckinRepositoryProvider)
        .checkinWithPin(sessionIdEnc: sessionId, code: code),
  );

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
    if (state[sessionId]?.isLoading == true) return null;
    state = {...state, sessionId: const AsyncLoading()};
    try {
      final result = await request();
      if (!ref.mounted) return result;
      state = {...state, sessionId: AsyncData(result)};
      ref.invalidate(attendanceStatusProvider(sessionId));
      ref.invalidate(myAttendanceSummaryProvider);
      // A failed status refresh must not undo an accepted check-in.
      try {
        await ref.read(attendanceStatusProvider(sessionId).future);
      } catch (_) {
        // The status provider retains its own error and can be retried.
      }
      return result;
    } catch (error, stackTrace) {
      if (ref.mounted) {
        state = {...state, sessionId: AsyncError(error, stackTrace)};
      }
      return null;
    }
  }
}
