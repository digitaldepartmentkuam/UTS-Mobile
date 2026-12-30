import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../notifications/domain/notification_link.dart';
import '../../../support/application/support_providers.dart';
import '../../../support/presentation/support_hub_screen.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/nested_navigator_transition_scope.dart';
import '../../../../shared/widgets/swipe_tab_stack.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../auth/presentation/login_route_scope.dart';
import '../../../notifications/application/push_controller.dart';
import '../../../notifications/presentation/notifications_screen.dart';
import '../../../notifications/presentation/incoming_push_banner.dart';
import '../../application/presentation/application_status_screen.dart';
import '../../documents/presentation/documents_screen.dart';
import 'applicant_profile_content.dart';
import '../application/applicant_self_provider.dart';
import '../../calendar/presentation/admission_calendar_screen.dart';
import '../../../../core/constants/app_colors.dart';

import 'package:intl/intl.dart';

/// Only mounts APIs available to Applicant. Student providers stay unobserved.
class AuthenticatedApplicantShell extends ConsumerStatefulWidget {
  const AuthenticatedApplicantShell({super.key});
  @override
  ConsumerState<AuthenticatedApplicantShell> createState() =>
      _ApplicantShellState();
}

class _ApplicantShellState extends ConsumerState<AuthenticatedApplicantShell>
    with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  final _tab = ValueNotifier(0);
  final _swipe = ValueNotifier<double?>(null);

  /// Tabs that have been on the screen: the others load nothing yet.
  final _visited = ValueNotifier(const {0});
  int _index = 0;
  bool _redirecting = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final sessions = ref.read(sessionCoordinatorProvider);
    final generation = sessions.generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !sessions.isCurrent(generation)) return;
      unawaited(
        ref.read(pushControllerProvider.notifier).start(isApplicant: true),
      );
      if (ref.read(notificationNavigationProvider) != null) {
        _handleNotificationTarget(ref.read(notificationNavigationProvider)!);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tab.dispose();
    _swipe.dispose();
    _visited.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(authStateProvider.notifier).refreshCurrentUser());
      _refresh();
      unawaited(ref.read(pushControllerProvider.notifier).refreshPermission());
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(applicantSelfProvider);
      await ref.read(applicantSelfProvider.future);
    } catch (_) {
      /* Retain last confirmed data; manual refresh remains available. */
    }
  }

  void _peekTab(int index) => _visited.value = {..._visited.value, index};

  void _selectTab(int index) {
    _navigator.currentState?.popUntil((route) => route.isFirst);
    _peekTab(index);
    setState(() => _index = index);
    _tab.value = index;
  }

  void _open(Widget screen) => _navigator.currentState?.push(
    MaterialPageRoute<void>(builder: (_) => screen),
  );
  bool _checkingTarget = false;
  Future<void> _handleNotificationTarget(NotificationTarget target) async {
    if (_checkingTarget) return;
    _checkingTarget = true;
    ref.read(notificationNavigationProvider.notifier).clear();
    final sessions = ref.read(sessionCoordinatorProvider);
    final generation = sessions.generation;
    try {
      final user = await ref
          .read(authStateProvider.notifier)
          .refreshCurrentUser();
      if (!mounted ||
          !sessions.isCurrent(generation) ||
          user?.isApplicant != true) {
        return;
      }
      final navigator = _navigator.currentState;
      if (navigator == null) return;
      final support = target is SupportTarget;
      final name = support ? kSupportRouteName : kNotificationsRouteName;
      var alreadyOpen = false;
      navigator.popUntil((route) {
        if (route.settings.name == name) {
          alreadyOpen = true;
          return true;
        }
        return route.isFirst;
      });
      if (!alreadyOpen) {
        navigator.push(support ? supportRoute() : notificationsRoute());
      }
    } finally {
      _checkingTarget = false;
    }
  }

  Widget _tile(
    String title,
    IconData icon,
    VoidCallback action, {
    String? subtitle,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Builder(
      builder: (context) => StudentGlassCard(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerHigh
                  .withValues(alpha: .62)
            : null,
        child: ListTile(
          leading: Icon(icon),
          title: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          subtitle: subtitle == null
              ? null
              : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right),
          onTap: action,
        ),
      ),
    ),
  );

  Widget _body(BuildContext context, int tab) => Consumer(
    builder: (context, ref, _) {
      final l = context.l10n;
      if (tab == 2) return const ApplicantProfileContent();
      final user = ref.watch(authStateProvider).user;
      final applications = ref.watch(applicantSelfProvider);
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            FloatingGlassDock.clearance(context),
          ),
          children: [
            if (tab == 0) ...[
              Text(
                user?.displayName ?? '',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
            ],
            if (tab < 2) ...[
              if (applications.isLoading) const LinearProgressIndicator(),
              if (applications.hasError) ...[
                Text(l.admissionUnavailable),
                TextButton(onPressed: _refresh, child: Text(l.retry)),
              ],
              for (final entry
                  in applications.asData?.value.take(
                        tab == 0 ? 1 : applications.requireValue.length,
                      ) ??
                      <ApplicantSelfApplication>[])
                _tile(
                  entry.programmeName,
                  Icons.assignment_outlined,
                  () => _open(_ApplicantApplicationDetails(entry)),
                  subtitle:
                      '${entry.number} · ${admissionStatusLabel(l, entry.status)}',
                ),
              if (applications.asData?.value.isEmpty == true)
                Text(l.admissionApplicationsHistoryEmpty),
            ],
            if (tab == 0) ...[
              const SizedBox(height: 12),
              _tile(
                l.calendarTitle,
                Icons.calendar_month_outlined,
                () => _open(const AdmissionCalendarScreen()),
                subtitle: l.calendarSubtitle,
              ),
              _tile(
                l.applicationDocumentsTitle,
                Icons.article_outlined,
                () => _open(const DocumentsScreen()),
              ),
              _tile(
                l.supportTitle,
                Icons.support_agent_outlined,
                () => _open(const SupportHubScreen()),
                subtitle: l.supportHubChatSubtitle,
              ),
            ],
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    ref.listen(notificationNavigationProvider, (_, next) {
      if (next != null) _handleNotificationTarget(next);
    });
    ref.listen(incomingPushProvider, (_, next) {
      if (next == null) return;
      ref.read(incomingPushProvider.notifier).clear();
      ref.invalidate(applicantSelfProvider);
      ref.invalidate(supportStateProvider);
      showIncomingPushBanner(
        context,
        next,
        () => _handleNotificationTarget(
          resolveNotificationLink(
            next.link,
            trustedHost: Uri.parse(AppConfig.apiBaseUrl).host,
          ),
        ),
      );
    });
    if (auth.status != AuthStatus.authenticated ||
        auth.user?.isApplicant != true) {
      if (!_redirecting) {
        _redirecting = true;
        final sessions = ref.read(sessionCoordinatorProvider);
        final generation = sessions.generation;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final current = ref.read(authStateProvider);
          if (current.status == AuthStatus.authenticated &&
              current.user?.isApplicant == true) {
            _redirecting = false;
            return;
          }
          if (!sessions.isCurrent(generation)) {
            setState(() => _redirecting = false);
            return;
          }
          Navigator.of(
            context,
            rootNavigator: true,
          ).pushAndRemoveUntil(LoginRouteScope.routeOf(context), (_) => false);
        });
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final l = context.l10n;
    final titles = [
      l.studentHomeTab,
      l.applicantApplicationsTab,
      l.studentProfile,
    ];
    return Scaffold(
      body: Stack(
        children: [
          FloatingGlassDock.positionedContent(
            child: NavigatorPopHandler<Object?>(
              onPopWithResult: (_) => _navigator.currentState?.pop(),
              child: NestedNavigatorTransitionScope(
                swipeBack: true,
                child: Navigator(
                  key: _navigator,
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (context) => ListenableBuilder(
                      listenable: Listenable.merge([_tab, _visited]),
                      builder: (context, _) {
                        final l = context.l10n;
                        final titles = [
                          l.studentHomeTab,
                          l.applicantApplicationsTab,
                          l.studentProfile,
                        ];
                        return Scaffold(
                          appBar: UniversalAppBar(
                            title: SwipeTabTitle(
                              titles: titles,
                              index: _tab.value,
                              swipe: _swipe,
                            ),
                          ),
                          body: SwipeTabStack(
                            index: _tab.value,
                            tabs: const [0, 1, 2],
                            swipe: _swipe,
                            onPeek: _peekTab,
                            onChanged: _selectTab,
                            children: [
                              for (var tab = 0; tab < titles.length; tab++)
                                if (_visited.value.contains(tab))
                                  _body(context, tab)
                                else
                                  const SizedBox.shrink(),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: FloatingGlassDock.bottomOffset(context),
            left: 24,
            right: 24,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: FloatingGlassDock(
                  selectedIndex: _index,
                  swipe: _swipe,
                  onSelected: _selectTab,
                  tabs: [
                    for (var i = 0; i < 3; i++)
                      GlassDockTab(
                        label: titles[i],
                        semanticsKey: ValueKey('applicant-tab-$i'),
                        icon: (color, _) => Icon(
                          [
                            Icons.home_outlined,
                            Icons.assignment_outlined,
                            Icons.person_outline,
                          ][i],
                          color: color,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicantApplicationDetails extends StatelessWidget {
  const _ApplicantApplicationDetails(this.application);

  final ApplicantSelfApplication application;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm();

    final status = admissionStatusLabel(l, application.status);
    final accepted = application.status.toLowerCase() == 'accepted';

    final statusColor = accepted ? AppColors.success : colors.primary;

    final statusBackground = accepted
        ? AppColors.successContainer
        : AppColors.primaryContainer;

    return Scaffold(
      backgroundColor: dark ? colors.surface : AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l.applicantApplicationsTab),
        showNotifications: false,
        showSupport: false,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          FloatingGlassDock.clearance(context, spacing: 24),
        ),
        children: [
          _card(
            context,
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    accepted
                        ? Icons.check_circle_outline_rounded
                        : Icons.assignment_outlined,
                    color: statusColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: dark ? colors.onSurface : statusColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${l.admissionUpdated}: '
                        '${date.format(application.updatedAt.toLocal())}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          _card(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.school_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        application.programmeName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _divider(context),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        application.academicYear,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          _card(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      color: colors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SelectableText(
                        application.number,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .copyButtonLabel,
                      icon: const Icon(Icons.copy_outlined, size: 20),
                      onPressed: () => Clipboard.setData(
                        ClipboardData(text: application.number),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                _divider(context),
                const SizedBox(height: 16),

                _detailRow(
                  context,
                  icon: Icons.event_outlined,
                  label: l.applicationCreatedAt,
                  value: date.format(application.submittedAt.toLocal()),
                ),

                const SizedBox(height: 16),
                _divider(context),
                const SizedBox(height: 16),

                _detailRow(
                  context,
                  icon: Icons.update_rounded,
                  label: l.admissionUpdated,
                  value: date.format(application.updatedAt.toLocal()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Widget child) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    return StudentGlassCard(
      color: dark ? theme.colorScheme.surfaceContainerHigh : null,
      borderColor: dark ? theme.colorScheme.outlineVariant : null,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _divider(BuildContext context) {
    final theme = Theme.of(context);

    return Divider(
      height: 1,
      color: theme.brightness == Brightness.dark
          ? theme.colorScheme.outlineVariant
          : AppColors.divider,
    );
  }

  Widget _detailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
