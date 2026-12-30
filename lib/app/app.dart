import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'app_header_actions.dart';
import 'app_login_routes.dart';
import 'app_theme.dart';
import '../core/config/app_config.dart';
import '../core/network/session_coordinator.dart';
import '../core/providers/api_providers.dart';
import '../features/app_lock/application/app_lock_controller.dart';
import '../features/app_lock/presentation/app_lock_gate.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/student_home_screen.dart';
import '../features/app_lock/application/app_lock_binding.dart';
import '../features/app_update/application/app_update_controller.dart';
import '../features/app_update/presentation/app_update_gate.dart';
import '../features/maintenance/application/maintenance_controller.dart';
import '../features/maintenance/presentation/maintenance_gate.dart';
import '../features/student/attendance/application/attendance_action_controller.dart';
import '../features/student/attendance/application/attendance_summary_provider.dart';
import '../features/student/attendance/domain/attendance_models.dart';
import '../features/student/attendance/presentation/attendance_checkin_result.dart';
import '../shared/widgets/app_exit_scope.dart';
import '../features/admissions/account/presentation/activation_screen.dart';
import '../features/admissions/application/application/admissions_draft_providers.dart';
import '../features/admissions/application/presentation/application_status_screen.dart';
import '../features/admissions/application/domain/admissions_draft.dart';
import '../features/notifications/application/push_controller.dart';
import '../features/notifications/presentation/incoming_push_banner.dart';
import '../features/notifications/domain/notification_link.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class UtsApp extends ConsumerStatefulWidget {
  const UtsApp({super.key, this.attendanceLinks = const Stream.empty()});

  final Stream<Uri> attendanceLinks;

  @override
  ConsumerState<UtsApp> createState() => _UtsAppState();
}

