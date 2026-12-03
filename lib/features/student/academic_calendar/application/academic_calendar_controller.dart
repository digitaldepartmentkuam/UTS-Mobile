import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/academic_calendar.dart';
import 'academic_calendar_repository_provider.dart';

final calendarYearsProvider = FutureProvider<List<CalendarYear>>(
  (ref) => ref.watch(academicCalendarRepositoryProvider).years(),
  retry: (_, _) => null,
);

// A session cache: mode/month changes never trigger reference requests.
final calendarTypesProvider = FutureProvider<List<AcademicPeriodType>>(
  (ref) => ref.watch(academicCalendarRepositoryProvider).types(),
  retry: (_, _) => null,
);

final calendarSelectionProvider = NotifierProvider<CalendarSelection, String?>(
  CalendarSelection.new,
);

class CalendarSelection extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String id) => state = id;
}

// A separate state per year prevents stale responses replacing a new selection.
// Auto-dispose drops in-flight results when the selected year or route changes.
final academicCalendarProvider = FutureProvider.autoDispose
    .family<AcademicCalendar, String>(
      (ref, yearId) =>
          ref.watch(academicCalendarRepositoryProvider).calendar(yearId),
      retry: (_, _) => null,
    );
