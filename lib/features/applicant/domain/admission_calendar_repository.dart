import '../data/models/admission_event.dart';

abstract interface class AdmissionCalendarRepository {
  Future<List<AdmissionEvent>> getEvents({required String languageCode});
}
