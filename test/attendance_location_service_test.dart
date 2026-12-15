import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_application_1/features/student/attendance/data/device_attendance_location_service.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_location.dart';

class _Geo extends GeolocatorPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requested = LocationPermission.denied;
  int requests = 0;
  int streams = 0;
  int cancels = 0;
  Completer<LocationPermission>? permissionDialog;
  void Function()? onRequest;
  LocationSettings? settings;
  late final positions = StreamController<Position>.broadcast(
    onCancel: () {
      cancels++;
    },
  );
  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    onRequest?.call();
    return permissionDialog?.future ?? requested;
  }

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    settings = locationSettings;
    streams++;
    return positions.stream;
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late GeolocatorPlatform original;
  late _Geo platform;
  late DeviceAttendanceLocationService service;
  setUp(() {
    original = GeolocatorPlatform.instance;
    platform = _Geo();
    GeolocatorPlatform.instance = platform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    service = DeviceAttendanceLocationService();
  });
  tearDown(() async {
    service.cancel();
    GeolocatorPlatform.instance = original;
    debugDefaultTargetPlatformOverride = null;
    await platform.positions.close();
  });

  test(
    'permission result before resumed waits instead of cancelling GPS',
    () async {
      platform.permission = LocationPermission.denied;
      platform.permissionDialog = Completer<LocationPermission>();
      platform.onRequest = () =>
          binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final pending = service.locate();
      await Future<void>.delayed(Duration.zero);
      expect(platform.requests, 1);
      platform.permissionDialog!.complete(LocationPermission.whileInUse);
      await Future<void>.delayed(Duration.zero);
      expect(
        platform.streams,
        0,
        reason: 'Do not start GPS under the system dialog',
      );
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      expect(
        platform.streams,
        1,
        reason: 'Granted permission must start GPS after resumed',
      );
      platform.positions.add(
        Position(
          latitude: 53.28,
          longitude: 69.38,
          timestamp: DateTime.now(),
          accuracy: 20,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
      );
      expect((await pending).status, AttendanceLocationStatus.ok);
    },
  );

  test(
    'denied permission also waits for resumed so its status can be sent',
    () async {
      platform.permission = LocationPermission.denied;
      platform.permissionDialog = Completer<LocationPermission>();
      platform.onRequest = () =>
          binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      var completed = false;
      final pending = service.locate().then((result) {
        completed = true;
        return result;
      });
      await Future<void>.delayed(Duration.zero);
      platform.permissionDialog!.complete(LocationPermission.denied);
      await Future<void>.delayed(Duration.zero);
      expect(completed, false);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect((await pending).status, AttendanceLocationStatus.denied);
      expect(platform.streams, 0);
    },
  );

  for (final background in [false, true]) {
    test(
      '${background ? "background" : "caller cancellation"} during permission cannot restart GPS on resumed',
      () async {
        platform.permission = LocationPermission.denied;
        platform.permissionDialog = Completer<LocationPermission>();
        platform.onRequest = () =>
            binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        final pending = service.locate();
        await Future<void>.delayed(Duration.zero);
        if (background) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        } else {
          service.cancel();
        }
        expect((await pending).status, AttendanceLocationStatus.unavailable);
        platform.permissionDialog!.complete(LocationPermission.whileInUse);
        if (background) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        }
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await Future<void>.delayed(Duration.zero);
        expect(platform.streams, 0);
      },
    );
  }

  for (final permission in [
    LocationPermission.denied,
    LocationPermission.deniedForever,
  ]) {
    test('$permission returns denied without starting GPS', () async {
      platform.permission = permission;
      final result = await service.locate();
      expect(result.status, AttendanceLocationStatus.denied);
      expect(
        platform.requests,
        permission == LocationPermission.denied ? 1 : 0,
      );
      expect(platform.streams, 0);
    });
  }
  test('disabled GPS reports unavailable', () async {
    platform.enabled = false;
    expect(
      (await service.locate()).status,
      AttendanceLocationStatus.unavailable,
    );
    expect(platform.requests, 0);
    expect(platform.streams, 0);
  });
  test('indeterminate permission never starts GPS', () async {
    platform.permission = LocationPermission.unableToDetermine;
    expect(
      (await service.locate()).status,
      AttendanceLocationStatus.unavailable,
    );
    expect(platform.streams, 0);
  });
  test(
    'stream ending before a fix reports unavailable without coordinates',
    () async {
      final pending = service.locate();
      await Future<void>.delayed(Duration.zero);
      await platform.positions.close();
      final result = await pending;
      expect(result.status, AttendanceLocationStatus.unavailable);
      expect(result.lat, isNull);
    },
  );
  test(
    'non-mobile platform reports unsupported without permission request',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(
        (await service.locate()).status,
        AttendanceLocationStatus.unsupported,
      );
      expect(platform.requests, 0);
    },
  );
  test(
    'first fix cancels stream and never configures Android foreground service',
    () async {
      final pending = service.locate();
      await Future<void>.delayed(Duration.zero);
      platform.positions.add(
        Position(
          latitude: 53.28,
          longitude: 69.38,
          timestamp: DateTime.now(),
          accuracy: 20,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
      );
      final result = await pending;
      expect(result.status, AttendanceLocationStatus.ok);
      expect(result.lat, 53.28);
      expect(platform.cancels, 1);
      expect(
        (platform.settings as AndroidSettings).foregroundNotificationConfig,
        isNull,
      );
    },
  );
  test(
    'backgrounding cancels active iOS stream and disables background updates',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final pending = service.locate();
      await Future<void>.delayed(Duration.zero);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect((await pending).status, AttendanceLocationStatus.unavailable);
      expect(
        (platform.settings as AppleSettings).allowBackgroundLocationUpdates,
        false,
      );
      expect(platform.cancels, 1);
    },
  );
  test('acquisition timeout cancels the stream', () async {
    final pending = service.locate();
    await Future<void>.delayed(Duration.zero);
    expect(platform.streams, 1);
    expect((await pending).status, AttendanceLocationStatus.timeout);
    expect(platform.cancels, 1);
  });
  test(
    'explicit cancellation stops acquisition before the first fix',
    () async {
      final pending = service.locate();
      await Future<void>.delayed(Duration.zero);
      service.cancel();
      expect((await pending).status, AttendanceLocationStatus.unavailable);
      expect(platform.cancels, 1);
    },
  );
}
