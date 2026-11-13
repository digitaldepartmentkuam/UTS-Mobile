
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/config/data_source.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';

import 'package:flutter_application_1/features/admissions/programs/data/api_program_repository.dart';
import 'package:flutter_application_1/features/admissions/programs/data/mock_program_repository.dart';

import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/program_repository.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/programs_page.dart';

final programRepositoryProvider = Provider<ProgramRepository>((ref) {
  return switch (DataSourceConfig.current) {
    DataSource.api => ApiProgramRepository.withHandler(
      ref.watch(apiHandlerProvider),
    ),
    DataSource.mock => MockProgramRepository(),
  };
});

final programsProvider =
    FutureProvider.family<ProgramsPage, int>((ref, page) {
  return ref.watch(programRepositoryProvider).getPrograms(
    page: page,
    pageSize: 20,
  );
});

final programDetailsProvider =
    FutureProvider.family<EducationProgram, String>((ref, id) {
  return ref.watch(programRepositoryProvider).getProgram(id);
});
