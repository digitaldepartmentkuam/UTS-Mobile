
import '../domain/education_program.dart';
import '../domain/program_repository.dart';
import '../domain/programs_page.dart';

class MockProgramRepository implements ProgramRepository {
  static const _programs = <EducationProgram>[
    EducationProgram(
      id: 'mock-program-1',
      courseId: 'mock-course-1',
      code: '6B06101',
      name: 'Информационные системы',
      educationLevel: 'bachelor',
      academicYearId: 'mock-year-1',
      academicYear: '2026–2027',
      examType: 'ent',
      profileSubjects: 'Математика, информатика',
      minScorePaid: 50,
      minScoreGrant: 65,
      languageTrack: 'RU',
    ),
    EducationProgram(
      id: 'mock-program-2',
      courseId: 'mock-course-2',
      code: '6B04201',
      name: 'Юриспруденция',
      educationLevel: 'bachelor',
      academicYearId: 'mock-year-1',
      academicYear: '2026–2027',
      examType: 'ent',
      minScorePaid: 75,
      minScoreGrant: 75,
      languageTrack: 'RU',
    ),
    EducationProgram(
      id: 'mock-program-3',
      courseId: 'mock-course-3',
      code: '7M06101',
      name: 'Информационные технологии',
      educationLevel: 'master',
      academicYearId: 'mock-year-1',
      academicYear: '2026–2027',
      examType: 'complex_testing',
      languageTrack: 'RU',
    ),
  ];

  @override
  Future<ProgramsPage> getPrograms({
    String? academicYearId,
    int page = 1,
    int pageSize = 20,
  }) async {
    if (page < 1 || pageSize < 1) {
      throw ArgumentError('Invalid pagination');
    }

    await Future<void>.delayed(
      const Duration(milliseconds: 300),
    );

    final filtered = academicYearId == null
        ? _programs
        : _programs
            .where((p) => p.academicYearId == academicYearId)
            .toList();

    final start = (page - 1) * pageSize;

    final items = start >= filtered.length
        ? <EducationProgram>[]
        : filtered.skip(start).take(pageSize).toList();

    return ProgramsPage(
      items: items,
      totalCount: filtered.length,
      pageNumber: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<EducationProgram> getProgram(String id) async {
    await Future<void>.delayed(
      const Duration(milliseconds: 200),
    );

    for (final program in _programs) {
      if (program.id == id) {
        return program;
      }
    }

    throw StateError('Program not found');
  }
}
