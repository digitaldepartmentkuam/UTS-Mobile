import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../domain/teacher_rating_repository.dart';
import '../domain/teacher_ratings.dart';
import 'teacher_ratings_dto.dart';

class ApiTeacherRatingRepository implements TeacherRatingRepository {
  const ApiTeacherRatingRepository(this._handler);

  static const _path = '/api/timetable/ratings/my';
  final ApiHandler _handler;

  @override
  Future<TeacherRatings> load() => _read(
    () => _handler.getData(
      _path,
      decode: decodeTeacherRatings,
      options: protectedSessionOptions,
    ),
  );

  @override
  Future<TeacherRatings> save(RatingSubmission submission) => _read(
    () => _handler.putData(
      _path,
      decode: decodeTeacherRatings,
      data: encodeRatingSubmission(submission),
      options: protectedSessionOptions,
    ),
  );

  Future<TeacherRatings> _read(
    Future<ApiEnvelope<TeacherRatings>> Function() request,
  ) async {
    try {
      return (await request()).data;
    } on ApiTransportException catch (error) {
      throw RatingFailure(switch (error.kind) {
        ApiTransportFailureKind.connection ||
        ApiTransportFailureKind.timeout => RatingFailureKind.network,
        ApiTransportFailureKind.invalidResponse =>
          RatingFailureKind.invalidResponse,
        _ => _failure(error.statusCode, error.details.code),
      });
    } on ApiEnvelopeException catch (error) {
      throw RatingFailure(_failure(error.statusCode, error.details.code));
    }
  }

  RatingFailureKind _failure(int? status, String? code) =>
      switch ((status, code)) {
        (401, _) => RatingFailureKind.unauthorized,
        (403, 'not_for_app') => RatingFailureKind.gateway,
        (403, 'not_student') => RatingFailureKind.notStudent,
        (403, 'not_eligible') => RatingFailureKind.notEligible,
        (409, 'no_round') => RatingFailureKind.noRound,
        (409, 'round_closed') => RatingFailureKind.roundClosed,
        (400, 'bad_scores') => RatingFailureKind.badScores,
        (400, 'comment_needed') => RatingFailureKind.commentNeeded,
        (400, 'bad_id') => RatingFailureKind.badId,
        _ => RatingFailureKind.unavailable,
      };
}
