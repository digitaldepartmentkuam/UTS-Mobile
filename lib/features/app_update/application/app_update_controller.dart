import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config_repository.dart';
import '../../../core/providers/api_providers.dart';

/// Where the soft-update prompt remembers "Later" (the version it was said for).
const appUpdateDismissedKey = 'uts.app_update.dismissed_version';

/// Android store page, used only when the server states no link.
final _playStoreUrl = Uri.https('play.google.com', '/store/apps/details', {
  'id': 'kz.kuam.uts.mobile',
});

class AppUpdateState {
  const AppUpdateState({
    this.requirement = AppUpdateRequirement.none,
    this.storeUrl,
    this.latestVersion,
    this.dismissed = false,
  });

  final AppUpdateRequirement requirement;
  final Uri? storeUrl;
  final String? latestVersion;

  /// The user chose "Later" for [latestVersion].
  final bool dismissed;

  /// This version is no longer supported: the app cannot be used.
  bool get isRequired => requirement == AppUpdateRequirement.required;

  /// A newer version exists and the user has not postponed it.
  bool get promptVisible =>
      requirement == AppUpdateRequirement.available && !dismissed;
}

final appUpdateProvider = NotifierProvider<AppUpdateController, AppUpdateState>(
  AppUpdateController.new,
);

/// Opens the store page. Replaced in tests.
final appUpdateLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// The clock behind the gap between checks. Replaced in tests.
final appUpdateClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Asks `/api/app/config` whether this version must or may update.
///
/// It only ever follows the server's advice (`client.update`); it never decides
/// by itself. A failed check, or an answer without a verdict, changes nothing:
/// a version already known to be unsupported stays blocked, and a working app
/// is never blocked by an error.
class AppUpdateController extends Notifier<AppUpdateState> {
  static const _minimumGap = Duration(seconds: 30);

  Future<void>? _flight;
  CancelToken? _cancel;
  DateTime? _lastCheck;
  bool _attempted = false;

  @override
  AppUpdateState build() {
    ref.onDispose(() => _cancel?.cancel());
    return const AppUpdateState();
  }

  /// Where "Update" goes, or null when there is nowhere to send the user.
  Uri? get storeUri =>
      state.storeUrl ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? _playStoreUrl
          : null);

  /// Asks the server now (startup). Never throws.
  Future<void> check({bool force = false}) {
    final current = _flight;
    if (current != null) return current;
    final last = _lastCheck;
    if (!force &&
        last != null &&
        ref.read(appUpdateClockProvider)().difference(last) < _minimumGap) {
      return Future<void>.value();
    }
    _attempted = true;
    return _flight = _run().whenComplete(() => _flight = null);
  }

  /// Asks again when the user comes back to the app (for example from the
  /// store). Does nothing before the startup check has been made, and not more
  /// often than every [_minimumGap].
  Future<void> checkOnResume() => _attempted ? check() : Future<void>.value();

  Future<void> _run() async {
    final cancel = _cancel = CancelToken();
    try {
      final config = await ref
          .read(appUpdateConfigRepositoryProvider)
          .fetch(cancel);
      if (!ref.mounted) return;
      _lastCheck = ref.read(appUpdateClockProvider)();
      await _apply(config.update);
    } catch (_) {
      // Keep what is known. A missing answer is not an update decision.
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  Future<void> _apply(AppUpdateAdvice advice) async {
    // An answer that carried no verdict (no `client` section, an unknown value)
    // did not look at this version, so it frees nothing and blocks nothing:
    // only an explicit `none`, `available` or `required` changes the state.
    if (!advice.hasVerdict) return;
    var dismissed = false;
    if (advice.requirement == AppUpdateRequirement.available) {
      dismissed = await _wasPostponed(advice.latestVersion);
      if (!ref.mounted) return;
    }
    state = AppUpdateState(
      requirement: advice.requirement,
      storeUrl: advice.storeUrl,
      latestVersion: advice.latestVersion,
      dismissed: dismissed,
    );
  }

  Future<bool> _wasPostponed(String? latest) async {
    // A server that states no latest version cannot tell one release from the
    // next, so "Later" then holds until the app is restarted.
    if (latest == null) return state.dismissed;
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(appUpdateDismissedKey) == latest;
    } catch (_) {
      return false;
    }
  }

  /// "Later": hides the prompt until a newer version than this one appears.
  Future<void> postpone() async {
    if (!state.promptVisible) return;
    final latest = state.latestVersion;
    state = AppUpdateState(
      requirement: state.requirement,
      storeUrl: state.storeUrl,
      latestVersion: latest,
      dismissed: true,
    );
    if (latest == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(appUpdateDismissedKey, latest);
    } catch (_) {
      // The prompt stays hidden for this launch.
    }
  }

  /// "Update": opens the store. False when there is no link or it did not open.
  Future<bool> openStore() async {
    final uri = storeUri;
    if (uri == null) return false;
    try {
      return await ref.read(appUpdateLauncherProvider)(uri);
    } catch (_) {
      return false;
    }
  }
}
