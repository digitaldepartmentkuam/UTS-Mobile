import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../auth/presentation/login_route_scope.dart';
import '../../application/application/admissions_draft_providers.dart';
import '../../application/data/mobile_admissions_repository.dart';
import '../../contacts/presentation/contacts_screen.dart';

class ActivationScreen extends ConsumerStatefulWidget {
  const ActivationScreen({super.key, this.number, this.token});
  final String? number, token;
  @override
  ConsumerState<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends ConsumerState<ActivationScreen> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController(), _code = TextEditingController();
  final _password = TextEditingController(),
      _confirmation = TextEditingController();
  bool _busy = false, _uncertain = false;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  bool _obscureCode = true;
  String? _login;
  String? _problem;
  String? _attemptKey;
  @override
  void initState() {
    super.initState();
    _number.text = widget.number ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.token == null) return;
      final key = await activationAttemptKey(
        _number.text.trim(),
        widget.token!,
      );
      if (mounted) setState(() => _attemptKey = key);
    });
  }

  @override
  void dispose() {
    for (final c in [_number, _code, _password, _confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    final password = _password.text;
    final number = _number.text.trim();
    // Read before any await: the screen may be closed before the answer.
    final drafts = ref.read(admissionsDraftProvider.notifier);
    final repository = ref.read(mobileAdmissionsRepositoryProvider);
    try {
      await ref.read(admissionsDraftProvider.future);
      if (_login == null) {
        final key = await activationAttemptKey(
          number,
          widget.token ?? _code.text.trim(),
        );
        _attemptKey = key;
        if (ref
            .read(admissionsDraftProvider)
            .requireValue
            .activationAttempts
            .contains(key)) {
          setState(() => _uncertain = true);
          return;
        }
        await drafts.markActivationAttempt(key);
        _uncertain = true;
        final activated = await repository.activate(
          number: number,
          token: widget.token ?? _code.text.trim(),
          password: password,
        );
        _login = activated.login;
        _uncertain = false;
        _password.clear();
        _confirmation.clear();
        _code.clear();
        await drafts.consumeActivation(number, attemptKey: key);
      }
    } catch (error) {
      final (status, code) = switch (error) {
        ApiTransportException() => (error.statusCode, error.details.code),
        ApiEnvelopeException() => (error.statusCode, error.details.code),
        _ => (null, null),
      };
      final notSent =
          error is ApiTransportException &&
          error.source != null &&
          repository.handler.wasNotSent(error.source!);
      final maintenance = code == 'maintenance';
      // The password was certainly not changed: the attempt may be repeated.
      // Any other failure (a lost answer, a gateway error) stays uncertain.
      if (notSent ||
          maintenance ||
          status == 400 ||
          status == 404 ||
          status == 429) {
        _uncertain = false;
        if (_attemptKey != null) {
          await drafts.markActivationAttempt(_attemptKey!, uncertain: false);
        }
      }
      if (mounted) {
        final l = context.l10n;
        setState(
          () => _problem = notSent
              ? l.admissionNetwork
              : maintenance
              ? l.maintenanceDefaultMessage
              : switch (status) {
                  400 => l.admissionActivationInvalid,
                  429 => l.admissionRate,
                  _ => l.admissionActivationUnavailable,
                },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_login case final login?) {
      return ActivationSuccessScreen(login: login);
    }
    final l = context.l10n;
    final uncertain =
        _uncertain ||
        (_login == null &&
            widget.token != null &&
            (ref
                    .watch(admissionsDraftProvider)
                    .asData
                    ?.value
                    .activationAttempts
                    .contains(_attemptKey) ??
                false));
    final title = context.l10n.admissionActivationTitle;
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surface
          : AppColors.background,
      appBar: UniversalAppBar(
        title: Text(title),
        showNotifications: false,
        showSupport: false,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              FloatingGlassDock.clearance(context),
            ),
            children: [
              StudentGlassCard(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                          .withValues(alpha: .62)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(context.l10n.admissionActivationSetPassword),
                        const SizedBox(height: 20),
                        if (widget.token == null) ...[
                          TextFormField(
                            controller: _number,
                            decoration: InputDecoration(
                              labelText: context
                                  .l10n
                                  .admissionActivationApplicationNumber,
                            ),
                            validator: (v) =>
                                v!.trim().isEmpty ? l.admissionBadFields : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _code,
                            obscureText: _obscureCode,
                            enableSuggestions: false,
                            autocorrect: false,
                            onChanged: (_) =>
                                setState(() => _uncertain = false),
                            decoration: InputDecoration(
                              suffixIcon: IconButton(
                                tooltip: _obscureCode
                                    ? l.studentUiShow
                                    : l.studentUiHide,
                                onPressed: () => setState(() {
                                  _obscureCode = !_obscureCode;
                                }),
                                icon: Icon(
                                  _obscureCode
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                              labelText: context.l10n.admissionActivationCode,
                            ),
                            validator: (v) =>
                                v!.trim().isEmpty ? l.admissionBadFields : null,
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          key: const Key('activation-password'),
                          controller: _password,
                          obscureText: _obscurePassword,
                          enableSuggestions: false,
                          autocorrect: false,
                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? l.studentUiShow
                                  : l.studentUiHide,
                              onPressed: () => setState(() {
                                _obscurePassword = !_obscurePassword;
                              }),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                            labelText: context.l10n.profileNewPassword,
                          ),
                          validator: (v) => validActivationPassword(v ?? '')
                              ? null
                              : context.l10n.admissionActivationPasswordRules,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('activation-confirmation'),
                          controller: _confirmation,
                          obscureText: _obscureConfirmation,
                          enableSuggestions: false,
                          autocorrect: false,
                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirmation
                                  ? l.studentUiShow
                                  : l.studentUiHide,
                              onPressed: () => setState(() {
                                _obscureConfirmation = !_obscureConfirmation;
                              }),
                              icon: Icon(
                                _obscureConfirmation
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                            labelText:
                                context.l10n.admissionActivationConfirmPassword,
                          ),
                          validator: (v) => v == _password.text
                              ? null
                              : context.l10n.profilePasswordsDoNotMatch,
                        ),
                        if (_problem case final problem?)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: SelectableText(problem),
                          ),
                        if (uncertain)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              context.l10n.admissionActivationUncertain,
                            ),
                          ),
                        const SizedBox(height: 24),
                        FilledButton(
                          key: const Key('activate-account'),
                          onPressed: _busy || uncertain ? null : _submit,
                          child: Text(
                            _busy
                                ? '…'
                                : _login != null
                                ? l.studentUiLoginTitle
                                : context.l10n.admissionActivationSubmit,
                          ),
                        ),
                        if (widget.token != null)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ActivationScreen(
                                        number: widget.number,
                                      ),
                                    ),
                                  ),
                            child: Text(
                              context.l10n.admissionActivationHasCode,
                            ),
                          ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ContactsScreen(),
                            ),
                          ),
                          child: Text(l.contactsTitle),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Receives only the backend login; no password crosses this screen boundary.
class ActivationSuccessScreen extends StatelessWidget {
  const ActivationSuccessScreen({super.key, required this.login});
  final String login;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = context.l10n.admissionActivationSuccess;
    return Scaffold(
      appBar: UniversalAppBar(
        title: Text(title),
        showNotifications: false,
        showSupport: false,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              FloatingGlassDock.clearance(context),
            ),
            children: [
              StudentGlassCard(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                          .withValues(alpha: .62)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.primary,
                        size: 40,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 20),
                      Text(l.profileUsername),
                      const SizedBox(height: 6),
                      SelectableText(
                        login,
                        key: const Key('activated-login'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('copy-activated-login'),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: login));
                        },
                        icon: const Icon(Icons.copy_outlined),
                        label: Text(context.l10n.admissionCopyLogin),
                      ),
                      const SizedBox(height: 20),
                      Text(context.l10n.admissionActivationLoginInstructions),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('activation-continue'),
                        onPressed: () =>
                            Navigator.of(
                              context,
                              rootNavigator: true,
                            ).pushAndRemoveUntil(
                              LoginRouteScope.routeOf(
                                context,
                                initialUsername: login,
                              ),
                              (_) => false,
                            ),
                        child: Text(context.l10n.attendanceLocationAllow),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
