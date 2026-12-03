import 'attendance_models.dart';
import 'attendance_location.dart';

/// Статус и отметка посещаемости. Автоматический retry запрещён.
abstract interface class AttendanceCheckinRepository {
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc);
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  });
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  });
}

/// Optional evidence collection, independent from the accepted check-in.
abstract interface class AttendanceLocationRepository {
  Future<AttendanceLocationReceipt> sendLocation({
    required String sessionIdEnc,
    required AttendanceLocation location,
  });
}
