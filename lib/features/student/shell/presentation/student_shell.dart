import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../notifications/application/push_controller.dart';
import '../../../notifications/domain/notification_link.dart';
import '../../../notifications/domain/push_gateway.dart';
import '../../../notifications/presentation/notifications_screen.dart';
import '../../home/presentation/student_dashboard_screen.dart';
import '../../profile/presentation/student_profile_screen.dart';
import '../../schedule/presentation/schedule_screen.dart';
import 'student_shell_navigation.dart';

class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key});
  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  int _index = 0;
  ScheduleSection _scheduleSection = ScheduleSection.lessons;
  bool _redirecting = false;
  bool _pushStarted = false;

  void _openSchedule(ScheduleSection section) {
    setState(() {
      _scheduleSection = section;
      _index = 1;
    });
  }

  void _selectTab(int index) {
    setState(() => _index = index);
  }

  void _handleBack(bool didPop, Object? result) {
    if (didPop) return;
    if (_index == 1 && _scheduleSection == ScheduleSection.attendance) {
      setState(() => _scheduleSection = ScheduleSection.lessons);
    } else if (_index != 0) {
      setState(() => _index = 0);
    }
  }

  void _openLogin() {
    if (_redirecting || !mounted) return;
    _redirecting = true;
    Navigator.of(context)
        .pushNamedAndRemoveUntil('/student-login', (_) => false);
  }

  /// Executes a navigation request coming from a push tap or a notification.
  /// Only navigates: nothing from the push is trusted as data.
  void _handleNotificationTarget(NotificationTarget target) {
    ref.read(notificationNavigationProvider.notifier).clear();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final shellRoute = ModalRoute.of(context);
    switch (target) {
      case ScheduleTarget():
        navigator.popUntil((route) => route == shellRoute);
        _openSchedule(ScheduleSection.lessons);
      case InboxTarget():
        var alreadyOpen = false;
        navigator.popUntil((route) {
          if (route.settings.name == kNotificationsRouteName) {
            alreadyOpen = true;
            return true;
          }
          return route == shellRoute;
        });
        if (!alreadyOpen) navigator.push(notificationsRoute());
      case ExternalTarget(:final uri):
        launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// A push that arrives while the app is open: a banner with «Открыть».
  void _showIncomingPush(PushMessage message) {
    ref.read(incomingPushProvider.notifier).clear();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        key: const Key('incoming-push-banner'),
        duration: Duration(seconds: message.urgent ? 10 : 6),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.title.isNotEmpty)
              Text(
                message.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            if (message.body.isNotEmpty)
              Text(message.body, maxLines: 3, overflow: TextOverflow.ellipsis),
          ],
        ),
        action: SnackBarAction(
          label: l10n.notificationsOpen,
          onPressed: () => ref
              .read(notificationNavigationProvider.notifier)
              .request(
                resolveNotificationLink(
                  message.link,
                  trustedHost: Uri.parse(AppConfig.apiBaseUrl).host,
                ),
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<NotificationTarget?>(notificationNavigationProvider, (
      previous,
      next,
    ) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _handleNotificationTarget(next),
        );
      }
    });
    ref.listen<PushMessage?>(incomingPushProvider, (previous, next) {
      if (next != null) _showIncomingPush(next);
    });
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated ||
          next.status == AuthStatus.error) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _openLogin());
      }
    });
    final auth = ref.watch(authStateProvider);
    if (auth.status != AuthStatus.authenticated || auth.user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_pushStarted) {
      // Once signed in: register this phone for push (a no-op when Firebase is not configured).
      _pushStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(pushControllerProvider.notifier).start();
      });
    }
    final l10n = AppLocalizations.of(context)!;
    final handlesBack =
        _index != 0 || _scheduleSection == ScheduleSection.attendance;
    return PopScope<Object?>(
      canPop: !handlesBack,
      onPopInvokedWithResult: _handleBack,
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            StudentDashboardScreen(openSchedule: _openSchedule),
            ScheduleScreen(
              section: _scheduleSection,
              onSectionChanged: (section) =>
                  setState(() => _scheduleSection = section),
            ),
            StudentProfileScreen(onLoggedOut: _openLogin),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          key: const Key('student-navigation-bar'),
          selectedIndex: _index,
          onDestinationSelected: _selectTab,
          destinations: [
            NavigationDestination(
              key: const Key('student-tab-home'),
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l10n.studentHomeTab,
            ),
            NavigationDestination(
              key: const Key('student-tab-schedule'),
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: const Icon(Icons.calendar_month),
              label: l10n.scheduleTitle,
            ),
            NavigationDestination(
              key: const Key('student-tab-profile'),
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: l10n.studentProfile,
            ),
          ],
        ),
      ),
    );
  }
}
