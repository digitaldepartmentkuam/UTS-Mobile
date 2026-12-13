import 'dart:collection';

enum AssignmentStatus {
  assigned(0),
  submitted(1),
  returnedForRevision(2),
  passedAwaitingStudent(3),
  accepted(4),
  superseded(5),
  cancelled(6),
  unknown(null);

  const AssignmentStatus(this.wire);
  final int? wire;
  static AssignmentStatus decode(Object? value) => values.firstWhere(
    (status) => status.wire == value,
    orElse: () => unknown,
  );
  bool get canSubmit => this == assigned || this == returnedForRevision;
  bool get isVisible => this != superseded && this != cancelled;
}

enum AnswerKind {
  file(0),
  text(1),
  textOrFile(2),
  unknown(null);

  const AnswerKind(this.wire);
  final int? wire;
  static AnswerKind decode(Object? value) =>
      values.firstWhere((kind) => kind.wire == value, orElse: () => unknown);
  bool get showsText => this == text || this == textOrFile;
  bool get showsFiles => this == file || this == textOrFile;
  bool accepts({required bool hasText, required bool hasFiles}) =>
      switch (this) {
        file => hasFiles,
        text => hasText,
        textOrFile => hasText || hasFiles,
        unknown => false,
      };
}

enum WorkTextFormat {
  plain(0),
  math(1),
  chemistry(2),
  physics(3),
  code(4),
  unknown(null);

  const WorkTextFormat(this.wire);
  final int? wire;
  static WorkTextFormat decode(Object? value) => values.firstWhere(
    (format) => format.wire == value,
    orElse: () => unknown,
  );
}

enum RemoteMode {
  weekly(0),
  window(1),
  unknown(null);

  const RemoteMode(this.wire);
  final int? wire;
  static RemoteMode decode(Object? value) =>
      values.firstWhere((mode) => mode.wire == value, orElse: () => unknown);
}

class RemoteCourse {
  const RemoteCourse({
    required this.id,
    required this.subjectId,
    required this.teacher,
    required this.semester,
    required this.mode,
    required this.windowStart,
    required this.windowEnd,
    required this.accepted,
    required this.total,
    required this.works,
  });

  final String? id, subjectId, windowStart, windowEnd;
  final String teacher;
  final int semester, accepted, total;
  final RemoteMode mode;
  final List<RemoteWorkSummary> works;
  double? get progress =>
      total > 0 ? (accepted / total).clamp(0, 1).toDouble() : null;

  Map<int, List<RemoteWorkSummary>> get weeks {
    final grouped = SplayTreeMap<int, List<RemoteWorkSummary>>();
    for (final work in works) {
      (grouped[work.week] ??= []).add(work);
    }
    return grouped;
  }
}

class RemoteWorkSummary {
  const RemoteWorkSummary({
    required this.id,
    required this.week,
    required this.title,
    required this.status,
    required this.opensAt,
    required this.opened,
    required this.due,
    required this.overdue,
    required this.points,
  });

  final String? id, opensAt, due;
  final int week;
  final String title;
  final AssignmentStatus status;
  final bool opened, overdue;
  final int? points;

  bool get canOpen =>
      opened && id != null && id!.isNotEmpty && status.isVisible;
}

class RemoteWork {
  const RemoteWork({
    required this.id,
    required this.subjectId,
    required this.courseId,
    required this.week,
    required this.title,
    required this.description,
    required this.body,
    required this.bodyFormat,
    required this.answerKind,
    required this.expectedFormat,
    required this.files,
    required this.status,
    required this.deadline,
    required this.overdue,
    required this.opensAt,
    required this.opened,
    required this.finalPoints,
    required this.passingPoints,
    required this.submissions,
  });

  final String? id, subjectId, courseId, description, deadline, opensAt;
  final int week;
  final String title, body;
  final WorkTextFormat bodyFormat;
  final WorkTextFormat? expectedFormat;
  final AnswerKind answerKind;
  final List<RemoteFile> files;
  final AssignmentStatus status;
  final bool opened, overdue;
  final int? finalPoints;
  final int passingPoints;
  final List<RemoteSubmission> submissions;

  bool get canSubmit =>
      opened &&
      id != null &&
      status.canSubmit &&
      answerKind != AnswerKind.unknown;
  bool get canAccept =>
      id != null && status == AssignmentStatus.passedAwaitingStudent;
  int? get latestPoints {
    if (finalPoints case final points?) return points;
    for (final attempt in submissions) {
      if (attempt.points case final points?) return points;
    }
    return null;
  }
}

class RemoteFile {
  const RemoteFile(this.id, this.name, this.mimeType, this.bytes);
  final String? id;
  final String name, mimeType;
  final int bytes;
}

class RemoteSubmission {
  const RemoteSubmission({
    required this.id,
    required this.attempt,
    required this.submittedAt,
    required this.text,
    required this.format,
    required this.late,
    required this.files,
    required this.points,
    required this.comment,
    this.reviewDecision,
  });

  final String? id, text, comment;
  final int attempt;
  final String submittedAt;
  final WorkTextFormat? format;
  final bool late;
  final List<RemoteFile> files;
  final int? points;
  final int? reviewDecision;
}

class RemoteUploadRules {
  const RemoteUploadRules(this.extensions, this.maxFileMB, this.maxFiles);

  static const multipartLimitBytes = 550 * 1024 * 1024;
  final Set<String> extensions;
  final int maxFileMB, maxFiles;

  bool allows(String name, int bytes) =>
      bytes > 0 &&
      bytes <= maxFileMB * 1024 * 1024 &&
      extensions.contains(remoteExtension(name));
}

String remoteExtension(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
}
