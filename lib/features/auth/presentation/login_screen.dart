import 'package:flutter/material.dart';

import '../../notifications/domain/notification_link.dart';
import '../../notifications/application/push_controller.dart';

import 'auth_error_localization.dart';
import '../../admissions/account/presentation/activation_screen.dart';
import '../../../shared/widgets/language_selector_button.dart';

import 'package:package_info_plus/package_info_plus.dart';

import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/app/app_navigator_observer.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/applicant_entry.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/presentation/student_home_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.restoreSession = true,
    this.onOpenApplicant,
    this.initialUsername,
    this.initialNotificationTarget,
  });
  final bool restoreSession;
  final VoidCallback? onOpenApplicant;
  final String? initialUsername;
  final NotificationTarget? initialNotificationTarget;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  late final Future<PackageInfo> _packageInfo;
  bool _obscurePassword = true;
  bool _showPasswordAfterRecovery = false;

  @override
  void initState() {
    super.initState();
    _packageInfo = PackageInfo.fromPlatform();
    _usernameController.text = widget.initialUsername ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.restoreSession &&
          ref.read(authStateProvider).status == AuthStatus.checkingSession) {
        ref.read(authStateProvider.notifier).checkSession();
      }
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final current = ref.read(authStateProvider);
    if (current.retryAt?.isAfter(DateTime.now().toUtc()) == true ||
        current.status == AuthStatus.syncingProfile) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (ref.read(authStateProvider).status == AuthStatus.loggingIn) {
      return;
    }

    final user = await ref
        .read(authStateProvider.notifier)
        .login(_usernameController.text.trim(), _passwordController.text);

    if (!mounted) return;

    _passwordController.clear();

    if (user == null) {
      if (ref.read(authStateProvider).message ==
          AuthMessage.activationRequired) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ActivationScreen()),
        );
      }
      return;
    }

    _openStudentHome();
  }

  Future<void> _retryProfileSync() async {
    final user = await ref
        .read(authStateProvider.notifier)
        .retryLoginProfileSync();
    if (mounted && user != null) _openStudentHome();
  }

  Future<void> _cancelProfileSync() async {
    await ref.read(authStateProvider.notifier).logout();
  }

  void _openStudentHome() {
    if (widget.initialNotificationTarget case final target?) {
      ref.read(notificationNavigationProvider.notifier).request(target);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: studentShellRouteName),
        builder: (_) => const StudentHomeScreen(),
      ),
    );
  }

  void _openApplicant() {
    widget.onOpenApplicant?.call();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: admissionsHomeRouteName),
        builder: (_) => const ApplicantEntry(),
      ),
    );
  }

  String _errorText(AuthMessage? message) {
    final l10n = context.l10n;

    return switch (message) {
      AuthMessage.invalidRequest => l10n.studentUiLoginInvalidRequest,
      AuthMessage.invalidCredentials => l10n.studentUiLoginInvalidCredentials,
      AuthMessage.forbidden => l10n.studentUiLoginForbidden,
      AuthMessage.routeUnavailable => l10n.studentUiLoginUnavailable,
      AuthMessage.rateLimited => l10n.studentUiLoginRateLimited,
      AuthMessage.server => l10n.studentUiLoginServer,
      AuthMessage.timeout => l10n.studentUiLoginTimeout,
      AuthMessage.connection => l10n.studentUiLoginConnection,
      AuthMessage.tls => l10n.studentUiLoginTls,
      AuthMessage.invalidResponse => l10n.studentUiLoginInvalidResponse,
      AuthMessage.storageFailure => l10n.authSessionStorageUnavailable,
      AuthMessage.unconfirmedSession => l10n.authSessionCheckUnavailable,
      AuthMessage.loginUncertain => l10n.authRecoveryRequired,
      AuthMessage.sessionExpired => l10n.profileSessionEnded,
      AuthMessage.notStudent => l10n.studentUiLoginStudentOnly,
      AuthMessage.passwordChangeRequired => l10n.authPasswordChangeRequired,
      AuthMessage.activationRequired => lifecycleText(
        context,
        'Требуется активация аккаунта',
        'Аккаунтты белсендіру қажет',
        'Account activation required',
      ),
      AuthMessage.clientInvalid => l10n.authClientInvalid,
      AuthMessage.mobileSignInUnavailable => l10n.authMobileSignInUnavailable,
      AuthMessage.recoveryRequired => l10n.authRecoveryRequired,
      AuthMessage.accountNotFound => l10n.authAccountUnavailable,
      _ => l10n.studentUiLoginFailed,
    };
  }

  Widget _retryNotice(DateTime until) => AuthRetryNotice(
    key: ValueKey(until),
    until: until,
    onExpired: () {
      if (mounted) setState(() {});
    },
  );

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (previous?.status == AuthStatus.checkingSession &&
          next.status == AuthStatus.authenticated &&
          mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openStudentHome();
        });
      }
    });

    final authState = ref.watch(authStateProvider);
    final l10n = context.l10n;
    if (authState.status == AuthStatus.checkingSession ||
        (authState.status == AuthStatus.sessionUnavailable &&
            !_showPasswordAfterRecovery)) {
      return _sessionRecovery(context, authState);
    }
    final loading =
        authState.status == AuthStatus.loggingIn ||
        authState.status == AuthStatus.syncingProfile;
    final waiting = authState.retryAt?.isAfter(DateTime.now().toUtc()) == true;
    final profileSyncFailed = authState.status == AuthStatus.profileSyncFailed;
    final showApplicant =
        authState.status != AuthStatus.checkingSession &&
        authState.status != AuthStatus.syncingProfile &&
        !profileSyncFailed;

    return Scaffold(
      appBar: UniversalAppBar(
        title: Text(l10n.studentUiLoginTitle),
        showNotifications: false,
        showSupport: false,
        centeredActionsWidth: 88,
        actions: const [LanguageSelectorButton()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child:
                        authState.status == AuthStatus.checkingSession ||
                            authState.status == AuthStatus.syncingProfile
                        ? AppStateView.loading(
                            compact: false,
                            title: authState.status == AuthStatus.syncingProfile
                                ? l10n.authProfileSyncing
                                : l10n.authCheckingSession,
                          )
                        : profileSyncFailed
                        ? AppStateView(
                            compact: false,
                            icon: Icons.sync_problem_outlined,
                            tone: AppStateTone.error,
                            title: l10n.authProfileSyncUnavailable,
                            actionKey: const Key('auth-profile-sync-retry'),
                            onAction: waiting ? null : _retryProfileSync,
                            actionLabel: l10n.retry,
                            details: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (authState.retryAt case final until?)
                                  _retryNotice(until),
                                TextButton(
                                  key: const Key('auth-profile-sync-cancel'),
                                  onPressed: _cancelProfileSync,
                                  child: Text(l10n.authCancelLogin),
                                ),
                              ],
                            ),
                          )
                        : Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Icon(
                                  Icons.account_circle_outlined,
                                  size: 64,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  l10n.studentUiStudentAccount,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  l10n.studentUiLoginDescription,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 28),
                                TextFormField(
                                  key: const Key('auth-username-field'),
                                  controller: _usernameController,
                                  enabled: !loading,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  decoration: InputDecoration(
                                    labelText: l10n.studentUiUsername,
                                    border: const OutlineInputBorder(),
                                    prefixIcon: const Icon(
                                      Icons.person_outline,
                                    ),
                                  ),
                                  validator: (value) =>
                                      value?.trim().isEmpty ?? true
                                      ? l10n.studentUiEnterUsername
                                      : null,
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  key: const Key('auth-password-field'),
                                  controller: _passwordController,
                                  enabled: !loading,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: l10n.studentUiPassword,
                                    border: const OutlineInputBorder(),
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? l10n.studentUiShowPassword
                                          : l10n.studentUiHidePassword,
                                      onPressed: loading
                                          ? null
                                          : () => setState(
                                              () => _obscurePassword =
                                                  !_obscurePassword,
                                            ),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                                  validator: (value) => value?.isEmpty ?? true
                                      ? l10n.studentUiEnterPassword
                                      : null,
                                ),
                                if (authState.status == AuthStatus.error ||
                                    authState.status ==
                                        AuthStatus.sessionUnavailable ||
                                    authState.message ==
                                        AuthMessage.sessionExpired) ...[
                                  const SizedBox(height: 16),
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      _errorText(authState.message),
                                      key: const Key('auth-error-message'),
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error,
                                      ),
                                    ),
                                  ),
                                ],
                                if (authState.retryAt case final until?)
                                  _retryNotice(until),
                                const SizedBox(height: 24),
                                FilledButton(
                                  key: const Key('auth-login-button'),
                                  onPressed: loading || waiting
                                      ? null
                                      : _submit,
                                  child: loading
                                      ? const SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(l10n.studentUiSignIn),
                                ),
                                if (authState.status == AuthStatus.error &&
                                    authState.message !=
                                        AuthMessage.invalidCredentials &&
                                    authState.message !=
                                        AuthMessage.notStudent) ...[
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: loading || waiting
                                        ? null
                                        : _retrySession,
                                    child: Text(
                                      l10n.studentUiRetrySessionCheck,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
            if (showApplicant)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: TextButton(
                  key: const Key('auth-applicant-button'),
                  onPressed: loading ? null : _openApplicant,
                  child: Text(l10n.applicantEntry),
                ),
              ),
            if (showApplicant)
              FutureBuilder<PackageInfo>(
                future: _packageInfo,
                builder: (context, snapshot) {
                  final info = snapshot.data;
                  if (info == null || info.version.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'UTS Mobile · ${info.version}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _retrySession() {
    if (_showPasswordAfterRecovery) {
      setState(() => _showPasswordAfterRecovery = false);
    }
    ref.read(authStateProvider.notifier).checkSession();
  }

  Widget _sessionRecovery(BuildContext context, AuthState auth) {
    final l10n = context.l10n;
    final checking = auth.status == AuthStatus.checkingSession;
    final signInRequired =
        auth.message == AuthMessage.recoveryRequired ||
        auth.message == AuthMessage.loginUncertain;
    final connection = auth.message == AuthMessage.connection;
    final waiting = auth.retryAt?.isAfter(DateTime.now().toUtc()) == true;
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l10n.studentUiLoginTitle)),
      body: SafeArea(
        child: checking
            ? AppStateView.loading(
                compact: false,
                title: l10n.authSessionChecking,
              )
            : AppStateView(
                compact: false,
                icon: switch (auth.message) {
                  AuthMessage.connection ||
                  AuthMessage.server => Icons.cloud_off_outlined,
                  AuthMessage.recoveryRequired ||
                  AuthMessage.loginUncertain ||
                  AuthMessage.sessionExpired => Icons.lock_outline,
                  _ => Icons.sync_problem_outlined,
                },
                tone: AppStateTone.error,
                title: switch (auth.message) {
                  AuthMessage.connection => l10n.studentUiLoginConnection,
                  AuthMessage.server => l10n.studentUiLoginServer,
                  _ => l10n.authSessionCheckUnavailable,
                },
                description: connection
                    ? l10n.authSessionOfflineDescription
                    : auth.message == AuthMessage.server
                    ? l10n.authSessionCheckUnavailable
                    : _errorText(auth.message),
                actionLabel: signInRequired
                    ? l10n.studentUiSignIn
                    : l10n.studentUiRetrySessionCheck,
                onAction: waiting
                    ? null
                    : signInRequired
                    ? () => setState(() => _showPasswordAfterRecovery = true)
                    : _retrySession,
                details: auth.retryAt == null
                    ? null
                    : _retryNotice(auth.retryAt!),
              ),
      ),
    );
  }
}
