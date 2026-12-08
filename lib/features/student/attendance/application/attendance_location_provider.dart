import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/device_attendance_location_service.dart';
import '../domain/attendance_location.dart';

final attendanceLocationServiceProvider = Provider<AttendanceLocationService>(
  (ref) => DeviceAttendanceLocationService(),
);
