import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/teacher_rating/data/api_teacher_rating_repository.dart';
import 'package:flutter_application_1/features/student/teacher_rating/data/teacher_ratings_dto.dart';
import 'package:flutter_application_1/features/student/teacher_rating/domain/teacher_rating_repository.dart';
import 'package:flutter_application_1/features/student/teacher_rating/domain/teacher_ratings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/http.dart';
import 'rating_fixture.dart';

void main() {
  test('decodes active and future rounds, eligibility, criteria, and mine', () {
    final page = ratings(rated: true);
    expect(page.round!.closesOn, '2026-12-20');
    expect(page.criteria.single.id, 'question');
    expect(page.criteria.single.title('kk'), 'Түсіндіру');
    expect(page.pairs.first.mine!.scores, {'question': 4});
    expect(page.pairs.first.mine!.comment, 'Existing draft');
    expect(page.pairs.map((pair) => pair.teacherName).toSet(), {'Alex Smith'});
    expect(page.pairs.map((pair) => pair.id).toSet(), hasLength(2));
    expect(page.filtered(RatingFilter.rated).single.id.teacher, 'teacher-1');
    expect(page.filtered(RatingFilter.unrated), isEmpty);
    expect(page.filtered(RatingFilter.all), hasLength(2));
    expect(page.pairs.last.canRate, isFalse);
    expect(page.requiresComment({'question': 2}), isTrue);
    expect(page.requiresComment({'question': 3}), isFalse);
    final next = decodeTeacherRatings(ratingJson(open: false));
    expect(next.round, isNull);
    expect(next.next!.title, 'January round');
  });

  test('uses the same protected endpoint for GET and PUT', () async {
    final adapter = JsonQueueAdapter([
      JsonReply(200, jsonEnvelope(ratingJson())),
      JsonReply(200, jsonEnvelope(ratingJson(rated: true))),
    ]);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final repository = ApiTeacherRatingRepository(ApiHandler(dio));
    final page = await repository.load();
    final updated = await repository.save(submission(page));
    expect(updated.rated, 1);
    expect(updated.pairs.first.mine!.scores, {'question': 4});
    expect(adapter.requests.map((r) => r.method), ['GET', 'PUT']);
    expect(adapter.requests.map((r) => r.path).toSet(), {
      '/api/timetable/ratings/my',
    });
    expect(
      adapter.requests.map((r) => r.extra[sessionPolicyExtraKey]).toSet(),
      {SessionRequestPolicy.protected},
    );
    expect(adapter.requests.last.data, {
      'roundID_Enc': 'round',
      'teacherID_Enc': 'teacher-1',
      'subjectID_Enc': 'subject-1',
      'scores': [
        {'criterionID_Enc': 'question', 'score': 4},
      ],
      'comment': null,
    });
  });

  for (final (status, code, kind) in [
    (409, 'no_round', RatingFailureKind.noRound),
    (409, 'round_closed', RatingFailureKind.roundClosed),
    (403, 'not_eligible', RatingFailureKind.notEligible),
    (400, 'bad_scores', RatingFailureKind.badScores),
    (400, 'comment_needed', RatingFailureKind.commentNeeded),
    (400, 'bad_id', RatingFailureKind.badId),
    (403, 'not_student', RatingFailureKind.notStudent),
    (403, 'not_for_app', RatingFailureKind.gateway),
    (401, 'sign_in', RatingFailureKind.unauthorized),
  ]) {
    test('maps HTTP $status $code', () async {
      final dio = Dio()
        ..httpClientAdapter = JsonQueueAdapter([
          JsonReply(status, {
            'success': false,
            'details': {'code': code},
          }),
        ]);
      addTearDown(dio.close);
      final repository = ApiTeacherRatingRepository(ApiHandler(dio));
      await expectLater(
        repository.save(submission(ratings())),
        throwsA(isA<RatingFailure>().having((e) => e.kind, 'kind', kind)),
      );
    });
  }

  test('keeps malformed responses and offline failures distinct', () async {
    final adapter = OfflineJsonQueueAdapter([
      JsonReply(200, jsonEnvelope({'pairs': []})),
    ]);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final repository = ApiTeacherRatingRepository(ApiHandler(dio));
    await expectLater(
      repository.load(),
      throwsA(
        isA<RatingFailure>().having(
          (e) => e.kind,
          'kind',
          RatingFailureKind.network,
        ),
      ),
    );
    adapter.offline = false;
    await expectLater(
      repository.load(),
      throwsA(
        isA<RatingFailure>().having(
          (e) => e.kind,
          'kind',
          RatingFailureKind.invalidResponse,
        ),
      ),
    );
  });
}
