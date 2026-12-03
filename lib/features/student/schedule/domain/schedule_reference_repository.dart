import 'schedule_references.dart';

abstract interface class ScheduleReferenceRepository {
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  });
  Future<Map<String, String>> getRooms();
  Future<Map<String, String>> getTeachers();
  Future<Map<String, String>> getGroups();
}
