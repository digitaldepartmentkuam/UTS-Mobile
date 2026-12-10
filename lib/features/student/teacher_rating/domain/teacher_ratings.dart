typedef RatingPairId = ({String teacher, String subject});

class RatingRound {
  const RatingRound({
    required this.id,
    required this.title,
    required this.opensOn,
    required this.closesOn,
  });

  final String id;
  final String title;
  final String opensOn;
  final String closesOn;
}

class RatingCriterion {
  const RatingCriterion(this.id, this.titleRu, this.titleKz, this.titleEn);

  final String id;
  final String titleRu;
  final String titleKz;
  final String titleEn;

  String title(String language) {
    final localized = switch (language) {
      'kk' => titleKz,
      'en' => titleEn,
      _ => titleRu,
    };
    return localized.trim().isEmpty ? titleRu : localized;
  }
}

class SavedRating {
  SavedRating(Map<String, int> scores, this.comment)
    : scores = Map.unmodifiable(scores);

  final Map<String, int> scores;
  final String? comment;
}

class RatingPair {
  const RatingPair({
    required this.id,
    required this.teacherName,
    required this.subjectName,
    required this.attended,
    required this.held,
    required this.canRate,
    required this.mine,
  });

  final RatingPairId id;
  final String teacherName;
  final String subjectName;
  final int attended;
  final int held;
  final bool canRate;
  final SavedRating? mine;
}

enum RatingFilter { all, unrated, rated }

class TeacherRatings {
  TeacherRatings({
    required this.round,
    required this.next,
    required List<RatingCriterion> criteria,
    required this.commentAtOrBelow,
    required List<RatingPair> pairs,
    required this.rated,
    required this.total,
  }) : criteria = List.unmodifiable(criteria),
       pairs = List.unmodifiable(pairs);

  final RatingRound? round;
  final RatingRound? next;
  final List<RatingCriterion> criteria;
  final int commentAtOrBelow;
  final List<RatingPair> pairs;
  final int rated;
  final int total;

  RatingPair? pairById(RatingPairId id) =>
      pairs.where((pair) => pair.id == id).firstOrNull;

  Iterable<RatingPair> filtered(RatingFilter filter) => switch (filter) {
    RatingFilter.all => pairs,
    RatingFilter.unrated => pairs.where((p) => p.canRate && p.mine == null),
    RatingFilter.rated => pairs.where((p) => p.mine != null),
  };

  bool requiresComment(Map<String, int> scores) =>
      commentAtOrBelow > 0 &&
      criteria.any((criterion) {
        final score = scores[criterion.id];
        return score != null && score <= commentAtOrBelow;
      });
}

class RatingSubmission {
  RatingSubmission({
    required this.roundId,
    required this.pairId,
    required Map<String, int> scores,
    required this.comment,
  }) : scores = Map.unmodifiable(scores);

  final String roundId;
  final RatingPairId pairId;
  final Map<String, int> scores;
  final String? comment;
}
