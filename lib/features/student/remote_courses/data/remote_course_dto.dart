import '../domain/remote_course.dart';

typedef _Json = Map<String, Object?>;

List<RemoteCourse> remoteCoursesFromJson(Object? data) => _list(data, _course);

RemoteCourse _course(_Json json) => RemoteCourse(
  id: _id(json, 'courseID_Enc'),
  subjectId: _id(json, 'subjectID_Enc'),
  teacher: json['teacherName'] as String,
  semester: json['semesterNo'] as int,
  mode: RemoteMode.decode(json['mode']),
  windowStart: json['windowStart'] as String?,
  windowEnd: json['windowEnd'] as String?,
  accepted: json['accepted'] as int,
  total: json['total'] as int,
  works: _list(json['works'], _summary),
);

RemoteWorkSummary _summary(_Json json) => RemoteWorkSummary(
  id: _id(json, 'assignmentID_Enc'),
  week: json['weekNo'] as int,
  title: json['taskTitle'] as String,
  status: AssignmentStatus.decode(json['status']),
  opensAt: json['opensAt'] as String?,
  opened: json['opened'] as bool,
  due: json['due'] as String?,
  overdue: json['overdue'] as bool,
  points: json['points'] as int?,
);

RemoteWork remoteWorkFromJson(Object? data) {
  final json = _map(data);
  final remote = _map(json['remote']);
  final submissions = _list(json['submissions'], _submission).toList()
    ..sort((left, right) => right.attempt.compareTo(left.attempt));
  return RemoteWork(
    id: _id(json, 'assignmentID_Enc'),
    subjectId: _id(json, 'subjectID_Enc'),
    courseId: _id(remote, 'courseID_Enc'),
    week: remote['weekNo'] as int,
    title: json['taskTitle'] as String,
    description: json['taskDescription'] as String?,
    body: json['taskBody'] as String,
    bodyFormat: WorkTextFormat.decode(json['taskBodyFormat']),
    answerKind: AnswerKind.decode(json['expectedAnswerKind']),
    expectedFormat: _format(json['expectedTextFormat']),
    files: _list(json['taskFiles'], _file),
    status: AssignmentStatus.decode(json['assignmentStatus']),
    deadline: json['deadlineDate'] as String?,
    overdue: json['overdue'] as bool,
    opensAt: remote['opensAt'] as String?,
    opened: remote['opened'] as bool,
    finalPoints: json['finalPoints'] as int?,
    passingPoints: json['minPassingPoints'] as int,
    submissions: List.unmodifiable(submissions),
  );
}

RemoteSubmission remoteSubmissionFromJson(Object? data) =>
    _submission(_map(data));

RemoteSubmission _submission(_Json json) {
  final review = json['review'] == null ? null : _map(json['review']);
  return RemoteSubmission(
    id: _id(json, 'submissionID_Enc'),
    attempt: json['attemptNo'] as int,
    submittedAt: json['submittedAt'] as String,
    text: json['answerText'] as String?,
    format: _format(json['answerFormat']),
    late: json['isLate'] as bool,
    files: _list(json['files'], _file),
    points: review?['points'] as int?,
    comment: review?['comment'] as String?,
    reviewDecision: review?['decision'] as int?,
  );
}

RemoteFile _file(_Json json) => RemoteFile(
  _id(json, 'fileID_Enc'),
  json['originalName'] as String,
  json['mimeType'] as String,
  json['sizeBytes'] as int,
);

RemoteUploadRules remoteUploadRulesFromJson(Object? data) {
  final json = _map(data);
  return RemoteUploadRules(
    Set.unmodifiable(
      (json['allowedTypes'] as List)
          .cast<String>()
          .map(
            (type) =>
                type.trim().toLowerCase().replaceFirst(RegExp(r'^\.'), ''),
          )
          .where((type) => type.isNotEmpty),
    ),
    json['maxFileSizeMB'] as int,
    json['maxFilesPerSubmission'] as int,
  );
}

Map<String, String> remoteSubjectsFromJson(Object? data) {
  final rows = _list(
    _map(data)['items'],
    (json) => (_id(json, 'subjectID_Enc'), (json['name'] as String).trim()),
  );
  return {
    for (final (id, name) in rows)
      if (id != null && name.isNotEmpty) id: name,
  };
}

_Json _map(Object? data) => Map<String, Object?>.from(data as Map);
List<T> _list<T>(Object? data, T Function(_Json) decode) =>
    List.unmodifiable((data as List).map((row) => decode(_map(row))));

String? _id(_Json json, String name) {
  final id = json[name] as String?;
  return id == null || id.trim().isEmpty ? null : id;
}

WorkTextFormat? _format(Object? value) =>
    value == null ? null : WorkTextFormat.decode(value);
