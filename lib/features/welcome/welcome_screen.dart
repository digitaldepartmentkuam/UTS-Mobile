import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/app/app_navigator_observer.dart';

import 'package:flutter_application_1/features/admissions/account/presentation/applicant_entry.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: const UniversalAppBar(title: Text('UTS Mobile')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape = constraints.maxWidth > constraints.maxHeight;

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 850),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.school_rounded,
                            size: 76,
                            color: AppColors.primary,
                          ),

                          const SizedBox(height: 20),

                          Text(
                            'UTS Mobile',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Университетская мобильная система',
                            textAlign: TextAlign.center,
                          ),

                          SizedBox(height: isLandscape ? 24 : 48),

                          Flex(
                            direction: isLandscape
                                ? Axis.horizontal
                                : Axis.vertical,
                            children: [
                              if (isLandscape)
                                Expanded(
                                  child: _RoleCard(
                                    icon: Icons.school_outlined,
                                    title: l10n.applicant,
                                    subtitle: 'Поступление и информация',
                                    onTap: () {
                                      _openApplicant(context);
                                    },
                                  ),
                                )
                              else
                                _RoleCard(
                                  icon: Icons.school_outlined,
                                  title: l10n.applicant,
                                  subtitle: 'Поступление и информация',
                                  onTap: () {
                                    _openApplicant(context);
                                  },
                                ),

                              SizedBox(
                                width: isLandscape ? 16 : 0,
                                height: isLandscape ? 0 : 16,
                              ),

                              if (isLandscape)
                                Expanded(
                                  child: _RoleCard(
                                    icon: Icons.menu_book_outlined,
                                    title: l10n.student,
                                    subtitle:
                                        context.l10n.studentUiStudentEntry,
                                    onTap: () {
                                      _openLogin(context);
                                    },
                                  ),
                                )
                              else
                                _RoleCard(
                                  icon: Icons.menu_book_outlined,
                                  title: l10n.student,
                                  subtitle: context.l10n.studentUiStudentEntry,
                                  onTap: () {
                                    _openLogin(context);
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openApplicant(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: admissionsHomeRouteName),
        builder: (_) => const ApplicantEntry(),
      ),
    );
  }

  void _openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(20),
        leading: Icon(icon, size: 32, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
