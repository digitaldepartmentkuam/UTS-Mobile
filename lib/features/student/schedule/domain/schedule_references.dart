enum ScheduleReferenceKind { subjects, teachers, rooms, groups }

class SubjectReferencePage {
  const SubjectReferencePage({
    required this.items,
    required this.pageNumber,
    required this.pageSize,
    required this.totalCount,
  });
  final Map<String, String> items;
  final int pageNumber;
  final int pageSize;
  final int? totalCount;

  bool get hasNextPage => totalCount == null
      ? items.length >= pageSize
      : pageNumber * pageSize < totalCount!;
}

class ScheduleReferences {
  const ScheduleReferences({
    this.subjects = const {},
    this.teachers = const {},
    this.rooms = const {},
    this.groups = const {},
    this.failed = const {},
  });

  final Map<String, String> subjects;
  final Map<String, String> teachers;
  final Map<String, String> rooms;
  final Map<String, String> groups;
  final Set<ScheduleReferenceKind> failed;

  bool failedToLoad(ScheduleReferenceKind kind) => failed.contains(kind);
}
