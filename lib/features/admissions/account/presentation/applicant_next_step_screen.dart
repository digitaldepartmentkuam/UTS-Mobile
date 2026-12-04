import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/app/app_navigator_observer.dart';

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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const UniversalAppBar(title: Text('Абитуриент')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              'Учётная запись создана',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Дальше можно входить по номеру ${account.phone}. Остальные данные анкеты можно заполнить сейчас или вернуться к ним позже.',
            ),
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
              child: const Text('Заполнить анкету'),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('applicant-fill-later'),
              onPressed: () => _continue(context, fillNow: false),
              child: const Text('Позже'),
            ),
          ],
        ),
      ),
    );
  }
}
