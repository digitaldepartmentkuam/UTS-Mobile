import '../data/models/education_program.dart';

abstract class ProgramRepository {
  Future<List<EducationProgram>> getPrograms();
}
