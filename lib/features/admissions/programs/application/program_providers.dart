import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';

import 'package:flutter_application_1/features/admissions/programs/data/api_program_repository.dart';

import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/program_repository.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/programs_page.dart';

final programRepositoryProvider = Provider<ProgramRepository>((ref) {
  return ApiProgramRepository.withHandler(ref.watch(apiHandlerProvider));
});

final programsProvider = FutureProvider.autoDispose.family<ProgramsPage, int>((
  ref,
  page,
) {
  return ref
      .watch(programRepositoryProvider)
      .getPrograms(page: page, pageSize: 20);
});

final catalogForYearProvider = FutureProvider.autoDispose
    .family<ProgramsPage, ({int page, String year})>((ref, query) {
      return ref
          .watch(programRepositoryProvider)
          .getPrograms(page: query.page, academicYearId: query.year);
    });

final catalogVariantProvider = FutureProvider.autoDispose
    .family<EducationProgram, ({String course, String year})>((ref, query) {
      return ApiProgramRepository.withHandler(
        ref.watch(apiHandlerProvider),
      ).getCatalogProgram(courseId: query.course, academicYearId: query.year);
    });

final programDetailsProvider = FutureProvider.autoDispose
    .family<EducationProgram, String>((ref, id) {
      return ref.watch(programRepositoryProvider).getProgram(id);
    });
