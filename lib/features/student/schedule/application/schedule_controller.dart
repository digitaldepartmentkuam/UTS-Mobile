import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_schedule_repository.dart';
import '../domain/schedule_models.dart';
import '../domain/schedule_repository.dart';
import '../domain/attendance_models.dart';
import '../../attendance/application/attendance_summary_provider.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) {
  return ApiScheduleRepository.withHandler(ref.watch(apiHandlerProvider));
});

final scheduleProvider =
    AsyncNotifierProvider<ScheduleController, ScheduleState>(
      ScheduleController.new,
      retry: (_, _) => null,
    );

/// Current-week snapshot shared on first load, independent of week browsing.
final currentScheduleProvider = FutureProvider<ScheduleState>((ref) async {
  final repository = ref.watch(scheduleRepositoryProvider);
  final student = await repository.getStudent();
  final terms = await repository.getTerms();
  final now = DateTime.now();
  final term = selectTerm(terms, now);
  if (term == null) throw const ScheduleFailure(null, 'No academic terms');
  return _loadGrid(
    repository,
    student: student,
    terms: terms,
    term: term,
    week: academicWeek(term, now),
  );
}, retry: (_, _) => null);

/// Снимок расписания, выбранной недели и доступных фильтров UI.
class ScheduleState {
  const ScheduleState({
    required this.student,
    required this.terms,
    required this.term,
    required this.week,
    required this.sessions,
    required this.dates,
    required this.invalidDateCount,
    required this.undeterminedCount,
    this.isChangingWeek = false,
    this.changeError,
  });
  final StudentProfile student;
  final List<AcademicTerm> terms;
  final AcademicTerm term;
  final int week;
  final List<TimetableSession> sessions;
  final List<DateTime> dates;
  final int invalidDateCount;
  final int undeterminedCount;
  final bool isChangingWeek;
  final String? changeError;

  ScheduleState copyWith({bool? isChangingWeek, String? changeError}) =>
      ScheduleState(
        student: student,
        terms: terms,
        term: term,
        week: week,
        sessions: sessions,
        dates: dates,
        invalidDateCount: invalidDateCount,
        undeterminedCount: undeterminedCount,
        isChangingWeek: isChangingWeek ?? this.isChangingWeek,
        changeError: changeError,
      );
}

/// Загружает расписание студента и управляет навигацией по учебным неделям.
///
/// Расчёт отображаемых дней остаётся в application layer; HTTP и parsing
/// делегируются [ScheduleRepository].
class ScheduleController extends AsyncNotifier<ScheduleState> {
  int _requestId = 0;

  @override
  Future<ScheduleState> build() {
    _requestId++;
    ref.onDispose(() => _requestId++);
    return ref.watch(currentScheduleProvider.future);
  }

  Future<void> changeWeek(int delta) async {
    final current = state.value;
    if (current == null) return;
    final week = (current.week + delta).clamp(1, current.term.weeksCount);
    if (week == current.week) return;
    await _changeToWeek(current, week);
  }

  Future<void> goToCurrentWeek() async {
    final current = state.value;
    if (current == null) return;
    final week = academicWeek(current.term, DateTime.now());
    if (week == current.week) return;
    await _changeToWeek(current, week);
  }

  Future<void> _changeToWeek(ScheduleState current, int week) =>
      _changeSelection(current, current.term, week);

  Future<void> selectAcademicTerm(AcademicTerm term) async {
    final current = state.value;
    if (current == null) return;
    await _changeSelection(current, term, academicWeek(term, DateTime.now()));
  }

  Future<void> _changeSelection(
    ScheduleState current,
    AcademicTerm term,
    int week,
  ) async {
    final requestId = ++_requestId;
    final repository = ref.read(scheduleRepositoryProvider);
    state = AsyncData(current.copyWith(isChangingWeek: true));
    try {
      final result = await _loadGrid(
        repository,
        student: current.student,
        terms: current.terms,
        term: term,
        week: week,
      );
      if (ref.mounted && requestId == _requestId) state = AsyncData(result);
    } catch (error) {
      if (ref.mounted && requestId == _requestId) {
        state = AsyncData(current.copyWith(changeError: _messageFor(error)));
      }
    }
  }

  String _messageFor(Object error) {
    final status = error is ScheduleFailure ? error.statusCode : null;
    if (status != null) {
      return 'http:$status';
    }
    return 'network';
  }
}

final attendanceStatusProvider =
    FutureProvider.family<MyAttendanceStatus, String>((ref, sessionId) {
      return ref
          .watch(scheduleRepositoryProvider)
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
        .read(scheduleRepositoryProvider)
        .checkinWithPin(sessionIdEnc: sessionId, code: code),
  );

  Future<CheckinResult?> submitQr(String sessionId, String token) => _submit(
    sessionId,
    () => ref
        .read(scheduleRepositoryProvider)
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

Future<ScheduleState> _loadGrid(
  ScheduleRepository repository, {
  required StudentProfile student,
  required List<AcademicTerm> terms,
  required AcademicTerm term,
  required int week,
}) async {
  final grid = await repository.getGrid(
    termIdEnc: term.idEnc,
    groupIdEnc: student.groupIdEnc,
    week: week,
  );
  final filtered = filterForStudent(grid.sessions, student);
  if (kDebugMode) {
    final byDay = <int, int>{};
    for (final session in filtered.sessions) {
      byDay.update(
        session.date.weekday,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    debugPrint(
      '[schedule] sourceSessions=${grid.rawSessionCount} '
      'studentSubgroups=${student.subgroupIdsEnc.length} '
      'filteredSessions=${filtered.sessions.length} '
      'invalidDates=${grid.invalidDateCount} byWeekday=$byDay',
    );
  }
  return ScheduleState(
    student: student,
    terms: terms,
    term: term,
    week: week,
    sessions: filtered.sessions,
    dates: grid.dates,
    invalidDateCount: grid.invalidDateCount,
    undeterminedCount: filtered.undeterminedCount,
  );
}
