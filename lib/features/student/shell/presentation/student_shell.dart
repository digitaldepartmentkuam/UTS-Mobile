import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_controller.dart';
import '../../home/presentation/student_dashboard_screen.dart';
import '../../profile/presentation/student_profile_screen.dart';
import '../../schedule/presentation/schedule_screen.dart';
import 'floating_glass_dock.dart';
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
        backgroundColor: const Color(0xFFF4F2ED),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final mobile = constraints.maxWidth < 1024;
            final bottomInset = MediaQuery.paddingOf(context).bottom;
            return Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: mobile ? bottomInset + 96 : 0,
                    ),
                    child: IndexedStack(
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
                  ),
                ),
                if (mobile)
                  Positioned(
                    bottom: bottomInset + 10,
                    left: 24,
                    right: 24,
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: FloatingGlassDock(
                          key: const Key('student-navigation-bar'),
                          labels: [
                            l10n.studentHomeTab,
                            l10n.scheduleTitle,
                            l10n.studentProfile,
                          ],
                          selectedIndex: _index,
                          onSelected: _selectTab,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
