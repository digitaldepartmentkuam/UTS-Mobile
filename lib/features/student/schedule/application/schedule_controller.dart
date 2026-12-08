import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/schedule_models.dart';
import '../domain/schedule_repository.dart';

import 'schedule_repository_providers.dart';
export 'schedule_repository_providers.dart' show scheduleRepositoryProvider;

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
  final ScheduleFailure? changeError;

  ScheduleState copyWith({
    bool? isChangingWeek,
    ScheduleFailure? changeError,
  }) => ScheduleState(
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
        state = AsyncData(
          current.copyWith(
            changeError: error is ScheduleFailure
                ? error
                : ScheduleFailure(null, error),
          ),
        );
      }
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
  final filtered = grid.isStudentWeek
      ? ScheduleFilterResult(sessions: grid.sessions, undeterminedCount: 0)
      : filterForStudent(grid.sessions, student);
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
