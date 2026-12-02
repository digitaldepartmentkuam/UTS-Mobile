import 'package:flutter_application_1/l10n/student_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/app/app_navigator_observer.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/presentation/student_home_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(authStateProvider.notifier).checkSession();
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (ref.read(authStateProvider).status == AuthStatus.loggingIn) return;

    final user = await ref
        .read(authStateProvider.notifier)
        .login(_usernameController.text.trim(), _passwordController.text);
    _passwordController.clear();
    if (!mounted || user == null) return;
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
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: studentShellRouteName),
        builder: (_) => const StudentHomeScreen(),
      ),
    );
  }

  String _errorText(AuthMessage? message) => switch (message) {
    AuthMessage.invalidRequest =>
      context.studentL10n.studentUiLoginInvalidRequest,
    AuthMessage.invalidCredentials =>
      context.studentL10n.studentUiLoginInvalidCredentials,
    AuthMessage.forbidden => context.studentL10n.studentUiLoginForbidden,
    AuthMessage.routeUnavailable =>
      context.studentL10n.studentUiLoginUnavailable,
    AuthMessage.rateLimited => context.studentL10n.studentUiLoginRateLimited,
    AuthMessage.server => context.studentL10n.studentUiLoginServer,
    AuthMessage.timeout => context.studentL10n.studentUiLoginTimeout,
    AuthMessage.connection => context.studentL10n.studentUiLoginConnection,
    AuthMessage.tls => context.studentL10n.studentUiLoginTls,
    AuthMessage.invalidResponse =>
      context.studentL10n.studentUiLoginInvalidResponse,
    AuthMessage.notStudent => context.studentL10n.studentUiLoginStudentOnly,
    _ => context.studentL10n.studentUiLoginFailed,
  };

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
    final l10n = AppLocalizations.of(context)!;
    final loading =
        authState.status == AuthStatus.loggingIn ||
        authState.status == AuthStatus.syncingProfile;
    final profileSyncFailed = authState.status == AuthStatus.profileSyncFailed;

    return Scaffold(
      appBar: AppBar(title: Text(context.studentL10n.studentUiLoginTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child:
                  authState.status == AuthStatus.checkingSession ||
                      authState.status == AuthStatus.syncingProfile
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          authState.status == AuthStatus.syncingProfile
                              ? l10n.authProfileSyncing
                              : l10n.authCheckingSession,
                        ),
                      ],
                    )
                  : profileSyncFailed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.sync_problem_outlined, size: 64),
                        const SizedBox(height: 16),
                        Text(
                          l10n.authProfileSyncUnavailable,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          key: const Key('auth-profile-sync-retry'),
                          onPressed: _retryProfileSync,
                          child: Text(l10n.retry),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          key: const Key('auth-profile-sync-cancel'),
                          onPressed: _cancelProfileSync,
                          child: Text(l10n.authCancelLogin),
                        ),
                      ],
                    )
                  : Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(Icons.account_circle_outlined, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            context.studentL10n.studentUiStudentAccount,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.studentL10n.studentUiLoginDescription,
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
                              labelText: context.studentL10n.studentUiUsername,
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) => value?.trim().isEmpty ?? true
                                ? context.studentL10n.studentUiEnterUsername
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
                              labelText: context.studentL10n.studentUiPassword,
                              border: const OutlineInputBorder(),
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? context.studentL10n.studentUiShowPassword
                                    : context.studentL10n.studentUiHidePassword,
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
                                ? context.studentL10n.studentUiEnterPassword
                                : null,
                          ),
                          if (authState.status == AuthStatus.error) ...[
                            const SizedBox(height: 16),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                _errorText(authState.message),
                                key: const Key('auth-error-message'),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const Key('auth-login-button'),
                            onPressed: loading ? null : _submit,
                            child: loading
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(context.studentL10n.studentUiSignIn),
                          ),
                          if (authState.status == AuthStatus.error &&
                              authState.message !=
                                  AuthMessage.invalidCredentials &&
                              authState.message != AuthMessage.notStudent) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: loading
                                  ? null
                                  : () => ref
                                        .read(authStateProvider.notifier)
                                        .checkSession(),
                              child: Text(
                                context.studentL10n.studentUiRetrySessionCheck,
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
    );
  }
}
