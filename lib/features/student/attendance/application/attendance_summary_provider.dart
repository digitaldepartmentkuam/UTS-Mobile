import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_attendance_summary_repository.dart';
import '../domain/attendance_summary.dart';
import '../domain/attendance_summary_repository.dart';

final attendanceSummaryRepositoryProvider =
    Provider<AttendanceSummaryRepository>((ref) {
      return ApiAttendanceSummaryRepository.withHandler(
        ref.watch(apiHandlerProvider),
      );
    });

final myAttendanceSummaryProvider =
    FutureProvider.family<MyAttendanceSummary, String>(
      (ref, termIdEnc) => ref
          .watch(attendanceSummaryRepositoryProvider)
          .getMySummary(termIdEnc),
      retry: (_, _) => null,
    );
