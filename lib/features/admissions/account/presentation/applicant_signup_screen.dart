import 'package:flutter/material.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/account/application/applicant_account_controller.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';
import 'package:flutter_application_1/features/admissions/account/presentation/applicant_next_step_screen.dart';
import 'package:flutter_application_1/features/admissions/programs/presentation/admissions_error.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

class ApplicantSignupScreen extends ConsumerStatefulWidget {
  const ApplicantSignupScreen({super.key});

  @override
  ConsumerState<ApplicantSignupScreen> createState() =>
      _ApplicantSignupScreenState();
}

class _ApplicantSignupScreenState extends ConsumerState<ApplicantSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _lastName = TextEditingController();
  final _firstName = TextEditingController();
  final _middleName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _submitting = false;
  bool _showError = false;

  @override
  void dispose() {
    _lastName.dispose();
    _firstName.dispose();
    _middleName.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _showError = false;
    });
    final middle = _middleName.text.trim();
    try {
      final account = await ref
          .read(applicantAccountProvider.notifier)
          .register(
            ApplicantRegistration(
              firstName: _firstName.text.trim(),
              lastName: _lastName.text.trim(),
              middleName: middle.isEmpty ? null : middle,
              phone: _phone.text.trim(),
              email: _email.text.trim(),
              password: _password.text,
            ),
          );
      if (!mounted) return;
      _password.clear();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ApplicantNextStepScreen(account: account),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _showError = true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l10n.applicantEntry)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.school_outlined,
                          size: 30,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.applicantSignupCredentials,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF111111),
                            letterSpacing: -.5,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.applicantSignupIntro,
                      style: const TextStyle(
                        color: Color(0x9E111111),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    StudentGlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SignupSectionTitle(
                              icon: Icons.person_outline,
                              title: l10n.studentUiFullName,
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              key: const Key('applicant-last-name'),
                              controller: _lastName,
                              enabled: !_submitting,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: _fieldDecoration(
                                labelText: l10n.admissionDraftLastName,
                              ),
                              validator: _required,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('applicant-first-name'),
                              controller: _firstName,
                              enabled: !_submitting,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: _fieldDecoration(
                                labelText: l10n.admissionDraftFirstName,
                              ),
                              validator: _required,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('applicant-middle-name'),
                              controller: _middleName,
                              enabled: !_submitting,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: _fieldDecoration(
                                labelText: l10n.admissionDraftMiddleName,
                                helperText: l10n.applicantSignupOptional,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    StudentGlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SignupSectionTitle(
                              icon: Icons.alternate_email,
                              title: l10n.contactsTitle,
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              key: const Key('applicant-phone'),
                              controller: _phone,
                              enabled: !_submitting,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              decoration: _fieldDecoration(
                                labelText: l10n.profilePhone,
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (value) {
                                if (normalizeApplicantPhone(value ?? '')
                                        .length <
                                    10) {
                                  return l10n.applicantSignupPhoneInvalid;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('applicant-email'),
                              controller: _email,
                              enabled: !_submitting,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              decoration: _fieldDecoration(
                                labelText: l10n.studentUiEmail,
                                prefixIcon: Icon(Icons.mail_outline),
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(email)) {
                                  return l10n.applicantSignupEmailInvalid;
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    StudentGlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SignupSectionTitle(
                              icon: Icons.lock_outline,
                              title: l10n.applicantSignupCredentials,
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              key: const Key('applicant-password'),
                              controller: _password,
                              enabled: !_submitting,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.newPassword],
                              onFieldSubmitted: (_) => _submit(),
                              decoration: _fieldDecoration(
                                labelText: l10n.studentUiPassword,
                                helperText: l10n.applicantSignupPasswordHelp,
                                helperMaxLines: 3,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? l10n.studentUiShowPassword
                                      : l10n.studentUiHidePassword,
                                  onPressed: _submitting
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
                              validator: (value) => (value ?? '').length < 6
                                  ? l10n.profilePasswordTooShort
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showError) ...[
                      const SizedBox(height: 16),
                      Text(
                        applicantServerError(context),
                        key: const Key('applicant-error'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('applicant-submit'),
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.attendanceLocationAllow),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    String? helperText,
    int? helperMaxLines,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: const Color(0xFF111111).withValues(alpha: .09),
      ),
    );
    return InputDecoration(
      labelText: labelText,
      helperText: helperText,
      helperMaxLines: helperMaxLines,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white.withValues(alpha: .55),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: Color(0x9E111111), fontSize: 14),
      helperStyle: const TextStyle(color: Color(0x9E111111), height: 1.4),
      prefixIconColor: AppColors.primary,
      suffixIconColor: AppColors.primary,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorMaxLines: 2,
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? context.l10n.admissionDraftRequired
      : null;
}

class _SignupSectionTitle extends StatelessWidget {
  const _SignupSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: AppColors.primary),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111111),
          ),
        ),
      ),
    ],
  );
}
