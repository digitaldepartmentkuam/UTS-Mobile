import 'package:dio/dio.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/program_repository.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/programs_page.dart';

class ApiProgramRepository implements ProgramRepository {
  ApiProgramRepository(Dio dio) : _handler = ApiHandler(dio);

  ApiProgramRepository.withHandler(this._handler);

  final ApiHandler _handler;

  static const String _base = '/api/admissions/public';

  @override
  Future<ProgramsPage> getPrograms({
    String? academicYearId,
    int page = 1,
    int pageSize = 20,
  }) async {
    final envelope = await _handler.getData<ProgramsPage>(
      '$_base/programs',
      queryParameters: {
        'academicYearId': ?academicYearId,
        'page': page,
        'pageSize': pageSize,
      },
      decode: (data) {
        if (data is! Map) {
          throw const FormatException('Expected programs page object');
        }

        return ProgramsPage.fromJson(Map<String, dynamic>.from(data));
      },
    );

    return envelope.data;
  }

  @override
  Future<EducationProgram> getProgram(String id) async {
    final envelope = await _handler.getData<EducationProgram>(
      '$_base/programs/${Uri.encodeComponent(id)}',
      decode: (data) {
        if (data is! Map) {
          throw const FormatException('Expected program object');
        }

        return EducationProgram.fromJson(Map<String, dynamic>.from(data));
      },
    );

    return envelope.data;
  }
}
