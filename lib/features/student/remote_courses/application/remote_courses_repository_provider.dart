import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_remote_courses_repository.dart';
import '../data/remote_course_file_store.dart';
import '../domain/remote_courses_repository.dart';

final remoteCoursesRepositoryProvider = Provider<RemoteCoursesRepository>((
  ref,
) {
  final repository = ApiRemoteCoursesRepository(
    ref.watch(apiHandlerProvider),
    ref.watch(sessionCoordinatorProvider),
    RemoteCourseFileStore(),
  );
  ref.onDispose(repository.dispose);
  return repository;
});
