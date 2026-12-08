import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_syllabus_repository.dart';
import '../domain/syllabus_models.dart';
import '../domain/syllabus_repository.dart';

final syllabusRepositoryProvider = Provider<SyllabusRepository>((ref) {
  return ApiSyllabusRepository(ref.watch(apiHandlerProvider));
});

/// Список силлабусов текущего пользователя. Retry выполняет экран через `ref.invalidate`.
final syllabusListProvider = FutureProvider<List<SyllabusListItem>>(
  (ref) => ref.watch(syllabusRepositoryProvider).listSyllabi(),
  retry: (_, _) => null,
);

/// Учебный план текущего года: все семестры одним ответом, фильтр делает экран.
final curriculumProvider = FutureProvider<StudentSyllabusList>(
  (ref) => ref.watch(syllabusRepositoryProvider).listPlan(),
  retry: (_, _) => null,
);

/// Силлабус по `syllabusID_Enc`. Каждый экран читает только свой ключ, поэтому
/// ответ одного силлабуса не может перезаписать состояние другого.
final syllabusDetailsProvider = FutureProvider.autoDispose
    .family<SyllabusDetails, String>(
      (ref, syllabusIdEnc) =>
          ref.watch(syllabusRepositoryProvider).getSyllabus(syllabusIdEnc),
      retry: (_, _) => null,
    );
