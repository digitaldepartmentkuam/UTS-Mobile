import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/global_settings_overlay.dart';
import '../../../auth/application/auth_controller.dart';
import '../../home/presentation/student_dashboard_screen.dart';
import '../../profile/presentation/student_profile_screen.dart';
import '../../schedule/presentation/schedule_screen.dart';

class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key});
  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  int _index = 0;
  bool _redirecting = false;

  @override
  void initState() {
    super.initState();
    studentShellActive.value = true;
  }

  @override
  void dispose() {
    studentShellActive.value = false;
    super.dispose();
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
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          StudentDashboardScreen(
            openSchedule: () => setState(() => _index = 1),
          ),
          const ScheduleScreen(),
          StudentProfileScreen(onLoggedOut: _openLogin),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('student-navigation-bar'),
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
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
    );
  }
}
