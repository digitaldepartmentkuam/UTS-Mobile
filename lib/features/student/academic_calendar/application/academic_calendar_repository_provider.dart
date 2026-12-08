import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_academic_calendar_repository.dart';
import '../domain/academic_calendar_repository.dart';

final academicCalendarRepositoryProvider = Provider<AcademicCalendarRepository>(
  (ref) => ApiAcademicCalendarRepository(ref.watch(apiHandlerProvider)),
);
