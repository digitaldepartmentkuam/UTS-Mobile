import 'attendance_models.dart';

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
