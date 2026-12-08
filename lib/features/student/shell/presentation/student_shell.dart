import 'package:flutter_application_1/core/constants/app_colors.dart';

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

import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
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
    _moduleVersion.dispose();
    super.dispose();
  }

  int _index = 0;
  final Set<int> _visitedTabs = <int>{0};
  ScheduleSection _scheduleSection = ScheduleSection.lessons;
  bool _redirecting = false;
  bool _calendarOpen = false;

  void _openSchedule(ScheduleSection section) {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _scheduleSection = section;
      _index = 1;
      _visitedTabs.add(1);
    });
    _refreshModule();
  }

  void _openSyllabus() {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _index = 3;
      _visitedTabs.add(3);
    });
    _refreshModule();
  }

  void _openCurriculum() {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _index = 5;
      _visitedTabs.add(5);
    });
    _refreshModule();
  }

  void _selectTab(int index) {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _index = index;
      _visitedTabs.add(index);
    });
    _refreshModule();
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
      setState(() => _index = 0);
      _refreshModule();
    }
  }

  Future<void> _openAcademicCalendar() async {
    final navigator = _moduleNavigatorKey.currentState;
    if (navigator == null || _calendarOpen) return;
    setState(() {
      _calendarOpen = true;
    });
    await navigator.push<void>(
      MaterialPageRoute(builder: (_) => const AcademicCalendarScreen()),
    );
    if (mounted) setState(() => _calendarOpen = false);
  }

  String _moreLabel(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'kk' => 'Оқу',
        'en' => 'Studies',
        _ => 'Учёба',
      };

  Widget _moreModules(BuildContext context) {
    final l = context.l10n;
    final modules = <(String, IconData, VoidCallback)>[
      (
        l.scheduleTitle,
        Icons.calendar_month_outlined,
        () => _openSchedule(ScheduleSection.lessons),
      ),
      (
        l.studentMyAttendance,
        Icons.fact_check_outlined,
        () => _openSchedule(ScheduleSection.attendance),
      ),
      (l.studentUiSyllabusModule, Icons.menu_book_outlined, _openSyllabus),
      (l.studentUiCurriculum, Icons.account_tree_outlined, _openCurriculum),
      (l.acTitle, Icons.date_range_outlined, _openAcademicCalendar),
    ];
    return Scaffold(
      appBar: UniversalAppBar(
        title: Text(_moreLabel(context)),
        onBack: () => _selectTab(0),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          StudentGlassCard(
            child: ListTile(
              leading: const Icon(Icons.home_outlined, color: AppColors.primary),
              title: Text(
                l.studentHomeTab,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _selectTab(0),
            ),
          ),
          const SizedBox(height: 16),
          StudentGlassCard(
            child: Column(
              children: [
                for (final module in modules)
                  ListTile(
                    leading: Icon(module.$2),
                    title: Text(module.$1),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: module.$3,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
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
                                onBack: () => _handleBack(false, null),
                                onSectionChanged: (section) {
                                  setState(() => _scheduleSection = section);
                                  _refreshModule();
                                },
                              )
                            else
                              const SizedBox.shrink(),
                            if (_visitedTabs.contains(2))
                              StudentProfileScreen(
                                onLoggedOut: _openLogin,
                                onBack: () => _selectTab(0),
                              )
                            else
                              const SizedBox.shrink(),
                            if (_visitedTabs.contains(3))
                              SyllabusScreen(onBack: () => _selectTab(0))
                            else
                              const SizedBox.shrink(),
                            _moreModules(context),
                            if (_visitedTabs.contains(5))
                              CurriculumScreen(onBack: () => _selectTab(0))
                            else
                              const SizedBox.shrink(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Stays above every student tab and nested module. Scrolling must not hide it.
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
                        tabs: [
                          GlassDockTab(
                            label: l10n.studentHomeTab,
                            semanticsKey: const Key('student-tab-home'),
                            icon: (color, stroke) => StudentDockIcon(
                              index: 0,
                              color: color,
                              stroke: stroke,
                            ),
                          ),
                          GlassDockTab(
                            label: _moreLabel(context),
                            semanticsKey: const Key('student-tab-more'),
                            icon: (color, _) =>
                                Icon(Icons.school_outlined, color: color),
                          ),
                          GlassDockTab(
                            label: l10n.studentProfile,
                            semanticsKey: const Key('student-tab-profile'),
                            icon: (color, _) =>
                                Icon(Icons.person_outline, color: color),
                          ),
                        ],
                        selectedIndex: _index == 0
                            ? 0
                            : _index == 2
                            ? 2
                            : 1,
                        onSelected: (tab) => _selectTab([0, 4, 2][tab]),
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
