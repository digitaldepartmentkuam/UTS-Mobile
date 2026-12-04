import 'package:flutter_application_1/core/constants/app_colors.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/student/home/presentation/student_dashboard_screen.dart';
import 'package:flutter_application_1/features/student/profile/presentation/student_profile_screen.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/schedule_screen.dart';
import 'package:flutter_application_1/features/student/shell/presentation/floating_glass_dock.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/curriculum_screen.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../academic_calendar/presentation/academic_calendar_screen.dart';

class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key});
  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  final GlobalKey<NavigatorState> _moduleNavigatorKey =
      GlobalKey<NavigatorState>();
  final ValueNotifier<int> _moduleVersion = ValueNotifier<int>(0);

  void _refreshModule() => _moduleVersion.value++;

  @override
  void dispose() {
    _dockRevealTimer?.cancel();
    _moduleVersion.dispose();
    super.dispose();
  }

  int _index = 0;
  final Set<int> _visitedTabs = <int>{0};
  ScheduleSection _scheduleSection = ScheduleSection.lessons;
  bool _redirecting = false;
  bool _dockVisible = true;
  bool _calendarOpen = false;
  double _lastScrollPixels = 0;
  Timer? _dockRevealTimer;

  void _showDock() {
    _dockRevealTimer?.cancel();
    if (!_dockVisible && mounted) {
      setState(() => _dockVisible = true);
    }
  }

  void _scheduleDockReveal() {
    _dockRevealTimer?.cancel();
    _dockRevealTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || _dockVisible) return;
      setState(() => _dockVisible = true);
    });
  }

  void _openSchedule(ScheduleSection section) {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _scheduleSection = section;
      _index = 1;
      _visitedTabs.add(1);
      _dockVisible = true;
    });
    _refreshModule();
  }

  void _openSyllabus() {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _index = 3;
      _visitedTabs.add(3);
      _dockVisible = true;
    });
    _refreshModule();
  }

  void _openCurriculum() {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _index = 4;
      _visitedTabs.add(4);
      _dockVisible = true;
    });
    _refreshModule();
  }

  void _selectTab(int index) {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _index = index;
      _visitedTabs.add(index);
      _dockVisible = true;
    });
    _refreshModule();
  }

  bool _onScroll(ScrollNotification notification) {
    if (_calendarOpen) return false;
    if (_index == 0 && !_calendarOpen) {
      _showDock();
      return false;
    }
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification.metrics.maxScrollExtent <= 0) {
      _showDock();
      return false;
    }
    if (notification is ScrollStartNotification) {
      _lastScrollPixels = notification.metrics.pixels;
    } else if (notification is ScrollUpdateNotification) {
      final delta = notification.metrics.pixels - _lastScrollPixels;
      _lastScrollPixels = notification.metrics.pixels;
      final atTop = notification.metrics.pixels <= 8;
      final visible = atTop
          ? true
          : delta < -2
          ? true
          : delta > 2
          ? false
          : _dockVisible;
      if (visible != _dockVisible) {
        setState(() => _dockVisible = visible);
      }
      if (visible) {
        _dockRevealTimer?.cancel();
      } else {
        _scheduleDockReveal();
      }
    } else if (notification is ScrollEndNotification && !_dockVisible) {
      _scheduleDockReveal();
    }
    return false;
  }

  void _handleBack(bool didPop, Object? result) {
    if (didPop) return;
    final navigator = _moduleNavigatorKey.currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
      return;
    }
    if (_index == 1 && _scheduleSection == ScheduleSection.attendance) {
      setState(() => _scheduleSection = ScheduleSection.lessons);
      _refreshModule();
    } else if (_index != 0) {
      setState(() {
        _index = 0;
        _dockVisible = true;
      });
      _refreshModule();
    }
  }

  Future<void> _openAcademicCalendar() async {
    final navigator = _moduleNavigatorKey.currentState;
    if (navigator == null || _calendarOpen) return;
    _dockRevealTimer?.cancel();
    setState(() {
      _calendarOpen = true;
      _dockVisible = true;
    });
    await navigator.push<void>(
      MaterialPageRoute(builder: (_) => const AcademicCalendarScreen()),
    );
    if (mounted) {
      setState(() {
        _calendarOpen = false;
        _dockVisible = true;
      });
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
    final l10n = context.l10n;
    final handlesBack =
        _calendarOpen ||
        _index != 0 ||
        _scheduleSection == ScheduleSection.attendance;
    return PopScope<Object?>(
      canPop: !handlesBack,
      onPopInvokedWithResult: _handleBack,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final bottomInset = MediaQuery.paddingOf(context).bottom;
            return Stack(
              children: [
                Positioned.fill(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: Navigator(
                      key: _moduleNavigatorKey,
                      onGenerateRoute: (_) => MaterialPageRoute<void>(
                        builder: (_) => ValueListenableBuilder<int>(
                          valueListenable: _moduleVersion,
                          builder: (context, _, child) => IndexedStack(
                            index: _index,
                            children: [
                              StudentDashboardScreen(
                                openSchedule: _openSchedule,
                                openSyllabus: _openSyllabus,
                                openCurriculum: _openCurriculum,
                                openAcademicCalendar: _openAcademicCalendar,
                              ),
                              if (_visitedTabs.contains(1))
                                ScheduleScreen(
                                  section: _scheduleSection,
                                  onSectionChanged: (section) {
                                    setState(() => _scheduleSection = section);
                                    _refreshModule();
                                  },
                                )
                              else
                                const SizedBox.shrink(),
                              if (_visitedTabs.contains(2))
                                StudentProfileScreen(onLoggedOut: _openLogin)
                              else
                                const SizedBox.shrink(),
                              if (_visitedTabs.contains(3))
                                const SyllabusScreen()
                              else
                                const SizedBox.shrink(),
                              if (_visitedTabs.contains(4))
                                const CurriculumScreen()
                              else
                                const SizedBox.shrink(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!_calendarOpen)
                  Positioned(
                    bottom: bottomInset + 10,
                    left: 24,
                    right: 24,
                    child: IgnorePointer(
                      ignoring: !_dockVisible,
                      child: AnimatedSlide(
                        offset: _dockVisible
                            ? Offset.zero
                            : const Offset(0, 1.5),
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: _dockVisible ? 1 : 0,
                          duration: const Duration(milliseconds: 180),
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
                                selectedIndex: _index > 2 ? 0 : _index,
                                onSelected: _selectTab,
                              ),
                            ),
                          ),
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
