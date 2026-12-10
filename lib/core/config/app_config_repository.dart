import 'dart:async';

import 'package:dio/dio.dart';

import '../network/api_handler.dart';
import '../network/maintenance_http.dart';
import '../network/session_coordinator.dart';

class MaintenanceWindow {
  const MaintenanceWindow({
    required this.isActive,
    this.startsAt,
    this.endsAt,
    this.message,
  });

  final bool isActive;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? message;

  (DateTime?, DateTime?, String?) get identity => (startsAt, endsAt, message);
}

class AppConfigSnapshot {
  const AppConfigSnapshot({
    required this.serverTime,
    required this.maintenance,
    this.campusTimeZone,
    this.campusOffsetMinutes,
  });

  final DateTime serverTime;
  final MaintenanceWindow maintenance;
  final String? campusTimeZone;
  final int? campusOffsetMinutes;

  factory AppConfigSnapshot.fromData(Object? data) {
    final config = data is Map ? data : const {};
    final serverTime = parseApiUtcTime(config['serverTime']);
    final maintenance = config['maintenance'];
    if (serverTime == null ||
        maintenance is! Map ||
        maintenance['isActive'] is! bool) {
      throw const FormatException('Invalid app config maintenance state');
    }
    DateTime? date(String key) {
      final value = maintenance[key];
      if (value == null) return null;
      return parseApiUtcTime(value) ??
          (throw const FormatException('Invalid maintenance timestamp'));
    }

    final message = maintenance['message'];
    if (message != null && message is! String) {
      throw const FormatException('Invalid maintenance message');
    }
    final campus = config['campus'];
    final zone = campus is Map ? campus['timeZone'] : null;
    final offset = campus is Map ? campus['utcOffsetMinutes'] : null;
    return AppConfigSnapshot(
      serverTime: serverTime,
      maintenance: MaintenanceWindow(
        isActive: maintenance['isActive'] as bool,
        startsAt: date('startsAt'),
        endsAt: date('endsAt'),
        message: message is String && message.trim().isNotEmpty
            ? message
            : null,
      ),
      campusTimeZone: zone is String && zone.isNotEmpty ? zone : null,
      campusOffsetMinutes: offset is int && offset.abs() <= 14 * 60
          ? offset
          : null,
    );
  }
}

class AppConfigRepository {
  const AppConfigRepository(this._api);
  final ApiHandler _api;

  Future<AppConfigSnapshot> fetch(CancelToken cancel) async {
    const deadline = Duration(seconds: 5);
    final response = await _api
        .getData(
          appConfigPath,
          decode: AppConfigSnapshot.fromData,
          options: sessionOptions(SessionRequestPolicy.public)
              .copyWith(followRedirects: false),
          cancelToken: cancel,
        )
        .timeout(
          deadline,
          onTimeout: () {
            cancel.cancel();
            throw TimeoutException('App config deadline exceeded');
          },
        );
    return response.data;
  }
}
