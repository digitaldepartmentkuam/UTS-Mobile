import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/schedule_references.dart';
import 'schedule_controller.dart';

final scheduleReferencesProvider =
    AsyncNotifierProvider<ScheduleReferencesController, ScheduleReferences>(
      ScheduleReferencesController.new,
      retry: (_, _) => null,
    );

class ScheduleReferencesController extends AsyncNotifier<ScheduleReferences> {
  @override
  Future<ScheduleReferences> build() => _load();

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<ScheduleReferences> _load() async {
    final repository = ref.read(scheduleRepositoryProvider);
    final failed = <ScheduleReferenceKind>{};

    final subjectsFuture = _capture(
      ScheduleReferenceKind.subjects,
      _loadAllSubjects,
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

  Future<Map<String, String>> _loadAllSubjects() async {
    final repository = ref.read(scheduleRepositoryProvider);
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
      failed.add(kind);
      return const {};
    }
  }
}
