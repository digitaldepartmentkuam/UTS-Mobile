import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/app/app_navigator_observer.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/applicant_entry.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/presentation/student_home_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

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

  void _openApplicant() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ApplicantEntry()));
  }

  String _errorText(AuthMessage? message) => switch (message) {
    AuthMessage.invalidRequest => 'Проверьте введённые данные.',
    AuthMessage.invalidCredentials => 'Неверный логин или пароль.',
    AuthMessage.forbidden => 'Недостаточно прав для входа.',
    AuthMessage.routeUnavailable => 'Сервис авторизации недоступен.',
    AuthMessage.rateLimited =>
      'Слишком много попыток. Повторите вход немного позже.',
    AuthMessage.server => 'Сервер временно недоступен. Повторите позже.',
    AuthMessage.timeout => 'Сервер не ответил вовремя. Проверьте сеть.',
    AuthMessage.connection => 'Нет подключения к серверу UTS.',
    AuthMessage.tls => 'Не удалось установить защищённое соединение.',
    AuthMessage.invalidResponse => 'Сервер вернул неподдерживаемый ответ.',
    AuthMessage.notStudent =>
      'Этот раздел доступен только студенческим учётным записям.',
    _ => 'Не удалось выполнить вход. Повторите попытку.',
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
    final showApplicant =
        authState.status != AuthStatus.checkingSession &&
        authState.status != AuthStatus.syncingProfile &&
        !profileSyncFailed;

    return Scaffold(
      appBar: AppBar(title: const Text('Вход в UTS')),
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
                                const Icon(
                                  Icons.account_circle_outlined,
                                  size: 64,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Студенческий кабинет',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Используйте действующую учётную запись UTS.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 28),
                                TextFormField(
                                  key: const Key('auth-username-field'),
                                  controller: _usernameController,
                                  enabled: !loading,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  decoration: const InputDecoration(
                                    labelText: 'Логин',
                                    border: OutlineInputBorder(),
                                    prefixIcon: Icon(Icons.person_outline),
                                  ),
                                  validator: (value) =>
                                      value?.trim().isEmpty ?? true
                                      ? 'Введите логин'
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
                                    labelText: 'Пароль',
                                    border: const OutlineInputBorder(),
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? 'Показать пароль'
                                          : 'Скрыть пароль',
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
                                      ? 'Введите пароль'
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
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error,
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
                                      : const Text('Войти'),
                                ),
                                if (authState.status == AuthStatus.error &&
                                    authState.message !=
                                        AuthMessage.invalidCredentials &&
                                    authState.message !=
                                        AuthMessage.notStudent) ...[
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: loading
                                        ? null
                                        : () => ref
                                              .read(authStateProvider.notifier)
                                              .checkSession(),
                                    child: const Text(
                                      'Повторить проверку сессии',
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
                  child: const Text('Я абитуриент'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
