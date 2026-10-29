import 'package:flutter_application_1/features/admissions/calendar/domain/admission_event.dart';

abstract interface class AdmissionCalendarRepository {
  Future<List<AdmissionEvent>> getEvents({required String languageCode});
}
