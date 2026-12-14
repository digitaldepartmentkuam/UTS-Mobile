import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../notifications/domain/notification_link.dart';
import '../../../support/application/support_providers.dart';
import '../../../support/presentation/support_hub_screen.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../auth/presentation/login_screen.dart';
import '../../../notifications/application/push_controller.dart';
import '../../../notifications/presentation/notifications_screen.dart';
import '../../../notifications/presentation/incoming_push_banner.dart';
import '../../application/presentation/application_status_screen.dart';
import '../../contacts/presentation/contacts_screen.dart';
import '../../documents/presentation/documents_screen.dart';
import '../../faq/presentation/faq_screen.dart';
import 'activation_screen.dart';
import 'applicant_profile_content.dart';
import '../application/applicant_self_provider.dart';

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
  int _index = 0;
  bool _redirecting = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(pushControllerProvider.notifier).start());
      if (ref.read(notificationNavigationProvider) != null) {
        _handleNotificationTarget(ref.read(notificationNavigationProvider)!);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tab.dispose();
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
              _tile(
                l.contactsTitle,
                Icons.support_agent_outlined,
                () => _open(const ContactsScreen()),
              ),
              _tile(
                l.applicationDocumentsTitle,
                Icons.article_outlined,
                () => _open(const DocumentsScreen()),
              ),
              _tile(
                lifecycleText(
                  context,
                  'Вопросы о поступлении',
                  'Оқуға түсу туралы сұрақтар',
                  'Admission questions',
                ),
                Icons.help_outline,
                () => _open(const FaqScreen()),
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
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              (_) => false,
            );
          }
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
              child: Navigator(
                key: _navigator,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (context) => ValueListenableBuilder<int>(
                    valueListenable: _tab,
                    builder: (context, tab, _) => Scaffold(
                      appBar: UniversalAppBar(title: Text(titles[tab])),
                      body: _body(context, tab),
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
                  onSelected: (index) {
                    _navigator.currentState?.popUntil((route) => route.isFirst);
                    setState(() => _index = index);
                    _tab.value = index;
                  },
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
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm();
    return Scaffold(
      appBar: UniversalAppBar(title: Text(application.number)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          FloatingGlassDock.clearance(context),
        ),
        children: [
          StudentGlassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    application.programmeName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(admissionStatusLabel(l, application.status)),
                  Text(application.academicYear),
                  const SizedBox(height: 12),
                  Text(
                    '${l.applicationCreatedAt}: ${date.format(application.submittedAt.toLocal())}',
                  ),
                  Text(
                    '${l.admissionUpdated}: ${date.format(application.updatedAt.toLocal())}',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
