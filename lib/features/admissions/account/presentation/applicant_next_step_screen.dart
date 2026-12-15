import 'package:flutter/material.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/app/app_route_names.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/application_form_screen.dart';
import 'package:flutter_application_1/features/admissions/presentation/admissions_home_screen.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

class ApplicantNextStepScreen extends StatelessWidget {
  const ApplicantNextStepScreen({super.key, required this.account});

  final ApplicantAccount account;

  void _continue(BuildContext context, {required bool fillNow}) {
    final navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: admissionsHomeRouteName),
        builder: (_) => const AdmissionsHomeScreen(),
      ),
      (route) => route.isFirst,
    );
    if (!fillNow) return;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ApplicationFormScreen(account: account),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l10n.applicant)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              l10n.applicantSignupAccountCreated,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(l10n.applicantSignupNextStep(account.phone)),
            const SizedBox(height: 20),
            StudentGlassCard(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(account.fullName),
                subtitle: Text(
                  [
                    account.phone,
                    if (account.email != null) account.email,
                  ].join('\n'),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('applicant-fill-now'),
              onPressed: () => _continue(context, fillNow: true),
              child: Text(l10n.applicantSignupFillNow),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('applicant-fill-later'),
              onPressed: () => _continue(context, fillNow: false),
              child: Text(l10n.commonLater),
            ),
          ],
        ),
      ),
    );
  }
}
