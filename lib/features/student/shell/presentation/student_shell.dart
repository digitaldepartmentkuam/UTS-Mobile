import 'dart:async';

import 'package:flutter_application_1/core/constants/app_colors.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/notifications/application/push_controller.dart';
import 'package:flutter_application_1/features/notifications/domain/notification_link.dart';
import 'package:flutter_application_1/features/notifications/domain/push_gateway.dart';
import 'package:flutter_application_1/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_summary_screen.dart';
import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/presentation/student_dormitory_screen.dart';
import 'package:flutter_application_1/features/student/home/presentation/student_dashboard_screen.dart';
import 'package:flutter_application_1/features/student/profile/presentation/student_profile_screen.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/schedule_screen.dart';
import 'package:flutter_application_1/features/student/shell/presentation/floating_glass_dock.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/shared/widgets/swipe_tab_stack.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/curriculum_screen.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_screen.dart';
import 'package:flutter_application_1/features/student/teacher_rating/presentation/teacher_rating_screen.dart';
import 'package:flutter_application_1/features/support/application/support_providers.dart';
import 'package:flutter_application_1/features/support/presentation/support_hub_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/app_exit_scope.dart';
import '../../../../shared/widgets/fold_groups.dart';
import '../../../../shared/widgets/nested_navigator_transition_scope.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../../../core/providers/api_providers.dart';
import '../../academic_calendar/presentation/academic_calendar_screen.dart';
import '../../attestation/presentation/attestation_screen.dart';
import '../../documents/application/documents_providers.dart';
import '../../documents/presentation/documents_screen.dart';
import '../../attendance/application/attendance_action_controller.dart';
import '../../attendance/application/attendance_summary_provider.dart';
import '../../profile/presentation/profile_preview_privacy.dart';
import '../../remote_courses/presentation/remote_courses_screen.dart';

