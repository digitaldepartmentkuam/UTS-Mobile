import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config_repository.dart';
import '../../../core/network/api_handler.dart';
import '../../../core/network/maintenance_http.dart';
import '../../../core/providers/api_providers.dart';

enum MaintenancePhase { unknown, open, scheduled, active, unavailable }

class MaintenanceState {
  const MaintenanceState({
    this.phase = MaintenancePhase.unknown,
    this.window,
    this.checking = false,
  });

  final MaintenancePhase phase;
  final MaintenanceWindow? window;
  final bool checking;
  bool get isActive => window?.isActive == true;
}

final maintenanceProvider =
    NotifierProvider<MaintenanceController, MaintenanceState>(
      MaintenanceController.new,
    );

class MaintenanceController extends Notifier<MaintenanceState> {
  static const _pollInterval = Duration(seconds: 30);
  static const _cacheLifetime = Duration(seconds: 5);

  late MaintenanceHttp _http;
  Future<void>? _flight;
  CancelToken? _cancel;
  Timer? _timer;
  AppConfigSnapshot? _snapshot;
  Duration _snapshotAt = Duration.zero;
  (DateTime?, DateTime?, String?)? _dismissed;
  bool _foreground = false;
  int _failedChecks = 0;
  int _activation = 0;

  @override
  MaintenanceState build() {
    _http = ref.read(maintenanceHttpProvider);
    final subscription = _http.rejections.listen(_onRejected);
    ref.onDispose(() {
      _timer?.cancel();
      _cancel?.cancel();
      unawaited(subscription.cancel());
    });
    return const MaintenanceState();
  }

  String? get campusTimeZone => _snapshot?.campusTimeZone;
  int? get campusOffsetMinutes => _snapshot?.campusOffsetMinutes;
  DateTime get estimatedServerTime {
    final snapshot = _snapshot;
    return snapshot == null
        ? DateTime.now().toUtc()
        : snapshot.serverTime.add(_http.elapsed() - _snapshotAt);
  }

  MaintenanceWindow? get visibleSchedule {
    final window = state.window;
    return !state.isActive &&
            window?.startsAt?.isAfter(estimatedServerTime) == true &&
            window!.identity != _dismissed
        ? window
        : null;
  }

  void dismissSchedule() {
    final window = visibleSchedule;
    if (window == null) return;
    _dismissed = window.identity;
    state = MaintenanceState(
      phase: state.phase,
      window: window,
      checking: state.checking,
    );
  }

  void setForeground(bool foreground, {bool checkImmediately = true}) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (!foreground) {
      _timer?.cancel();
      return;
    }
    if (checkImmediately &&
        (state.isActive ||
            state.phase == MaintenancePhase.scheduled ||
            state.phase == MaintenancePhase.unavailable)) {
      unawaited(check());
    } else {
      _schedule();
    }
  }

  Future<void> check() {
    final current = _flight;
    if (current != null) return current;
    _timer?.cancel();
    final cancel = _cancel = CancelToken();
    final activation = _activation;
    // Publish the flight before notifying state listeners.
    final flight = _flight = Future<void>.microtask(
      () => _check(cancel, activation),
    );
    state = MaintenanceState(
      phase: state.phase,
      window: state.window,
      checking: true,
    );
    return flight;
  }

  Future<void> _check(CancelToken cancel, int activation) async {
    try {
      if (!ref.mounted) return;
      final config = await ref.read(appConfigRepositoryProvider).fetch(cancel);
      if (!ref.mounted) return;
      if (!config.maintenance.isActive && activation != _activation) {
        // This read began before the first maintenance rejection arrived.
        return;
      }
      final wasActive = state.isActive;
      _snapshot = config;
      _snapshotAt = _http.elapsed();
      _failedChecks = 0;
      final window = config.maintenance;
      if (!window.isActive && wasActive) _http.confirmOpen();
      if (window.identity != _dismissed) _dismissed = null;
      state = MaintenanceState(
        phase: window.isActive
            ? MaintenancePhase.active
            : window.startsAt?.isAfter(config.serverTime) == true
            ? MaintenancePhase.scheduled
            : MaintenancePhase.open,
        window: window,
      );
    } on ApiTransportException {
      _markUnavailable();
    } on ApiEnvelopeException {
      _markUnavailable();
    } on TimeoutException {
      _markUnavailable();
    } finally {
      _flight = null;
      _cancel = null;
      if (ref.mounted) {
        if (state.checking) {
          state = MaintenanceState(phase: state.phase, window: state.window);
        }
        _schedule();
      }
    }
  }

  void _markUnavailable() {
    if (!ref.mounted) return;
    if (_failedChecks < 3) _failedChecks++;
    state = MaintenanceState(
      phase: MaintenancePhase.unavailable,
      window: state.window,
    );
  }

  void _onRejected(MaintenanceRejection rejection) {
    if (state.isActive) return;
    _activation++;
    state = MaintenanceState(
      phase: MaintenancePhase.active,
      window: MaintenanceWindow(
        isActive: true,
        endsAt: rejection.endsAt,
        message: rejection.message,
      ),
      checking: state.checking,
    );
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_foreground || _flight != null) return;
    final backoff =
        _pollInterval * (1 << (_failedChecks > 0 ? _failedChecks - 1 : 0));
    final startsAt = _snapshot?.maintenance.startsAt;
    if (state.isActive) {
      _timer = Timer(backoff, check);
    } else if (startsAt != null && startsAt.isAfter(_snapshot!.serverTime)) {
      final untilStart = startsAt.difference(estimatedServerTime);
      final minimum = _failedChecks == 0 ? _cacheLifetime : backoff;
      _timer = Timer(untilStart > minimum ? untilStart : minimum, check);
    }
  }
}
