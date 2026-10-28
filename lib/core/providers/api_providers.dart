import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../../features/applicant/data/models/education_program.dart';
import '../../features/applicant/data/api_program_repository.dart';
import '../../features/applicant/domain/program_repository.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final dioProvider = Provider<Dio>((ref) {
  return ref.watch(apiClientProvider).dio;
});

final programRepositoryProvider = Provider<ProgramRepository>((ref) {
  final dio = ref.watch(dioProvider);

  return ApiProgramRepository(dio);
});

final programsProvider = FutureProvider<List<EducationProgram>>((ref) async {
  final repository = ref.watch(programRepositoryProvider);

  return repository.getPrograms();
});