class _UtsAppState extends ConsumerState<UtsApp> with WidgetsBindingObserver {
  late final SessionCoordinator _sessions;
  late final StreamSubscription<int> _sessionChanges;
  late final MaintenanceController _maintenance;
  StreamSubscription<Uri>? _linkSubscription;
  final _attendanceOrigin = AppConfig.attendanceAppLinkOrigin();
  final _pendingLinks = Queue<AttendanceQrPayload>();
  final _receivedLinks = <Hash>{};
  int? _authenticatedGeneration;
  Object? _attendanceOperation;
  bool _mayFollowLogin = false;
  bool _openLogin = false;
  bool _linkFrameScheduled = false;
  bool _navigationStarted = false;
  bool _recoveringAfterMaintenance = false;
  bool _guestPushScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _maintenance = ref.read(maintenanceProvider.notifier);
    ref.listenManual(maintenanceProvider.select((state) => state.isActive), (
      wasActive,
      active,
    ) {
      if (active) {
        FocusManager.instance.primaryFocus?.unfocus();
      } else if (wasActive == true && _navigationStarted) {
        unawaited(_recoverAfterMaintenance());
      }
      _scheduleAttendance();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
        unawaited(ref.read(pushPermissionCoordinatorProvider).requestOnce());
      }
      _maintenance.setForeground(
        lifecycle == null || lifecycle == AppLifecycleState.resumed,
        checkImmediately: false,
      );
    });
    _sessions = ref.read(sessionCoordinatorProvider);
    _sessionChanges = _sessions.generations.listen((_) {
      final auth = ref.read(authStateProvider);
      // The first password login deliberately advances the anonymous generation.
      if (_mayFollowLogin && auth.status == AuthStatus.loggingIn) {
        _mayFollowLogin = false;
      } else {
        _clearAttendance();
      }
    });
    ref.listenManual(authStateProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated ||
          next.status == AuthStatus.error) {
        unawaited(ref.read(pushControllerProvider.notifier).startGuest());
        _scheduleGuestPush();
      }
      _authenticatedGeneration = next.status == AuthStatus.authenticated
          ? _sessions.generation
          : null;
      if ((previous?.status == AuthStatus.authenticated &&
              next.status != AuthStatus.authenticated) ||
          next.message == AuthMessage.notStudent) {
        _clearAttendance();
      }
      _scheduleAttendance();
    }, fireImmediately: true);
    ref.listenManual(notificationNavigationProvider, (_, next) {
      if (next != null) _scheduleGuestPush();
    });
    ref.listenManual(incomingPushProvider, (_, next) {
      if (next != null &&
          ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
        unawaited(_refreshGuestApplications());
        final context = appNavigatorKey.currentContext;
        if (context != null) {
          showIncomingPushBanner(
            context,
            next,
            () => ref
                .read(notificationNavigationProvider.notifier)
                .request(const InboxTarget()),
          );
        }
      }
    });
    _listenForAttendanceLinks();
  }

  Future<void> _refreshGuestApplications() async {
    try {
      final draft = await ref.read(admissionsDraftProvider.future);
      for (final entry in draft.history) {
        if (!mounted ||
            ref.read(authStateProvider).status == AuthStatus.authenticated) {
          return;
        }
        await ref.read(admissionsDraftProvider.notifier).refresh(entry.number);
      }
    } catch (_) {
      /* Existing screens expose refresh errors and manual retry. */
    }
  }

  bool get _canRouteGuestPush {
    final status = ref.read(authStateProvider).status;
    return status == AuthStatus.unauthenticated || status == AuthStatus.error;
  }

  void _scheduleGuestPush() {
    final target = ref.read(notificationNavigationProvider);
    if (_guestPushScheduled || target == null || !_canRouteGuestPush) return;
    final generation = _sessions.generation;
    bool canOpen() =>
        mounted &&
        _sessions.isCurrent(generation) &&
        !_maintenanceBlocksNavigation &&
        _canRouteGuestPush &&
        identical(ref.read(notificationNavigationProvider), target);

    _guestPushScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _guestPushScheduled = false;
      try {
        if (!canOpen() || appNavigatorKey.currentState == null) return;
        final draft = target is SupportTarget
            ? AdmissionsDraft()
            : await ref
                  .read(admissionsDraftProvider.future)
                  .onError((_, _) => AdmissionsDraft());
        if (!canOpen()) return;
        final navigator = appNavigatorKey.currentState;
        if (navigator == null) return;
        ref.read(notificationNavigationProvider.notifier).clear();
        unawaited(
          navigator.push(
            target is SupportTarget
                ? AppLoginRoutes.create(initialNotificationTarget: target)
                : MaterialPageRoute<void>(
                    builder: (_) => draft.history.isEmpty
                        ? const ActivationScreen()
                        : ApplicationStatusScreen(
                            number: draft.history.first.number,
                          ),
                  ),
          ),
        );
      } finally {
        if (mounted &&
            !identical(ref.read(notificationNavigationProvider), target)) {
          _scheduleGuestPush();
        }
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didUpdateWidget(UtsApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attendanceLinks != widget.attendanceLinks) {
      unawaited(_linkSubscription?.cancel());
      _listenForAttendanceLinks();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _maintenance.setForeground(false);
    unawaited(_linkSubscription?.cancel());
    unawaited(_sessionChanges.cancel());
    _clearAttendance();
    super.dispose();
  }

  void _listenForAttendanceLinks() {
    if (_attendanceOrigin == null) return;
    // A platform error can contain the URL. Keep it out of diagnostics.
    _linkSubscription = widget.attendanceLinks.listen(
      _receiveAttendanceLink,
      onError: (Object _, StackTrace _) {},
    );
  }

  void _receiveAttendanceLink(Uri uri) {
    final payload = AttendanceQrPayload.parseAppLink(
      uri,
      trustedOrigin: _attendanceOrigin!,
    );
    if (payload == null) return;
    final auth = ref.read(authStateProvider);
    if (auth.status == AuthStatus.authenticated &&
        _authenticatedGeneration != _sessions.generation) {
      return;
    }
    final fingerprint = _attendanceFingerprint(payload);
    if (!_receivedLinks.add(fingerprint)) return;

    if (_pendingLinks.isEmpty) {
      _mayFollowLogin = switch (auth.status) {
        AuthStatus.checkingSession ||
        AuthStatus.unauthenticated ||
        AuthStatus.sessionUnavailable ||
        AuthStatus.error => true,
        _ => false,
      };
    }
    if (auth.status != AuthStatus.authenticated) _openLogin = true;
    // Prefer recent scans if a locked or signed-out app receives a burst.
    if (_pendingLinks.length == 8) _pendingLinks.removeFirst();
    _pendingLinks.addLast(payload);
    if (auth.status != AuthStatus.authenticated && _pendingLinks.length == 1) {
      // Register Back cancellation on the existing login route.
      setState(() {});
    }
    _scheduleAttendance();
  }

  void _clearAttendance() {
    _pendingLinks.clear();
    _mayFollowLogin = false;
    _openLogin = false;
    _attendanceOperation = null;
    _receivedLinks.clear();
  }

  Hash _attendanceFingerprint(AttendanceQrPayload payload) => const DartSha256()
      .hashSync(utf8.encode('${payload.token}${payload.sessionIdEnc}'));

  Widget _loginRoute({bool restoreSession = true}) => Builder(
    builder: (context) => AppExitScope(
      canPop: _pendingLinks.isEmpty || AppExitScope.isAndroidRoot(context),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _pendingLinks.isEmpty) return;
        setState(_clearAttendance);
      },
      onExitConfirmed: () {
        if (_pendingLinks.isNotEmpty) setState(_clearAttendance);
      },
      child: LoginScreen(
        restoreSession: restoreSession,
        onOpenApplicant: () => setState(_clearAttendance),
      ),
    ),
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _maintenance.setForeground(state == AppLifecycleState.resumed);
    if (state != AppLifecycleState.resumed) return;
    unawaited(ref.read(pushPermissionCoordinatorProvider).requestOnce());
    if (_maintenanceBlocksNavigation) return;
    _scheduleAttendance();
    final auth = ref.read(authStateProvider);
    if (auth.status == AuthStatus.unauthenticated) {
      unawaited(_refreshGuestApplications());
      unawaited(ref.read(pushControllerProvider.notifier).startGuest());
    }
    if (auth.status == AuthStatus.authenticated &&
        auth.user?.isStudent == true &&
        _attendanceUnlocked) {
      ref.invalidate(attendanceStatusProvider);
      ref.invalidate(myAttendanceSummaryProvider);
    }
    if (auth.status == AuthStatus.sessionUnavailable &&
        (auth.message == AuthMessage.connection ||
            auth.message == AuthMessage.timeout ||
            auth.message == AuthMessage.server ||
            auth.message == AuthMessage.mobileSignInUnavailable)) {
      unawaited(ref.read(authStateProvider.notifier).checkSession());
    }
  }

  /// The app is closed behind a full-screen notice: maintenance, or an update
  /// that is required. Back gestures and incoming links must do nothing then.
  bool get _maintenanceBlocksNavigation =>
      _recoveringAfterMaintenance ||
      ref.read(maintenanceProvider).isActive ||
      ref.read(appUpdateProvider).isRequired;

  @override
  Future<bool> didPopRoute() async => _maintenanceBlocksNavigation;

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) =>
      _maintenanceBlocksNavigation;

  Future<void> _recoverAfterMaintenance() async {
    if (_recoveringAfterMaintenance) return;
    final auth = ref.read(authStateProvider);
    if (auth.status != AuthStatus.sessionUnavailable &&
        auth.status != AuthStatus.authenticated) {
      return;
    }
    setState(() => _recoveringAfterMaintenance = true);
    try {
      await ref.read(authStateProvider.notifier).recoverAfterMaintenance();
    } finally {
      if (mounted) {
        setState(() => _recoveringAfterMaintenance = false);
        _scheduleAttendance();
      }
    }
  }

  void _scheduleAttendance() {
    if (_pendingLinks.isEmpty ||
        _attendanceOperation != null ||
        _linkFrameScheduled) {
      return;
    }
    _linkFrameScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _linkFrameScheduled = false;
      if (mounted) unawaited(_processAttendance());
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool get _attendanceUnlocked {
    if (_authenticatedGeneration != _sessions.generation) return false;
    final binding = ref.read(appLockBindingProvider);
    return !binding.isLoading &&
        !binding.hasError &&
        ref.read(appLockControllerProvider).stage == AppLockStage.unlocked;
  }

  Future<void> _processAttendance() async {
    if (_pendingLinks.isEmpty ||
        _attendanceOperation != null ||
        _maintenanceBlocksNavigation ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final navigator = appNavigatorKey.currentState;
    // AppLockGate removes the root Navigator while protected content is closed.
    if (navigator == null) return;
    final auth = ref.read(authStateProvider);
    if (auth.status != AuthStatus.authenticated) {
      if (_openLogin) {
        _openLogin = false;
        navigator.popUntil((route) => route.isFirst);
      }
      return;
    }
    if (auth.user?.isStudent != true) {
      _clearAttendance();
      return;
    }
    if (!_attendanceUnlocked) return;
    final context = navigator.overlay?.context;
    if (context == null) return;

    final generation = _sessions.generation;
    final operation = _attendanceOperation = Object();
    final payload = _pendingLinks.removeFirst();
    final controller = ref.read(attendanceActionProvider.notifier);
    bool canShowResult() =>
        mounted &&
        context.mounted &&
        !_maintenanceBlocksNavigation &&
        _sessions.isCurrent(generation) &&
        identical(_attendanceOperation, operation) &&
        _attendanceUnlocked;
    try {
      final active = ref.read(attendanceActionProvider)[payload.sessionIdEnc];
      if (active?.isLoading == true ||
          active?.value?.verification == AttendanceVerification.checking) {
        _receivedLinks.remove(_attendanceFingerprint(payload));
        return;
      }
      late final MaterialPageRoute<void> route;
      Future<void> submit() async {
        final result = await controller.submitQr(
          payload.sessionIdEnc,
          payload.token,
        );
        if (context.mounted && route.isCurrent && canShowResult()) {
          await requestAttendanceLocation(
            context,
            controller,
            payload.sessionIdEnc,
            result,
          );
        }
      }

      var attempt = submit();
      route = openAttendanceCheckinScreen(
        context,
        payload.sessionIdEnc,
        onRetry: () {
          if (canShowResult()) attempt = submit();
        },
      );
      await route.completed;
      await attempt;
      if (canShowResult()) {
        if (ref
                .read(attendanceActionProvider)[payload.sessionIdEnc]
                ?.hasError ==
            true) {
          _receivedLinks.remove(_attendanceFingerprint(payload));
        }
        controller.dismissResult(payload.sessionIdEnc);
      }
    } finally {
      if (identical(_attendanceOperation, operation)) {
        _attendanceOperation = null;
        if (mounted) _scheduleAttendance();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final maintenanceActive = ref.watch(
      maintenanceProvider.select((state) => state.isActive),
    );
    if (!maintenanceActive) _navigationStarted = true;
    final authStatus = ref.watch(
      authStateProvider.select((state) => state.status),
    );
    final authenticated = authStatus == AuthStatus.authenticated;
    final startup = _navigationStarted
        ? ref.watch(appLockStartupProvider)
        : null;
    final protectedStartup = startup?.value == true;
    final loginRequested = ref.watch(appLockLoginRequestedProvider);
    if (authenticated &&
        startup != null &&
        !startup.isLoading &&
        !startup.hasError) {
      ref.listen(appLockBindingProvider, (_, _) => _scheduleAttendance());
      ref.listen(
        appLockControllerProvider.select((lock) => lock.stage),
        (_, _) => _scheduleAttendance(),
      );
    }
    _scheduleAttendance();

    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,

      locale: locale,

      supportedLocales: const [Locale('ru'), Locale('kk'), Locale('en')],

      localizationsDelegates: AppLocalizations.localizationsDelegates,

      theme: buildAppTheme(),

      navigatorKey: appNavigatorKey,

      home: authenticated
          ? const StudentHomeScreen()
          : _loginRoute(restoreSession: !protectedStartup && !loginRequested),
      routes: {'/student-login': (_) => _loginRoute()},

      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: AppLoginRoutes(
            child: AppHeaderActions(
              child: MaintenanceGate(
                recovering: _recoveringAfterMaintenance,
                child: _navigationStarted && child != null
                    ? AppUpdateGate(
                        child: AppLockGate(
                          // For plugins that still use the SDK's Material:
                          // office_viewer, flutter_math_fork.
                          // ignore: deprecated_member_use
                          child: MaterialUiCompatibilityBridge(child: child),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        );
      },
    );
  }
}
