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
  @override
  Future<ScheduleState> build() {
    final repository = ref.watch(scheduleRepositoryProvider);
    return _loadInitial(repository);
  }

  Future<ScheduleState> _loadInitial(ScheduleRepository repository) async {
    final student = await repository.getStudent();
    final terms = await repository.getTerms();
    final term = selectTerm(terms, DateTime.now());
    if (term == null) throw const ScheduleFailure(null, 'No academic terms');
    return _loadGrid(
      student: student,
      terms: terms,
      term: term,
      week: academicWeek(term, DateTime.now()),
    );
  }

  Future<ScheduleState> _loadGrid({
    required StudentProfile student,
    required List<AcademicTerm> terms,
    required AcademicTerm term,
    required int week,
  }) async {
    final grid = await ref
        .read(scheduleRepositoryProvider)
        .getGrid(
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

  Future<void> _changeToWeek(ScheduleState current, int week) async {
    state = AsyncData(current.copyWith(isChangingWeek: true));
    try {
      state = AsyncData(
        await _loadGrid(
          student: current.student,
          terms: current.terms,
          term: current.term,
          week: week,
        ),
      );
    } catch (error) {
      state = AsyncData(current.copyWith(changeError: _messageFor(error)));
    }
  }

  Future<void> selectAcademicTerm(AcademicTerm term) async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(isChangingWeek: true));
    try {
      state = AsyncData(
        await _loadGrid(
          student: current.student,
          terms: current.terms,
          term: term,
          week: academicWeek(term, DateTime.now()),
        ),
      );
    } catch (error) {
      state = AsyncData(current.copyWith(changeError: _messageFor(error)));
    }
  }

  String _messageFor(Object error) {
    final status = error is ScheduleFailure ? error.statusCode : null;
    if (status != null) {
      return 'Не удалось загрузить неделю (HTTP $status)';
    }
    return 'Не удалось загрузить неделю. Проверьте подключение.';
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
      state = {...state, sessionId: AsyncData(result)};
      ref.invalidate(attendanceStatusProvider(sessionId));
      ref.invalidate(myAttendanceSummaryProvider);
      await ref.read(attendanceStatusProvider(sessionId).future);
      return result;
    } catch (error, stackTrace) {
      state = {...state, sessionId: AsyncError(error, stackTrace)};
      return null;
    }
  }
}
