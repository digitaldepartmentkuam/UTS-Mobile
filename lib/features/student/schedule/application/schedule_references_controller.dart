import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/schedule_references.dart';
import '../domain/schedule_reference_repository.dart';
import 'schedule_repository_providers.dart';

final scheduleReferencesProvider =
    AsyncNotifierProvider<ScheduleReferencesController, ScheduleReferences>(
      ScheduleReferencesController.new,
      retry: (_, _) => null,
    );

class ScheduleReferencesController extends AsyncNotifier<ScheduleReferences> {
  @override
  Future<ScheduleReferences> build() {
    final repository = ref.watch(scheduleReferenceRepositoryProvider);
    return _load(repository);
  }

  Future<void> reload() async {
    final current = state.value;
    final repository = ref.read(scheduleReferenceRepositoryProvider);
    if (current == null || current.failed.isEmpty) {
      state = const AsyncLoading();
      state = await AsyncValue.guard(() => _load(repository));
      return;
    }
    state = await AsyncValue.guard(() => _retryFailed(repository, current));
  }

  Future<ScheduleReferences> _load(
    ScheduleReferenceRepository repository,
  ) async {
    final failed = <ScheduleReferenceKind>{};

    final subjectsFuture = _capture(
      ScheduleReferenceKind.subjects,
      () => _loadAllSubjects(repository),
      failed,
    );
    final teachersFuture = _capture(
      ScheduleReferenceKind.teachers,
      repository.getTeachers,
      failed,
    );
    final roomsFuture = _capture(
      ScheduleReferenceKind.rooms,
      repository.getRooms,
      failed,
    );
    final groupsFuture = _capture(
      ScheduleReferenceKind.groups,
      repository.getGroups,
      failed,
    );

    final values = await Future.wait([
      subjectsFuture,
      teachersFuture,
      roomsFuture,
      groupsFuture,
    ]);
    return ScheduleReferences(
      subjects: values[0],
      teachers: values[1],
      rooms: values[2],
      groups: values[3],
      failed: failed,
    );
  }

  Future<ScheduleReferences> _retryFailed(
    ScheduleReferenceRepository repository,
    ScheduleReferences current,
  ) async {
    final failed = <ScheduleReferenceKind>{};
    final toRetry = current.failed;

    final subjectsFuture = toRetry.contains(ScheduleReferenceKind.subjects)
        ? _capture(
            ScheduleReferenceKind.subjects,
            () => _loadAllSubjects(repository),
            failed,
          )
        : Future.value(current.subjects);
    final teachersFuture = toRetry.contains(ScheduleReferenceKind.teachers)
        ? _capture(
            ScheduleReferenceKind.teachers,
            repository.getTeachers,
            failed,
          )
        : Future.value(current.teachers);
    final roomsFuture = toRetry.contains(ScheduleReferenceKind.rooms)
        ? _capture(ScheduleReferenceKind.rooms, repository.getRooms, failed)
        : Future.value(current.rooms);
    final groupsFuture = toRetry.contains(ScheduleReferenceKind.groups)
        ? _capture(ScheduleReferenceKind.groups, repository.getGroups, failed)
        : Future.value(current.groups);

    final values = await Future.wait([
      subjectsFuture,
      teachersFuture,
      roomsFuture,
      groupsFuture,
    ]);
    return ScheduleReferences(
      subjects: values[0],
      teachers: values[1],
      rooms: values[2],
      groups: values[3],
      failed: failed,
    );
  }

  Future<Map<String, String>> _loadAllSubjects(
    ScheduleReferenceRepository repository,
  ) async {
    final result = <String, String>{};
    for (var pageNumber = 1; pageNumber <= 100; pageNumber++) {
      final page = await repository.getSubjectsPage(pageNumber: pageNumber);
      result.addAll(page.items);
      if (!page.hasNextPage || page.items.isEmpty) break;
    }
    return result;
  }

  Future<Map<String, String>> _capture(
    ScheduleReferenceKind kind,
    Future<Map<String, String>> Function() load,
    Set<ScheduleReferenceKind> failed,
  ) async {
    try {
      return await load();
    } catch (_) {
      debugPrint('[schedule] Failed to load reference: ${kind.name}');
      failed.add(kind);
      return const {};
    }
  }
}
