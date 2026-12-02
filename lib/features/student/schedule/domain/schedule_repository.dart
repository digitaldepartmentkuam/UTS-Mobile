import 'schedule_models.dart';

/// Контракт профиля группы, семестров и сетки расписания.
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
}

/// Ошибка получения или проверки данных расписания.
class ScheduleFailure implements Exception {
  const ScheduleFailure(this.statusCode, [this.cause]);
  final int? statusCode;
  final Object? cause;
}
