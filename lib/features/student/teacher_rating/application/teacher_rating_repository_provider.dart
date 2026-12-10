import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_teacher_rating_repository.dart';
import '../domain/teacher_rating_repository.dart';

final teacherRatingRepositoryProvider = Provider<TeacherRatingRepository>(
  (ref) => ApiTeacherRatingRepository(ref.watch(apiHandlerProvider)),
);
