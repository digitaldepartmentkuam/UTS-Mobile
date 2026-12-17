import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/attendance_location.dart';

/// One foreground fix. No location history or background service configuration.
class DeviceAttendanceLocationService implements AttendanceLocationService {
  static const acquisitionTimeout = Duration(seconds: 20);
  void Function()? _cancelPending;
  @override
  void cancel() {
    _cancelPending?.call();
  }

  @override
  bool get isForeground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  Future<AttendanceLocation> locate() async {
    cancel();
    if (kIsWeb ||
        !{
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform)) {
      return const AttendanceLocation(AttendanceLocationStatus.unsupported);
    }
    if (!isForeground) {
      return const AttendanceLocation(AttendanceLocationStatus.unavailable);
    }
    final result = Completer<AttendanceLocation>();
    StreamSubscription<Position>? subscription;
    Completer<void>? resumed;
    Timer? timer;
    void finish(AttendanceLocation value) {
      if (!result.isCompleted) {
        result.complete(value);
      }
    }

    void armTimeout() {
      timer ??= Timer(acquisitionTimeout, () {
        finish(const AttendanceLocation(AttendanceLocationStatus.timeout));
      });
    }

    void cancelRequest() =>
        finish(const AttendanceLocation(AttendanceLocationStatus.unavailable));
    _cancelPending = cancelRequest;
    final lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.resumed) {
          final signal = resumed;
          resumed = null;
          if (signal != null && !signal.isCompleted) signal.complete();
        }
        if (state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached ||
            state == AppLifecycleState.hidden) {
          finish(
            const AttendanceLocation(AttendanceLocationStatus.unavailable),
          );
        }
      },
    );
    Future<bool> foreground() async {
      if (result.isCompleted) return false;
      if (isForeground) return true;
      if (WidgetsBinding.instance.lifecycleState !=
          AppLifecycleState.inactive) {
        finish(const AttendanceLocation(AttendanceLocationStatus.unavailable));
        return false;
      }
      // Permission futures can resolve before the OS emits resumed. Inactive
      // is temporary focus loss, not proof that the app entered the background.
      armTimeout();
      resumed ??= Completer<void>();
      await Future.any<void>([
        resumed!.future,
        result.future.then<void>((_) {}),
      ]);
      return !result.isCompleted && isForeground;
    }

    Future<void> collect() async {
      try {
        if (!await Geolocator.isLocationServiceEnabled().timeout(
          acquisitionTimeout,
        )) {
          if (await foreground()) {
            finish(
              const AttendanceLocation(AttendanceLocationStatus.unavailable),
            );
          }
          return;
        }
        if (!await foreground()) return;
        var permission = await Geolocator.checkPermission().timeout(
          acquisitionTimeout,
        );
        if (!await foreground()) return;
        if (permission == LocationPermission.denied) {
          timer?.cancel();
          timer = null;
          // User interaction time is not the GPS acquisition timeout. Logout
          // and real backgrounding can still complete/cancel result meanwhile.
          permission = await Geolocator.requestPermission();
        }
        if (result.isCompleted) return;
        armTimeout();
        if (!await foreground()) return;
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          finish(const AttendanceLocation(AttendanceLocationStatus.denied));
          return;
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          finish(
            const AttendanceLocation(AttendanceLocationStatus.unavailable),
          );
          return;
        }
        final LocationSettings settings =
            defaultTargetPlatform == TargetPlatform.iOS
            ? AppleSettings(
                accuracy: LocationAccuracy.medium,
                allowBackgroundLocationUpdates: false,
              )
            : AndroidSettings(accuracy: LocationAccuracy.medium);
        subscription = Geolocator.getPositionStream(locationSettings: settings)
            .listen(
              (position) async {
                if (!await foreground()) return;
                final value = AttendanceLocation(
                  AttendanceLocationStatus.ok,
                  lat: position.latitude,
                  lng: position.longitude,
                  accuracyM: position.accuracy,
                );
                finish(
                  value.isValid
                      ? value
                      : const AttendanceLocation(
                          AttendanceLocationStatus.unavailable,
                        ),
                );
              },
              onError: (Object _) => finish(
                const AttendanceLocation(AttendanceLocationStatus.unavailable),
              ),
              onDone: () => finish(
                const AttendanceLocation(AttendanceLocationStatus.unavailable),
              ),
            );
      } on TimeoutException {
        if (await foreground()) {
          finish(const AttendanceLocation(AttendanceLocationStatus.timeout));
        }
      } catch (_) {
        if (await foreground()) {
          finish(
            const AttendanceLocation(AttendanceLocationStatus.unavailable),
          );
        }
      }
    }

    unawaited(collect());
    try {
      return await result.future;
    } finally {
      if (identical(_cancelPending, cancelRequest)) _cancelPending = null;
      timer?.cancel();
      lifecycle.dispose();
      await subscription?.cancel();
    }
  }
}
