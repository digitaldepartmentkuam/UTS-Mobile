import 'package:flutter_application_1/features/student/teacher_rating/data/teacher_ratings_dto.dart';
import 'package:flutter_application_1/features/student/teacher_rating/domain/teacher_ratings.dart';

Map<String, Object?> _round(String title) => {
  'roundID_Enc': 'round',
  'title': title,
  'opensOn': '2026-12-10',
  'closesOn': '2026-12-20',
};

Map<String, Object?> _criterion(String id, {bool active = true}) => {
  'criterionID_Enc': id,
  'titleRu': 'Объяснение',
  'titleKz': 'Түсіндіру',
  'titleEn': 'Explanation',
  'isActive': active,
};

Map<String, Object?> ratingJson({
  bool open = true,
  bool rated = false,
  bool withNext = true,
  String criterion = 'question',
  String title = 'December round',
}) => {
  'round': open ? _round(title) : null,
  'next': !open && withNext ? _round('January round') : null,
  'criteria': open
      ? [_criterion(criterion), _criterion('inactive', active: false)]
      : [],
  'commentAtOrBelow': 2,
  'pairs': open
      ? [
          {
            'teacherID_Enc': 'teacher-1',
            'subjectID_Enc': 'subject-1',
            'teacherName': 'Alex Smith',
            'subjectName': 'Math',
            'held': 5,
            'attended': 4,
            'canRate': true,
            'mine': rated
                ? {
                    'scores': [
                      {'criterionID_Enc': criterion, 'score': 4},
                    ],
                    'comment': 'Existing draft',
                  }
                : null,
          },
          {
            'teacherID_Enc': 'teacher-2',
            'subjectID_Enc': 'subject-2',
            'teacherName': 'Alex Smith',
            'subjectName': 'Physics',
            'held': 5,
            'attended': 1,
            'canRate': false,
            'mine': null,
          },
        ]
      : [],
  'rated': open && rated ? 1 : 0,
  'total': open ? 1 : 0,
};

TeacherRatings ratings({bool rated = false}) =>
    decodeTeacherRatings(ratingJson(rated: rated));

RatingSubmission submission(TeacherRatings page) => RatingSubmission(
  roundId: page.round!.id,
  pairId: page.pairs.first.id,
  scores: {page.criteria.first.id: 4},
  comment: null,
);
