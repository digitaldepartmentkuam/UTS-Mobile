import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/admissions/calendar/data/mock_admission_calendar_repository.dart';
import 'package:flutter_application_1/features/admissions/calendar/domain/admission_event.dart';

enum AdmissionCalendarSource { mock, api }

class AdmissionCalendarSourceNotifier
    extends Notifier<AdmissionCalendarSource> {
  @override
  AdmissionCalendarSource build() =>
      kReleaseMode ? AdmissionCalendarSource.api : AdmissionCalendarSource.mock;

  void change(AdmissionCalendarSource source) => state = source;
}

final admissionCalendarSourceProvider =
    NotifierProvider<AdmissionCalendarSourceNotifier, AdmissionCalendarSource>(
      AdmissionCalendarSourceNotifier.new,
    );

final admissionCalendarRepositoryProvider =
    Provider<MockAdmissionCalendarRepository>(
      (ref) => MockAdmissionCalendarRepository(),
    );

final admissionEventsProvider = FutureProvider<List<AdmissionEvent>>((ref) {
  final locale = ref.watch(localeProvider);
  return ref
      .watch(admissionCalendarRepositoryProvider)
      .getEvents(languageCode: locale?.languageCode ?? 'ru');
});
