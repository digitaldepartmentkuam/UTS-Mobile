import 'package:dio/dio.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/program_repository.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';

/// Загружает публичный каталог образовательных программ UTS.
///
/// Это пилотная интеграция [ApiHandler]: endpoint использует стандартный JSON
/// envelope и не имеет специальной session-specific семантики.
class ApiProgramRepository implements ProgramRepository {
  ApiProgramRepository(Dio dio) : _handler = ApiHandler(dio);

  ApiProgramRepository.withHandler(this._handler);

  final ApiHandler _handler;

  @override
  Future<List<EducationProgram>> getPrograms() async {
    final envelope = await _handler.getData<List<EducationProgram>>(
      '/api/admissions/programs',
      decode: (data) {
        if (data is! List) throw const FormatException('Expected list');
        return data.map((item) {
          if (item is! Map) throw const FormatException('Expected object');
          return EducationProgram.fromJson(Map<String, dynamic>.from(item));
        }).toList(growable: false);
      },
    );
    return envelope.data;
  }
}
