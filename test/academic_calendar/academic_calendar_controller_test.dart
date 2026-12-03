import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/student/academic_calendar/application/academic_calendar_controller.dart';
import 'package:flutter_application_1/features/student/academic_calendar/application/academic_calendar_repository_provider.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar.dart';
import 'package:flutter_application_1/features/student/academic_calendar/domain/academic_calendar_repository.dart';

import 'calendar_fixture.dart';

class ControlledCalendarRepository implements AcademicCalendarRepository {
  final pending = <String, List<Completer<AcademicCalendar>>>{};
  int yearCalls = 0, typeCalls = 0;
  @override
  Future<AcademicCalendar> calendar(String id) {
    final request = Completer<AcademicCalendar>();
    pending.putIfAbsent(id, () => []).add(request);
    return request.future;
  }

  @override
  Future<List<CalendarYear>> years() async {
    yearCalls++;
    return [const CalendarYear('one', '2026-2027')];
  }

  @override
  Future<List<AcademicPeriodType>> types() async {
    typeCalls++;
    return sampleTypes();
  }
}

void main() {
  test('late year response cannot overwrite selected year state', () async {
    final repo = ControlledCalendarRepository();
    final c = ProviderContainer(
      overrides: [academicCalendarRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final old = c.listen(academicCalendarProvider('one'), (_, _) {});
    c.read(calendarSelectionProvider.notifier).select('one');
    final newer = c.listen(academicCalendarProvider('two'), (_, _) {});
    c.read(calendarSelectionProvider.notifier).select('two');
    repo.pending['two']!.single.complete(sampleCalendar());
    await c.read(academicCalendarProvider('two').future);
    repo.pending['one']!.single.completeError(StateError('late failure'));
    await c.pump();
    expect(c.read(calendarSelectionProvider), 'two');
    expect(c.read(academicCalendarProvider('two')).hasValue, isTrue);
    expect(c.read(academicCalendarProvider('one')).hasError, isTrue);
    old.close();
    newer.close();
  });
  test('dictionary and years cached across calendar selections', () async {
    final repo = ControlledCalendarRepository();
    final c = ProviderContainer(
      overrides: [academicCalendarRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await c.read(calendarTypesProvider.future);
    await c.read(calendarYearsProvider.future);
    c.read(calendarSelectionProvider.notifier).select('one');
    c.read(calendarSelectionProvider.notifier).select('two');
    await c.read(calendarTypesProvider.future);
    await c.read(calendarYearsProvider.future);
    expect(repo.typeCalls, 1);
    expect(repo.yearCalls, 1);
  });
  test('logout invalidation clears selection, reference caches and late user response', () async {
    final repo = ControlledCalendarRepository();
    final cleanup = Provider<void Function()>(
      (ref) =>
          () => invalidateUserSessionCache(ref),
    );
    final c = ProviderContainer(
      overrides: [academicCalendarRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await c.read(calendarTypesProvider.future);
    await c.read(calendarYearsProvider.future);
    c.read(calendarSelectionProvider.notifier).select('one');
    final listener = c.listen(academicCalendarProvider('one'), (_, _) {});
    final prior = repo.pending['one']!.single;
    c.read(cleanup)();
    await c.pump();
    expect(c.read(calendarSelectionProvider), isNull);
    prior.complete(sampleCalendar());
    await c.pump();
    expect(c.read(academicCalendarProvider('one')).isLoading, isTrue);
    expect(repo.pending['one']!.length, 2);
    await c.read(calendarTypesProvider.future);
    await c.read(calendarYearsProvider.future);
    expect(repo.typeCalls, 2);
    expect(repo.yearCalls, 2);
    listener.close();
  });
  test('dispose of year subscription discards pending response', () async {
    final repo = ControlledCalendarRepository();
    final c = ProviderContainer(
      overrides: [academicCalendarRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final listener = c.listen(academicCalendarProvider('one'), (_, _) {});
    final prior = repo.pending['one']!.single;
    listener.close();
    await c.pump();
    prior.complete(sampleCalendar());
    await c.pump();
    final newer = c.listen(academicCalendarProvider('one'), (_, _) {});
    expect(repo.pending['one']!.length, 2);
    expect(c.read(academicCalendarProvider('one')).isLoading, isTrue);
    newer.close();
  });
}
