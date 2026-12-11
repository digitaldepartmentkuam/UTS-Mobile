import 'teacher_ratings.dart';

abstract interface class TeacherRatingRepository {
  Future<TeacherRatings> load();
  Future<TeacherRatings> save(RatingSubmission submission);
}

enum RatingFailureKind {
  noRound,
  roundClosed,
  notEligible,
  badScores,
  commentNeeded,
  badId,
  notStudent,
  gateway,
  unauthorized,
  network,
  unavailable,
  invalidResponse,
}

class RatingFailure implements Exception {
  const RatingFailure(this.kind);

  final RatingFailureKind kind;

  bool get refreshesPage => switch (kind) {
    RatingFailureKind.noRound ||
    RatingFailureKind.roundClosed ||
    RatingFailureKind.notEligible ||
    RatingFailureKind.badScores ||
    RatingFailureKind.badId => true,
    _ => false,
  };
}
