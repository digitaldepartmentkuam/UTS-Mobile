
import 'education_program.dart';
import 'programs_page.dart';

abstract class ProgramRepository {
  Future<ProgramsPage> getPrograms({
    String? academicYearId,
    int page = 1,
    int pageSize = 20,
  });

  Future<EducationProgram> getProgram(String id);
}
