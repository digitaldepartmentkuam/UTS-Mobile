import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../maintenance/application/maintenance_controller.dart';
import '../domain/schedule_models.dart';
import '../domain/schedule_repository.dart';

import 'schedule_repository_providers.dart';
export 'schedule_repository_providers.dart' show scheduleRepositoryProvider;

final scheduleProvider =
    AsyncNotifierProvider<ScheduleController, ScheduleState>(
      ScheduleController.new,
      retry: (_, _) => null,
    );

final scheduleNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// The schedule uses the campus wall clock from the shared app config.
final scheduleCampusNowProvider = Provider<DateTime Function()>((ref) {
  final fallback = ref.watch(scheduleNowProvider);
  final config = ref.watch(maintenanceProvider.notifier);
  final offset = ref.watch(
    maintenanceProvider.select((_) => config.campusOffsetMinutes),
  );
  if (offset == null) {
    // The campus uses UTC+5 even when the device is abroad.
    if (fallback != DateTime.now) return fallback;
    return () => fallback().toUtc().add(const Duration(hours: 5));
  }
  return () =>
      config.estimatedServerTime.toUtc().add(Duration(minutes: offset));
});

/// Current-week snapshot shared with Schedule, independent of week browsing.
final currentScheduleProvider =
    AsyncNotifierProvider<CurrentScheduleController, ScheduleState>(
      CurrentScheduleController.new,
      retry: (_, _) => null,
    );

class CurrentScheduleController extends AsyncNotifier<ScheduleState> {
  Future<ScheduleState> loadFollowingWeek(
    ScheduleState current,
    AcademicTerm term,
    int week,
  ) => _loadGrid(
    ref.read(scheduleRepositoryProvider),
    student: current.student,
    terms: current.terms,
    term: term,
    week: week,
  );

  @override
  Future<ScheduleState> build() async {
    final repository = ref.watch(scheduleRepositoryProvider);
    final now = ref.watch(scheduleCampusNowProvider);
    Timer? midnight;
    AppLifecycleListener? lifecycle;
    var disposed = false;
    var refreshing = false;
    ref.onDispose(() {
      disposed = true;
      midnight?.cancel();
      lifecycle?.dispose();
    });

    var loadedAt = now();
    var current = await _loadCurrentSchedule(repository, loadedAt);
    if (disposed) return current;

    Future<void> check() async {
      if (disposed || refreshing) return;
      final checkedAt = now();
      final term = selectTerm(current.terms, checkedAt)!;
      if (term.idEnc == current.term.idEnc &&
          academicWeek(term, checkedAt) == current.week &&
          term.contains(checkedAt) == term.contains(loadedAt)) {
        return;
      }

      refreshing = true;
      try {
        final refreshed = await _loadCurrentSchedule(repository, checkedAt);
        if (disposed) return;
        loadedAt = checkedAt;
        current = refreshed;
        state = AsyncData(refreshed);
      } catch (error, stackTrace) {
        if (!disposed) state = AsyncError(error, stackTrace);
      } finally {
        refreshing = false;
      }
    }

    void armMidnight() {
      midnight?.cancel();
      final time = now();
      final nextDay = time.isUtc
          ? DateTime.utc(time.year, time.month, time.day + 1)
          : DateTime(time.year, time.month, time.day + 1);
      midnight = Timer(nextDay.difference(time), () {
        armMidnight();
        unawaited(check());
      });
    }

    void resume() {
      armMidnight();
      unawaited(check());
    }

    lifecycle = AppLifecycleListener(
      onResume: resume,
      onHide: () => midnight?.cancel(),
    );
    ref.onCancel(() => midnight?.cancel());
    ref.onResume(resume);
    armMidnight();
    return current;
  }
}

Future<ScheduleState> _loadCurrentSchedule(
  ScheduleRepository repository,
  DateTime now,
) async {
  final student = await repository.getStudent();
  final terms = await repository.getTerms();
  final term = selectTerm(terms, now);
  if (term == null) throw const ScheduleFailure(null, 'No academic terms');
  return _loadGrid(
    repository,
    student: student,
    terms: terms,
    term: term,
    week: academicWeek(term, now),
  );
}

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
  bool _browsing = false;

  @override
  Future<ScheduleState> build() {
    _requestId++;
    _browsing = false;
    ref.onDispose(() => _requestId++);
    ref.listen(currentScheduleProvider, (_, next) {
      if (next.isLoading) {
        // Explicit refresh replaces the snapshot and discards pending browsing.
        _requestId++;
        _browsing = false;
      }
      if (!_browsing) state = next;
    });
    return ref.read(currentScheduleProvider.future);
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
    final week = academicWeek(
      current.term,
      ref.read(scheduleCampusNowProvider)(),
    );
    if (week == current.week) return;
    await _changeToWeek(current, week);
  }

  Future<void> _changeToWeek(ScheduleState current, int week) =>
      _changeSelection(current, current.term, week);

  Future<void> selectAcademicTerm(AcademicTerm term) async {
    final current = state.value;
    if (current == null) return;
    await _changeSelection(
      current,
      term,
      academicWeek(term, ref.read(scheduleCampusNowProvider)()),
    );
  }

  Future<void> _changeSelection(
    ScheduleState current,
    AcademicTerm term,
    int week,
  ) async {
    final requestId = ++_requestId;
    _browsing = true;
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
