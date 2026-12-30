import 'package:material_ui/material_ui.dart';

import '../../../auth/presentation/auth_error_localization.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _usernamePattern = RegExp(r'^[A-Za-z0-9._-]+$');
final _phonePattern = RegExp(r'^\+7\d{10}$');

bool isValidProfileUsername(String value) =>
    value.length >= 4 && _usernamePattern.hasMatch(value);

bool isValidProfilePhone(String value) => _phonePattern.hasMatch(value);

String phoneForApi(String value) => value.substring(1);

String displayPhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) return '';
  return phone.startsWith('+') ? phone : '+$phone';
}

class ProfileDetailsSheet extends ConsumerStatefulWidget {
  const ProfileDetailsSheet({super.key, required this.user});

  final AuthUser user;

  @override
  ConsumerState<ProfileDetailsSheet> createState() =>
      _ProfileDetailsSheetState();
}

class _ProfileDetailsSheetState extends ConsumerState<ProfileDetailsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  final _phoneController = TextEditingController();
  bool _submitting = false;
  bool _syncPending = false;
  AuthProfileUpdateIssue? _issue;
  DateTime? _retryAt;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.user.username);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    final username = _usernameController.text.trim();
    final currentUsername = widget.user.username?.trim() ?? '';
    final phone = _phoneController.text.trim();
    final currentPhone = displayPhone(widget.user.phoneNumber);
    final changedUsername = username != currentUsername ? username : null;
    final changedPhone = phone.isNotEmpty && phone != currentPhone
        ? phoneForApi(phone)
        : null;
    final l10n = context.l10n;
    if (changedUsername == null && changedPhone == null) {
      setState(() => _issue = null);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.profileNoChanges)));
      }
      return;
    }

    setState(() {
      _submitting = true;
      _issue = null;
    });
    final result = await ref
        .read(authStateProvider.notifier)
        .updateProfile(
          AuthProfileUpdate(
            username: changedUsername,
            phoneNumber: changedPhone,
          ),
        );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _syncPending = result.syncPending;
      _issue = result.issue;
      _retryAt = result.retryAt;
    });
    if (result.isSuccess) {
      if (changedPhone != null) ref.invalidate(personCardProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.profileDataUpdated)));
      Navigator.pop(context);
    }
  }

  Future<void> _retrySync() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final result = await ref
        .read(authStateProvider.notifier)
        .retryProfileSync();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _syncPending = result.syncPending;
      _issue = result.issue;
      _retryAt = result.retryAt;
    });
    if (result.isSuccess) {
      ref.invalidate(personCardProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.profileDataUpdated)));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      constraints: const BoxConstraints(maxWidth: 440),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.profileEditData,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              TextFormField(
                key: const Key('profile-username-field'),
                controller: _usernameController,
                enabled: !_submitting,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.profileUsername,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.length < 4) return l10n.profileUsernameTooShort;
                  if (!_usernamePattern.hasMatch(text)) {
                    return l10n.profileUsernameInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('profile-phone-field'),
                controller: _phoneController,
                enabled: !_submitting,
                keyboardType: TextInputType.phone,
                maxLength: 12,
                decoration: InputDecoration(
                  labelText: l10n.profilePhone,
                  hintText: displayPhone(widget.user.phoneNumber).isEmpty
                      ? '+7XXXXXXXXXX'
                      : displayPhone(widget.user.phoneNumber),
                  helperText: l10n.profilePhoneEmptyHint,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty || isValidProfilePhone(text)) return null;
                  return l10n.profilePhoneInvalid;
                },
              ),
              if (_issue != null) ...[
                const SizedBox(height: 8),
                Text(
                  profileUpdateErrorText(l10n, _issue!),
                  key: const Key('profile-update-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_retryAt != null)
                AuthRetryNotice(key: ValueKey(_retryAt), until: _retryAt!),
              if (_syncPending) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.profileUpdateSavedPendingSync,
                  key: const Key('profile-sync-pending'),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('profile-data-save'),
                onPressed: _submitting
                    ? null
                    : _syncPending
                    ? _retrySync
                    : _submit,
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _syncPending ? l10n.profileRetrySync : l10n.profileSave,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChangePasswordSheet extends ConsumerStatefulWidget {
  const ChangePasswordSheet({super.key});

  @override
  ConsumerState<ChangePasswordSheet> createState() =>
      _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;
  bool _submitting = false;
  bool _syncPending = false;
  AuthProfileUpdateIssue? _issue;
  DateTime? _retryAt;

  @override
  void dispose() {
    _clearPasswords();
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _clearPasswords() {
    _currentController.clear();
    _newController.clear();
    _confirmController.clear();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _issue = null;
    });
    final result = await ref
        .read(authStateProvider.notifier)
        .updateProfile(
          AuthProfileUpdate(
            currentPassword: _currentController.text,
            newPassword: _newController.text,
          ),
        );
    if (!mounted) return;
    _clearPasswords();
    setState(() {
      _submitting = false;
      _syncPending = result.syncPending;
      _issue = result.issue;
      _retryAt = result.retryAt;
    });
    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.profilePasswordChanged)),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _retrySync() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final result = await ref
        .read(authStateProvider.notifier)
        .retryProfileSync();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _syncPending = result.syncPending;
      _issue = result.issue;
      _retryAt = result.retryAt;
    });
    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.profilePasswordChanged)),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      constraints: const BoxConstraints(maxWidth: 440),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                    child: const Icon(Icons.lock_outline),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.profileChangePassword,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: _submitting
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _PasswordField(
                key: const Key('profile-current-password'),
                controller: _currentController,
                label: l10n.profileCurrentPassword,
                visible: _showCurrent,
                enabled: !_submitting,
                onToggle: () => setState(() => _showCurrent = !_showCurrent),
                validator: (value) => value?.isEmpty ?? true
                    ? l10n.profileCurrentPasswordRequired
                    : null,
              ),
              const SizedBox(height: 16),
              _PasswordField(
                key: const Key('profile-new-password'),
                controller: _newController,
                label: l10n.profileNewPassword,
                visible: _showNew,
                enabled: !_submitting,
                onToggle: () => setState(() => _showNew = !_showNew),
                validator: (value) => (value?.length ?? 0) < 6
                    ? l10n.profilePasswordTooShort
                    : null,
              ),
              const SizedBox(height: 16),
              _PasswordField(
                key: const Key('profile-confirm-password'),
                controller: _confirmController,
                label: l10n.profileConfirmPassword,
                visible: _showConfirm,
                enabled: !_submitting,
                onToggle: () => setState(() => _showConfirm = !_showConfirm),
                validator: (value) => value != _newController.text
                    ? l10n.profilePasswordsDoNotMatch
                    : null,
              ),
              if (_issue != null) ...[
                const SizedBox(height: 12),
                Text(
                  profileUpdateErrorText(l10n, _issue!),
                  key: const Key('profile-password-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_retryAt != null)
                AuthRetryNotice(key: ValueKey(_retryAt), until: _retryAt!),
              if (_syncPending) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.profileUpdateSavedPendingSync,
                  key: const Key('profile-password-sync-pending'),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('profile-password-save'),
                onPressed: _submitting
                    ? null
                    : _syncPending
                    ? _retrySync
                    : _submit,
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _syncPending ? l10n.profileRetrySync : l10n.profileSave,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.visible,
    required this.enabled,
    required this.onToggle,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final bool visible;
  final bool enabled;
  final VoidCallback onToggle;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: enabled,
    obscureText: !visible,
    autocorrect: false,
    enableSuggestions: false,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      suffixIcon: IconButton(
        tooltip: visible
            ? context.l10n.studentUiHide
            : context.l10n.studentUiShow,
        onPressed: enabled ? onToggle : null,
        icon: Icon(visible ? Icons.visibility_off : Icons.visibility),
      ),
    ),
  );
}

String profileUpdateErrorText(
  AppLocalizations l10n,
  AuthProfileUpdateIssue issue,
) => switch (issue) {
  AuthProfileUpdateIssue.invalidCurrentPassword =>
    l10n.profileInvalidCurrentPassword,
  AuthProfileUpdateIssue.usernameTaken => l10n.profileUsernameTaken,
  AuthProfileUpdateIssue.invalidPhone => l10n.profilePhoneInvalid,
  AuthProfileUpdateIssue.passwordTooShort => l10n.profilePasswordTooShort,
  AuthProfileUpdateIssue.sessionEnded => l10n.profileSessionEnded,
  AuthProfileUpdateIssue.forbidden => l10n.profileUpdateForbidden,
  AuthProfileUpdateIssue.rateLimited => l10n.profileUpdateRateLimited,
  AuthProfileUpdateIssue.timeout => l10n.profileUpdateTimeout,
  AuthProfileUpdateIssue.connection => l10n.profileUpdateConnection,
  AuthProfileUpdateIssue.server => l10n.profileUpdateServer,
  AuthProfileUpdateIssue.unknown => l10n.profileUpdateFailed,
};
