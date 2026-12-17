enum AttendanceLocationStatus { ok, denied, unavailable, timeout, unsupported }

class AttendanceLocation {
  const AttendanceLocation(this.status, {this.lat, this.lng, this.accuracyM});
  final AttendanceLocationStatus status;
  final double? lat;
  final double? lng;
  final double? accuracyM;
  bool get isValid => status != AttendanceLocationStatus.ok
      ? lat == null && lng == null && accuracyM == null
      : lat != null &&
            lat!.isFinite &&
            lat! >= -90 &&
            lat! <= 90 &&
            lng != null &&
            lng!.isFinite &&
            lng! >= -180 &&
            lng! <= 180 &&
            accuracyM != null &&
            accuracyM!.isFinite &&
            accuracyM! >= 0;
}

abstract interface class AttendanceLocationService {
  bool get isForeground;
  Future<AttendanceLocation> locate();
  void cancel();
}

class AttendanceLocationReceipt {
  const AttendanceLocationReceipt({required this.saved, this.reason});
  final bool saved;
  final String? reason;
}

enum AttendanceLocationProgress { requesting, saved, notSaved }
