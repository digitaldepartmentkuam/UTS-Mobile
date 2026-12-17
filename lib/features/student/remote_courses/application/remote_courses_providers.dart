import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../schedule/application/schedule_references_controller.dart';
import '../domain/remote_course.dart';
import '../domain/remote_course_failure.dart';
import '../domain/remote_courses_repository.dart';
import 'remote_courses_repository_provider.dart';

export 'remote_courses_repository_provider.dart'
    show remoteCoursesRepositoryProvider;

final remoteCoursesProvider = FutureProvider.autoDispose<List<RemoteCourse>>((
  ref,
) {
  return ref
      .watch(remoteCoursesRepositoryProvider)
      .courses(_cancelOnDispose(ref));
}, retry: (_, _) => null);

class RemoteSubjectNames {
  const RemoteSubjectNames(this.names, this.failure);
  final Map<String, String> names;
  final RemoteFailure? failure;
}

final remoteSubjectNamesProvider =
    FutureProvider.autoDispose<RemoteSubjectNames>((ref) async {
      final repository = ref.watch(remoteCoursesRepositoryProvider);
      final cancel = _cancelOnDispose(ref);
      final courses = await ref.watch(remoteCoursesProvider.future);
      if (!ref.mounted || !repository.isCurrent) {
        return const RemoteSubjectNames({}, null);
      }
      final known = ref.exists(scheduleReferencesProvider)
          ? ref.read(scheduleReferencesProvider).value?.subjects ??
                const <String, String>{}
          : const <String, String>{};
      final ids = courses.map((course) => course.subjectId).nonNulls.toSet();
      final names = {
        for (final id in ids)
          if (known.containsKey(id)) id: known[id]!,
      };
      final missing = ids.where((id) => !names.containsKey(id)).toList();
      RemoteFailure? failure;
      for (var start = 0; start < missing.length; start += 100) {
        try {
          names.addAll(
            await repository.subjects(
              missing.skip(start).take(100).toList(),
              cancel,
            ),
          );
        } on RemoteFailure catch (error) {
          if (cancel.isCancelled || !repository.isCurrent) rethrow;
          failure ??= error;
          if (error.kind == RemoteFailureKind.unavailable ||
              error.kind == RemoteFailureKind.maintenance ||
              error.kind == RemoteFailureKind.unauthorized) {
            break;
          }
        }
      }
      return RemoteSubjectNames(Map.unmodifiable(names), failure);
    }, retry: (_, _) => null);

final remoteWorkProvider = FutureProvider.autoDispose
    .family<RemoteWork, String>((ref, id) {
      return ref
          .watch(remoteCoursesRepositoryProvider)
          .work(id, _cancelOnDispose(ref));
    }, retry: (_, _) => null);

final remoteUploadRulesProvider = FutureProvider.autoDispose<RemoteUploadRules>(
  (ref) {
    return ref
        .watch(remoteCoursesRepositoryProvider)
        .uploadRules(_cancelOnDispose(ref));
  },
  retry: (_, _) => null,
);

RemoteCancellation _cancelOnDispose(Ref ref) {
  final cancel = RemoteCancellation();
  ref.onDispose(() => cancel.cancel());
  return cancel;
}
