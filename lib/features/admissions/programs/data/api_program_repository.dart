import 'package:dio/dio.dart';

import 'package:flutter_application_1/features/admissions/programs/domain/program_repository.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';

class ApiProgramRepository implements ProgramRepository {
  final Dio _dio;

  ApiProgramRepository(this._dio);

  @override
  Future<List<EducationProgram>> getPrograms() async {
    final response = await _dio.get('/api/admissions/programs');

    final body = Map<String, dynamic>.from(response.data as Map);

    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Не удалось загрузить программы');
    }

    final items = body['data'] as List<dynamic>? ?? [];

    return items.map((item) {
      return EducationProgram.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }
}
