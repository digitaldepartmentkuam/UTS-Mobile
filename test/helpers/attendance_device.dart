import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/security/device_identity_service.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';
import 'package:flutter_application_1/features/student/schedule/data/api_schedule_repository.dart';

class AttendanceDeviceInfo implements MobileDeviceInfoService {
  const AttendanceDeviceInfo();
  @override
  Future<MobileDeviceInfo> read() async => const MobileDeviceInfo(
    clientType: 'Android',
    deviceModel: 'Synthetic',
    osVersion: 'Synthetic',
    appVersion: '1.4.0+37',
  );
}

ApiScheduleRepository attendanceTestRepository(Dio dio) =>
    ApiScheduleRepository(
      dio,
      deviceIdentity: MemoryDeviceIdentityService(),
      deviceInfo: const AttendanceDeviceInfo(),
    );
