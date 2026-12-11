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

/// What the server asks of this app version. Mirrors `client.update` of
/// `GET /api/app/config`: `none`, `available` (a newer version exists) or
/// `required` (this version is no longer supported). A value the app does not
/// know gives no verdict at all (see [AppUpdateAdvice.undecided]).
enum AppUpdateRequirement { none, available, required }

class AppUpdateAdvice {
  const AppUpdateAdvice({
    this.requirement = AppUpdateRequirement.none,
    this.storeUrl,
    this.latestVersion,
    this.hasVerdict = true,
  });

  /// The server said, explicitly, that nothing is asked of this version.
  static const none = AppUpdateAdvice();

  /// The answer carried no usable verdict: no `client` section (the version
  /// header did not arrive, or the server is older), or a value this app does
  /// not know. That is not "none": what the app already knows stays, so a
  /// blocked version is never freed by an answer that did not look at it.
  static const undecided = AppUpdateAdvice(hasVerdict: false);

  /// False for [undecided]; the other fields mean nothing then.
  final bool hasVerdict;

  final AppUpdateRequirement requirement;

  /// Where to get the new version. Only an `https` link is ever kept.
  final Uri? storeUrl;

  /// The newest released version of this platform, when the server states it.
  final String? latestVersion;

  /// Never throws: whatever is unreadable here gives no verdict, so a broken
  /// update section can never hide the maintenance state next to it, and never
  /// frees a version that is already known to be unsupported.
  factory AppUpdateAdvice.fromConfig(Map<Object?, Object?> config) {
    try {
      final client = config['client'];
      if (client is! Map) return undecided;
      final requirement = switch (client['update']) {
        'required' => AppUpdateRequirement.required,
        'available' => AppUpdateRequirement.available,
        'none' => AppUpdateRequirement.none,
        _ => null,
      };
      if (requirement == null) return undecided;
      if (requirement == AppUpdateRequirement.none) return none;
      final platform = client['platform'];
      String? latest;
      String? releaseUrl;
      final releases = config['releases'];
      if (releases is List && platform is String) {
        for (final release in releases) {
          if (release is Map && release['platform'] == platform) {
            final version = release['latestVersion'];
            if (version is String && version.trim().isNotEmpty) {
              latest = version.trim();
            }
            releaseUrl = release['storeUrl'] is String
                ? release['storeUrl'] as String
                : null;
            break;
          }
        }
      }
      return AppUpdateAdvice(
        requirement: requirement,
        storeUrl: _httpsUrl(client['storeUrl']) ?? _httpsUrl(releaseUrl),
        latestVersion: latest,
      );
    } catch (_) {
      return undecided;
    }
  }

  static Uri? _httpsUrl(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }
}

class AppConfigSnapshot {
  const AppConfigSnapshot({
    required this.serverTime,
    required this.maintenance,
    this.campusTimeZone,
    this.campusOffsetMinutes,
    this.update = AppUpdateAdvice.none,
  });

  final DateTime serverTime;
  final MaintenanceWindow maintenance;
  final AppUpdateAdvice update;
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
      update: AppUpdateAdvice.fromConfig(config),
    );
  }
}

class AppConfigRepository {
  const AppConfigRepository(this._api, {this.clientHeader});
  final ApiHandler _api;

  /// The value of `X-UTS-Client` (`android/1.0.0+1`), or null when it cannot
  /// be read. The server chooses the update advice from it.
  final Future<String?> Function()? clientHeader;

  Future<AppConfigSnapshot> fetch(CancelToken cancel) async {
    const deadline = Duration(seconds: 5);
    final response =
        await (() async {
          final client = await clientHeader?.call();
          final options = sessionOptions(SessionRequestPolicy.public)
              .copyWith(followRedirects: false);
          return _api.getData(
            appConfigPath,
            decode: AppConfigSnapshot.fromData,
            options: client == null
                ? options
                : options.copyWith(headers: {clientHeaderName: client}),
            cancelToken: cancel,
          );
        })().timeout(
          deadline,
          onTimeout: () {
            cancel.cancel();
            throw TimeoutException('App config deadline exceeded');
          },
        );
    return response.data;
  }
}
