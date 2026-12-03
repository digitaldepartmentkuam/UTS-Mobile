import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_schedule_repository.dart';
import '../domain/schedule_repository.dart';
import '../domain/schedule_reference_repository.dart';
import '../../attendance/domain/attendance_checkin_repository.dart';

/// Один адаптер существующего ApiHandler, четыре независимых контракта.
final _apiScheduleRepositoryProvider = Provider(
  (ref) => ApiScheduleRepository.withHandler(
    ref.watch(apiHandlerProvider),
    deviceIdentity: ref.watch(deviceIdentityProvider),
    deviceInfo: ref.watch(mobileDeviceInfoProvider),
  ),
);
final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ref.watch(_apiScheduleRepositoryProvider),
);
final scheduleReferenceRepositoryProvider =
    Provider<ScheduleReferenceRepository>(
      (ref) => ref.watch(_apiScheduleRepositoryProvider),
    );
final attendanceCheckinRepositoryProvider =
    Provider<AttendanceCheckinRepository>(
      (ref) => ref.watch(_apiScheduleRepositoryProvider),
    );
final attendanceLocationRepositoryProvider =
    Provider<AttendanceLocationRepository>(
      (ref) => ref.watch(_apiScheduleRepositoryProvider),
    );
