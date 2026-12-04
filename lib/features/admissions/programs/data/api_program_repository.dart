import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import '../domain/education_program.dart';
import '../domain/program_repository.dart';
import '../domain/programs_page.dart';

/// All paths are relative to the shared gateway, including anonymous requests.
class ApiProgramRepository implements ProgramRepository {
  ApiProgramRepository(Dio dio) : _handler = ApiHandler(dio);
  ApiProgramRepository.withHandler(this._handler);
  final ApiHandler _handler;
  static const _base = '/api/admissions/public';

  @override
  Future<ProgramsPage> getPrograms({
    String? academicYearId,
    int page = 1,
    int pageSize = 20,
  }) async {
    if (page < 1 || pageSize < 1 || pageSize > 100) {
      throw ArgumentError('Invalid catalog pagination');
    }
    final envelope = await _handler.getData<ProgramsPage>(
      '$_base/catalog',
      queryParameters: {
        'academicYearIdEnc': ?academicYearId,
        'pageNumber': page,
        'pageSize': pageSize,
      },
      decode: (data) => ProgramsPage.fromJson(_object(data)),
    );
    return envelope.data;
  }

  @override
  Future<EducationProgram> getProgram(String id) =>
      getCatalogProgram(courseId: id);

  Future<EducationProgram> getCatalogProgram({
    required String courseId,
    String? academicYearId,
  }) async {
    // Resolve the server's selected admissions year when no explicit year is
    // supplied. The detail group itself has no academic-year fields.
    final year = academicYearId ??
        (await getPrograms(pageSize: 1)).academicYearId;
    final envelope = await _handler.getData<EducationProgram>(
      '$_base/catalog/get',
      queryParameters: {
        'courseIdEnc': courseId,
        'academicYearIdEnc': year,
      },
      decode: (data) {
        final page = ProgramsPage.fromJson({
          'academicYearID_Enc': year,
          'items': [_object(data)],
          'totalCount': 1,
          'pageNumber': 1,
          'pageSize': 1,
        });
        return page.items.firstWhere(
          (variant) => variant.courseId == courseId,
          orElse: () => throw const FormatException('Missing requested course'),
        );
      },
    );
    return envelope.data;
  }

  Map<String, dynamic> _object(Object? data) {
    if (data is! Map) throw const FormatException('Expected catalog object');
    return Map<String, dynamic>.from(data);
  }
}