class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key});
  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  final GlobalKey<NavigatorState> _moduleNavigatorKey =
      GlobalKey<NavigatorState>();
  final ValueNotifier<int> _moduleVersion = ValueNotifier<int>(0);
  final _swipe = ValueNotifier<double?>(null);
  final _outsideProfile = _OutsideProfileRoutes();
  late final StreamSubscription<int> _sessionChanges;

  void _refreshModule() {
    _moduleVersion.value++;
    if (_index == 6) ref.invalidate(myAttendanceSummaryProvider);
    if (_index == 6) {
      ref.read(confirmedAttendanceProvider.notifier).refreshRecent();
    }
  }

  @override
  void initState() {
    super.initState();
    _sessionChanges = ref.read(sessionCoordinatorProvider).generations.listen((
      _,
    ) {
      if (!_remoteCoursesOpen) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _remoteCoursesOpen) {
          _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
        }
      });
    });
    // While the app lock is closed this shell does not exist, so a push tapped meanwhile
    // left its target in the provider with nobody listening: act on it once we are built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = ref.read(notificationNavigationProvider);
      if (pending != null) _handleNotificationTarget(pending);
    });
  }

  @override
  void dispose() {
    unawaited(_sessionChanges.cancel());
    _moduleVersion.dispose();
    _swipe.dispose();
    _outsideProfile.dispose();
    super.dispose();
  }

  static const _tabs = [0, 4, 2];
  int _index = 0;

  /// The tab the open section came from, and where Back returns.
  int _sectionTab = 0;

  /// On the screen beside [_index] while the tabs slide: the one left and the one a swipe
  /// has begun to show.
  int? _leaving;
  int? _peeked;
  final Set<int> _visitedTabs = <int>{0};
  bool _redirecting = false;
  bool _pushStarted = false;
  bool _calendarOpen = false;
  bool _remoteCoursesOpen = false;
  bool _moduleHandlesBack = false;

  void _show(int index) {
    if (index != _index) _leaving = _index;
    if (_tabs.contains(_index) && !_tabs.contains(index)) _sectionTab = _index;
    _index = index;
    _visitedTabs.add(index);
  }

  void _peekTab(int index) {
    setState(() {
      _peeked = index;
      _visitedTabs.add(index);
    });
    _moduleVersion.value++;
  }

  void _tabsSettled() {
    if (_leaving == null && _peeked == null) return;
    setState(() => _leaving = _peeked = null);
  }

  void _openSchedule(ScheduleSection section) {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    final index = section == ScheduleSection.attendance ? 6 : 1;
    setState(() {
      _show(index);
    });
    _refreshModule();
  }

  void _openSyllabus() {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _show(3);
    });
    _refreshModule();
  }

  void _openCurriculum() {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _show(5);
    });
    _refreshModule();
  }

  void _selectTab(int index) {
    _moduleNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _show(index);
    });
    _refreshModule();
  }

  Future<void> _handleBack(bool didPop, Object? _) async {
    if (didPop) return;
    final handled = await _moduleNavigatorKey.currentState?.maybePop<void>();
    if (handled != true && mounted && _index != 0) {
      setState(() => _show(_tabs.contains(_index) ? 0 : _sectionTab));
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

  void _openAttestation() {
    _moduleNavigatorKey.currentState?.push<void>(
      MaterialPageRoute(builder: (_) => const AttestationScreen()),
    );
  }

  void _openDocuments() {
    _moduleNavigatorKey.currentState?.push<void>(
      MaterialPageRoute(builder: (_) => const DocumentsScreen()),
    );
  }

  void _openTeacherRating() {
    _moduleNavigatorKey.currentState?.push<void>(
      MaterialPageRoute(builder: (_) => const TeacherRatingScreen()),
    );
  }

  void _openDormitory() {
    _moduleNavigatorKey.currentState?.push<void>(
      MaterialPageRoute(builder: (_) => const StudentDormitoryScreen()),
    );
  }

  Future<void> _openRemoteCourses() async {
    final navigator = _moduleNavigatorKey.currentState;
    if (navigator == null || _remoteCoursesOpen) return;
    setState(() => _remoteCoursesOpen = true);
    try {
      await navigator.push<void>(
        MaterialPageRoute(builder: (_) => const RemoteCoursesScreen()),
      );
    } finally {
      if (mounted) setState(() => _remoteCoursesOpen = false);
    }
  }

  String _moreLabel(BuildContext context) => context.l10n.studentUiStudies;

  PreferredSizeWidget _tabHeader(BuildContext context, int tab) =>
      UniversalAppBar(
        title: Text(switch (tab) {
          0 => context.l10n.studentHomeTab,
          2 => context.l10n.studentProfile,
          _ => _moreLabel(context),
        }),
        fadeBack: true,
        onBack: tab == 0 ? null : () => _selectTab(0),
      );

  Widget _moreModules(BuildContext context) {
    final l = context.l10n;
    final groups = <(String, IconData, List<(String, IconData, VoidCallback)>)>[
      (
        l.studyGroupClasses,
        Icons.today_outlined,
        [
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
          (l.gradesTitle, Icons.grading_outlined, _openAttestation),
        ],
      ),
      (
        l.studyGroupMaterials,
        Icons.auto_stories_outlined,
        [
          (l.studentUiSyllabusModule, Icons.menu_book_outlined, _openSyllabus),
          (l.remoteCourses, Icons.school_outlined, _openRemoteCourses),
          (l.studentUiCurriculum, Icons.account_tree_outlined, _openCurriculum),
          (l.acTitle, Icons.date_range_outlined, _openAcademicCalendar),
        ],
      ),
      (
        l.studyGroupServices,
        Icons.widgets_outlined,
        [
          (l.documentsTitle, Icons.description_outlined, _openDocuments),
          (l.dormitoryTitle, Icons.apartment_outlined, _openDormitory),
          (l.teacherRatingTitle, Icons.star_border, _openTeacherRating),
        ],
      ),
    ];
    return Scaffold(
      appBar: UniversalAppBar(
        title: Text(_moreLabel(context)),
        onBack: () => _selectTab(0),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          FloatingGlassDock.clearance(context),
        ),
        child: FoldGroups(
          groups: [
            for (final (index, (heading, groupIcon, modules)) in groups.indexed)
              FoldGroup(
                id: 'study-$index',
                title: heading,
                icon: groupIcon,
                color: AppColors.primary,
                dividerIndent: 58,
                // Ждущие документы видны и у свёрнутой группы.
                collapsedBadge:
                    modules.any((module) => module.$1 == l.documentsTitle)
                    ? const _DocumentsCount()
                    : null,
                children: [
                  for (final (title, icon, open) in modules)
                    ListTile(
                      visualDensity: const VisualDensity(vertical: -2),
                      contentPadding: const EdgeInsets.fromLTRB(18, 4, 14, 4),
                      leading: Icon(icon),
                      title: Text(title),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (title == l.documentsTitle)
                            const _DocumentsCount(),
                          const SizedBox(width: 6),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: open,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _openLogin() {
    if (_redirecting || !mounted) return;
    _redirecting = true;
    Navigator.of(context)
        .pushNamedAndRemoveUntil('/student-login', (_) => false);
  }

  /// Executes a navigation request coming from a push tap or a notification.
  /// Only navigates: nothing from the push is trusted as data. Screens live in the
  /// shell's module navigator, so the dock and the back handling keep working.
  void _handleNotificationTarget(NotificationTarget target) {
    ref.read(notificationNavigationProvider.notifier).clear();
    if (!mounted) return;
    final module = _moduleNavigatorKey.currentState;
    switch (target) {
      case ScheduleTarget():
        module?.popUntil((route) => route.isFirst);
        _openSchedule(ScheduleSection.lessons);
      case InboxTarget():
        if (module == null) return;
        var alreadyOpen = false;
        module.popUntil((route) {
          if (route.settings.name == kNotificationsRouteName) {
            alreadyOpen = true;
            return true;
          }
          return route.isFirst;
        });
        if (!alreadyOpen) module.push(notificationsRoute());
      case SupportTarget():
        if (module == null) return;
        var alreadyOpen = false;
        module.popUntil((route) {
          if (route.settings.name == kSupportRouteName) {
            alreadyOpen = true;
            return true;
          }
          return route.isFirst;
        });
        if (!alreadyOpen) module.push(supportRoute());
      case DormitoryTarget():
        if (module == null) return;
        // The page keeps what it loaded before; the notice says it has changed.
        ref.invalidate(myHousingProvider);
        module.popUntil((route) => route.isFirst);
        _openDormitory();
      case ExternalTarget(:final uri):
        launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// A push that arrives while the app is open: a banner with «Открыть».
  void _showIncomingPush(PushMessage message) {
    ref.read(incomingPushProvider.notifier).clear();
    if (!mounted) return;
    final l10n = context.l10n;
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
      if (next == null) return;
      // A reply from support may be what arrived: the badge on its button asks again.
      ref.invalidate(supportStateProvider);
      // «Документ ждёт вашей подписи» меняет число на плитке и сами списки.
      ref
        ..invalidate(documentsSummaryProvider)
        ..invalidate(documentSectionProvider)
        ..invalidate(documentProvider);
      // The dormitory page may be open right now: it asks again too.
      final target = resolveNotificationLink(
        next.link,
        trustedHost: Uri.parse(AppConfig.apiBaseUrl).host,
      );
      if (target is DormitoryTarget) ref.invalidate(myHousingProvider);
      _showIncomingPush(next);
    });
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated ||
          next.status == AuthStatus.error) {
        final sessions = ref.read(sessionCoordinatorProvider);
        final generation = sessions.generation;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !sessions.isCurrent(generation)) return;
          final status = ref.read(authStateProvider).status;
          if (status == AuthStatus.unauthenticated ||
              status == AuthStatus.error) {
            _openLogin();
          }
        });
      }
    });
    final auth = ref.watch(authStateProvider);
    if (auth.status != AuthStatus.authenticated || auth.user == null) {
      return Scaffold(
        body: AppStateView.loading(
          compact: false,
          title: context.l10n.authCheckingSession,
        ),
      );
    }
    if (!_pushStarted) {
      // Once signed in: register this phone for push (a no-op when Firebase is not configured).
      _pushStarted = true;
      final sessions = ref.read(sessionCoordinatorProvider);
      final generation = sessions.generation;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && sessions.isCurrent(generation)) {
          ref.read(pushControllerProvider.notifier).start();
        }
      });
    }
    final l10n = context.l10n;
    final shell = AppExitScope(
      canPop: _index == 0 && !_moduleHandlesBack,
      onPopInvokedWithResult: _handleBack,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                FloatingGlassDock.positionedContent(
                  child: NotificationListener<NavigationNotification>(
                    onNotification: (notification) {
                      if (_moduleHandlesBack != notification.canHandlePop) {
                        setState(
                          () => _moduleHandlesBack = notification.canHandlePop,
                        );
                      }
                      return true;
                    },
                    child: NestedNavigatorTransitionScope(
                      swipeBack: true,
                      child: Navigator(
                        key: _moduleNavigatorKey,
                        observers: [_outsideProfile],
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => ValueListenableBuilder<int>(
                            valueListenable: _moduleVersion,
                            builder: (context, _, child) => SwipeTabStack(
                              index: _index,
                              tabs: _tabs,
                              sectionTab: _sectionTab,
                              takesBack: () =>
                                  ModalRoute.of(this.context)?.isCurrent ??
                                  true,
                              swipe: _swipe,
                              header: (tab) => _tabHeader(context, tab),
                              onPeek: _peekTab,
                              onChanged: _selectTab,
                              onSettled: _tabsSettled,
                              children: [
                                StudentDashboardScreen(
                                  isActive: _index == 0,
                                  openSchedule: _openSchedule,
                                  openSyllabus: _openSyllabus,
                                  openCurriculum: _openCurriculum,
                                  openAcademicCalendar: _openAcademicCalendar,
                                  openRemoteCourses: _openRemoteCourses,
                                  openTeacherRating: _openTeacherRating,
                                  openAttestation: _openAttestation,
                                  openDocuments: _openDocuments,
                                ),
                                if (_visitedTabs.contains(1))
                                  ScheduleScreen(
                                    onBack: () => _handleBack(false, null),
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
                                  SyllabusScreen(
                                    onBack: () => _selectTab(_sectionTab),
                                  )
                                else
                                  const SizedBox.shrink(),
                                _moreModules(context),
                                if (_visitedTabs.contains(5))
                                  CurriculumScreen(
                                    onBack: () => _selectTab(_sectionTab),
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (_visitedTabs.contains(6))
                                  AttendanceModuleScreen(
                                    onBack: () => _selectTab(_sectionTab),
                                  )
                                else
                                  const SizedBox.shrink(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Stays above every student tab and nested module. Scrolling must not hide it.
                Positioned(
                  bottom: FloatingGlassDock.bottomOffset(context),
                  left: 24,
                  right: 24,
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: FloatingGlassDock(
                        key: const Key('student-navigation-bar'),
                        swipe: _swipe,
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
                        onSelected: (tab) => _selectTab(_tabs[tab]),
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
    return ListenableBuilder(
      listenable: _outsideProfile,
      child: shell,
      builder: (context, child) => ProfilePreviewPrivacy(
        // Maintenance also disables the navigator's TickerMode while it is offstage.
        enabled:
            (_index == 2 || _leaving == 2 || _peeked == 2) &&
            !_outsideProfile.isOpen &&
            TickerMode.valuesOf(context).enabled,
        child: child!,
      ),
    );
  }
}

/// Сколько документов ждут подписи, а если таких нет — сколько новых услуг.
class _DocumentsCount extends ConsumerWidget {
  const _DocumentsCount();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(documentsSummaryProvider);
    final counts = summary.hasError ? null : summary.value;
    final waiting = counts?.waiting ?? 0;
    final fresh = counts?.newServices ?? 0;
    // Красное ждёт действия, новые услуги просто синие.
    if (waiting > 0) {
      return Badge.count(count: waiting, backgroundColor: AppColors.error);
    }
    return fresh > 0
        ? Badge.count(count: fresh, backgroundColor: AppColors.primary)
        : const SizedBox.shrink();
  }
}

// The inbox and support can overlay any student tab without changing its index.
class _OutsideProfileRoutes extends NavigatorObserver with ChangeNotifier {
  final _routes = <Route<dynamic>, Animation<double>?>{};
  bool _isOpen = false;

  bool get isOpen => _isOpen;

  void _update({Route<dynamic>? add, Route<dynamic>? remove}) {
    _routes.remove(remove)?.removeStatusListener(_animationChanged);
    if (add != null &&
        (add.settings.name == kNotificationsRouteName ||
            add.settings.name == kSupportRouteName)) {
      final animation = add is TransitionRoute<dynamic> ? add.animation : null;
      _routes[add] = animation;
      animation?.addStatusListener(_animationChanged);
    }
    _refresh();
  }

  void _animationChanged(AnimationStatus _) => _refresh();

  void _refresh() {
    // Keep protecting the profile while it is visible in a route transition.
    final open = _routes.values.any(
      (animation) => animation == null || animation.isCompleted,
    );
    if (open == _isOpen) return;
    _isOpen = open;
    notifyListeners();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(add: route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(remove: route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(remove: route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _update(add: newRoute, remove: oldRoute);

  @override
  void dispose() {
    for (final animation in _routes.values) {
      animation?.removeStatusListener(_animationChanged);
    }
    _routes.clear();
    super.dispose();
  }
}
