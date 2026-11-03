import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';

/// Источник публичного каталога образовательных программ.
abstract class ProgramRepository {
  Future<List<EducationProgram>> getPrograms();
}
