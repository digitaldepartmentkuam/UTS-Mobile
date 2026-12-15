import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../../../core/network/session_coordinator.dart';
import '../../../student/academic_calendar/data/academic_calendar_dto.dart';
import '../../../student/academic_calendar/domain/academic_calendar.dart';
import '../data/api_admission_calendar_repository.dart';
import '../domain/admission_event.dart';

final publicCalendarRepositoryProvider = Provider(
  (ref) => ApiAdmissionCalendarRepository(ref.watch(apiHandlerProvider)),
);
final publicCalendarProvider =
    FutureProvider.family<List<AdmissionEvent>, String?>(
      (ref, year) => ref.watch(publicCalendarRepositoryProvider).events(year),
      retry: (_, _) => null,
    );

// This optional directory belongs to an anonymous screen. A denial must not
// refresh or terminate the mobile session and recreate the entire provider graph.
final admissionYearsProvider = FutureProvider<List<CalendarYear>>((ref) async {
  final handler = ref.watch(apiHandlerProvider);
  final cancel = CancelToken();
  ref.onDispose(() => cancel.cancel('Calendar screen disposed'));
  final response = await handler
      .getData<List<CalendarYear>>(
        '/api/academicyear/all',
        options: sessionOptions(SessionRequestPolicy.public),
        cancelToken: cancel,
        decode: (data) => calendarRows(data, decodeCalendarYear),
      )
      .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          cancel.cancel('Year directory deadline exceeded');
          throw const AdmissionCalendarFailure('timeout');
        },
      );
  return response.data;
}, retry: (_, _) => null);
