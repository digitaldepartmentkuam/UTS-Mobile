import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/program_repository.dart';

class MockProgramRepository implements ProgramRepository {
  @override
  Future<List<EducationProgram>> getPrograms() async {
    return const [
      EducationProgram(
        id: '1',
        code: 'DEMO-001',
        name: 'Информационные системы',
        category: 'Информационные технологии',
      ),
      EducationProgram(
        id: '2',
        code: 'DEMO-002',
        name: 'Экономика',
        category: 'Бизнес и управление',
      ),
      EducationProgram(
        id: '3',
        code: 'DEMO-003',
        name: 'Педагогика',
        category: 'Образование',
      ),
    ];
  }
}
