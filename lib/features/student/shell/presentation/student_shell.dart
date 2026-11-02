import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_controller.dart';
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

  @override
  Widget build(BuildContext context) {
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
