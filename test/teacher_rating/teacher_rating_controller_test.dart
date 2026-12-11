import 'dart:async';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/student/teacher_rating/application/teacher_rating_controller.dart';
import 'package:flutter_application_1/features/student/teacher_rating/application/teacher_rating_repository_provider.dart';
import 'package:flutter_application_1/features/student/teacher_rating/domain/teacher_rating_repository.dart';
import 'package:flutter_application_1/features/student/teacher_rating/domain/teacher_ratings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rating_fixture.dart';

class _PendingRepository implements TeacherRatingRepository {
  final loads = <Completer<TeacherRatings>>[];
  final saves = <Completer<TeacherRatings>>[];

  @override
  Future<TeacherRatings> load() {
    final pending = Completer<TeacherRatings>();
    loads.add(pending);
    return pending.future;
  }

  @override
  Future<TeacherRatings> save(RatingSubmission submission) {
    final pending = Completer<TeacherRatings>();
    saves.add(pending);
    return pending.future;
  }
}

void main() {
  final cleanup = Provider<void Function()>(
    (ref) =>
        () => invalidateUserSessionCache(ref),
  );
  late _PendingRepository repository;
  late ProviderContainer container;
  final base = ratings();

  setUp(() {
    repository = _PendingRepository();
    container = ProviderContainer(
      overrides: [
        teacherRatingRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
  });

  test('load is lazy and closing the interface releases user data', () async {
    expect(repository.loads, isEmpty);
    final view = container.listen(teacherRatingsProvider, (_, _) {});
    repository.loads.single.complete(base);
    await container.read(teacherRatingsProvider.future);
    view.close();
    await container.pump();
    final reopened = container.listen(teacherRatingsProvider, (_, _) {});
    expect(repository.loads, hasLength(2));
    reopened.close();
  });

  test('ignores a late GET after logout and loads the new account', () async {
    final view = container.listen(teacherRatingsProvider, (_, _) {});
    final coordinator = container.read(sessionCoordinatorProvider);
    final old = repository.loads.single;
    coordinator.advance(coordinator.generation);
    container.read(cleanup)();
    await container.pump();
    old.complete(ratings(rated: true));
    await container.pump();
    expect(container.read(teacherRatingsProvider).asData, isNull);
    repository.loads.last.complete(base);
    expect(await container.read(teacherRatingsProvider.future), same(base));
    view.close();
  });

  test(
    'deduplicates saves and ignores a late PUT after account switch',
    () async {
      final view = container.listen(teacherRatingsProvider, (_, _) {});
      repository.loads.single.complete(base);
      await container.read(teacherRatingsProvider.future);
      final controller = container.read(teacherRatingsProvider.notifier);
      final pending = controller.save(submission(base));
      expect(await controller.save(submission(base)), isFalse);
      expect(repository.saves, hasLength(1));
      final coordinator = container.read(sessionCoordinatorProvider);
      coordinator.advance(coordinator.generation);
      container.read(cleanup)();
      await container.pump();
      repository.loads.last.complete(base);
      await container.read(teacherRatingsProvider.future);
      repository.saves.single.complete(ratings(rated: true));
      expect(await pending, isFalse);
      expect(container.read(teacherRatingsProvider).asData!.value.rated, 0);
      view.close();
    },
  );
}
