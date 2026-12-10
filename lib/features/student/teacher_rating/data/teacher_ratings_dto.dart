import '../domain/teacher_ratings.dart';

TeacherRatings decodeTeacherRatings(Object? data) {
  final json = _object(data);
  return TeacherRatings(
    round: _round(json['round']),
    next: _round(json['next']),
    criteria: [
      for (final criterion in _rows(json['criteria']))
        if (criterion['isActive'] as bool)
          RatingCriterion(
            _id(criterion, 'criterionID_Enc'),
            criterion['titleRu'] as String,
            criterion['titleKz'] as String,
            criterion['titleEn'] as String,
          ),
    ],
    commentAtOrBelow: json['commentAtOrBelow'] as int,
    pairs: _rows(json['pairs']).map(_pair).toList(),
    rated: json['rated'] as int,
    total: json['total'] as int,
  );
}

Map<String, Object?> encodeRatingSubmission(RatingSubmission submission) => {
  'roundID_Enc': submission.roundId,
  'teacherID_Enc': submission.pairId.teacher,
  'subjectID_Enc': submission.pairId.subject,
  'scores': [
    for (final entry in submission.scores.entries)
      {'criterionID_Enc': entry.key, 'score': entry.value},
  ],
  'comment': submission.comment,
};

Map<String, dynamic> _object(Object? data) => data as Map<String, dynamic>;

Iterable<Map<String, dynamic>> _rows(Object? data) =>
    (data as List).map(_object);

String _id(Map<String, dynamic> json, String field) {
  final value = json[field] as String;
  if (value.trim().isEmpty) throw FormatException('Missing $field');
  return value;
}

RatingRound? _round(Object? data) {
  if (data == null) return null;
  final json = _object(data);
  return RatingRound(
    id: _id(json, 'roundID_Enc'),
    title: json['title'] as String,
    opensOn: json['opensOn'] as String,
    closesOn: json['closesOn'] as String,
  );
}

RatingPair _pair(Map<String, dynamic> json) {
  final mine = json['mine'];
  return RatingPair(
    id: (
      teacher: _id(json, 'teacherID_Enc'),
      subject: _id(json, 'subjectID_Enc'),
    ),
    teacherName: json['teacherName'] as String,
    subjectName: json['subjectName'] as String,
    attended: json['attended'] as int,
    held: json['held'] as int,
    canRate: json['canRate'] as bool,
    mine: mine == null ? null : _saved(_object(mine)),
  );
}

SavedRating _saved(Map<String, dynamic> json) => SavedRating({
  for (final item in _rows(json['scores']))
    _id(item, 'criterionID_Enc'): item['score'] as int,
}, json['comment'] as String?);
