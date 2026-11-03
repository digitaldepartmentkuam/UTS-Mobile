import 'schedule_models.dart';
import 'schedule_references.dart';
import 'attendance_models.dart';

/// Контракт расписания, справочников и attendance check-in студента.
///
/// Реализация сохраняет typed failures и protected session policy каждого
/// endpoint; изменяющие операции не должны автоматически повторяться.
abstract interface class ScheduleRepository {
  Future<StudentProfile> getStudent();
  Future<List<AcademicTerm>> getTerms();
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  });
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc);
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  });
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  });
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  });
  Future<Map<String, String>> getRooms();
  Future<Map<String, String>> getTeachers();
  Future<Map<String, String>> getGroups();
}

/// Ошибка получения или проверки данных расписания.
class ScheduleFailure implements Exception {
  const ScheduleFailure(this.statusCode, [this.cause]);
  final int? statusCode;
  final Object? cause;
}
