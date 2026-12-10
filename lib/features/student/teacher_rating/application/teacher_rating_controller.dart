import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/session_coordinator.dart';
import '../../../../core/providers/api_providers.dart';
import '../domain/teacher_rating_repository.dart';
import '../domain/teacher_ratings.dart';
import 'teacher_rating_repository_provider.dart';

final teacherRatingsProvider =
    AsyncNotifierProvider.autoDispose<TeacherRatingController, TeacherRatings>(
      TeacherRatingController.new,
      retry: (_, _) => null,
    );

class TeacherRatingController extends AsyncNotifier<TeacherRatings> {
  Object _lifecycle = Object();
  bool _busy = false;

  @override
  Future<TeacherRatings> build() async {
    _lifecycle = Object();
    _busy = false;
    final coordinator = ref.watch(sessionCoordinatorProvider);
    final generation = coordinator.generation;
    final ratings = await ref.watch(teacherRatingRepositoryProvider).load();
    if (!coordinator.isCurrent(generation)) throw const _RatingSessionChanged();
    return ratings;
  }

  Future<void> refresh() async {
    if (_busy || state.isLoading) return;
    _busy = true;
    final lifecycle = _lifecycle;
    final coordinator = ref.read(sessionCoordinatorProvider);
    final generation = coordinator.generation;
    final repository = ref.read(teacherRatingRepositoryProvider);
    state = const AsyncLoading();
    try {
      final next = await AsyncValue.guard(repository.load);
      if (_isCurrent(lifecycle, coordinator, generation)) state = next;
    } finally {
      if (identical(_lifecycle, lifecycle)) _busy = false;
    }
  }

  Future<bool> save(RatingSubmission submission) async {
    final ratings = state.asData?.value;
    if (_busy ||
        ratings?.round?.id != submission.roundId ||
        ratings?.pairById(submission.pairId)?.canRate != true) {
      return false;
    }
    _busy = true;
    final lifecycle = _lifecycle;
    final coordinator = ref.read(sessionCoordinatorProvider);
    final generation = coordinator.generation;
    final repository = ref.read(teacherRatingRepositoryProvider);
    try {
      final updated = await repository.save(submission);
      if (!_isCurrent(lifecycle, coordinator, generation)) return false;
      state = AsyncData(updated);
      return true;
    } on RatingFailure catch (error) {
      if (!_isCurrent(lifecycle, coordinator, generation)) return false;
      if (error.refreshesPage) {
        state = const AsyncLoading();
        final next = await AsyncValue.guard(repository.load);
        if (!_isCurrent(lifecycle, coordinator, generation)) return false;
        state = next;
      }
      rethrow;
    } finally {
      if (identical(_lifecycle, lifecycle)) _busy = false;
    }
  }

  bool _isCurrent(
    Object lifecycle,
    SessionCoordinator coordinator,
    int generation,
  ) =>
      identical(_lifecycle, lifecycle) &&
      ref.mounted &&
      coordinator.isCurrent(generation);
}

class _RatingSessionChanged implements Exception {
  const _RatingSessionChanged();
}
