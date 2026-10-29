import 'package:flutter/material.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/application/presentation/applications_screen.dart';
import 'package:flutter_application_1/features/admissions/calendar/presentation/admission_calendar_screen.dart';
import 'package:flutter_application_1/features/admissions/contacts/presentation/contacts_screen.dart';
import 'package:flutter_application_1/features/admissions/faq/presentation/faq_screen.dart';
import 'package:flutter_application_1/features/admissions/programs/presentation/programs_screen.dart';
import 'package:flutter_application_1/features/admissions/tuition/presentation/tuition_screen.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';

// Независимые от языка идентификаторы разделов.
enum AdmissionsSection {
  programs,
  tuition,
  calendar,
  applications,
  dormitory,
  contacts,
  faq,
}

class AdmissionsHomeScreen extends StatelessWidget {
  const AdmissionsHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.applicant,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWelcomeBanner(l10n),

                      const SizedBox(height: 28),

                      Text(
                        l10n.admissionSection,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 16),

                      _buildGrid(isWide, l10n),

                      const SizedBox(height: 24),

                      _buildInfoCard(l10n),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Приветственный баннер.
  Widget _buildWelcomeBanner(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.admissionBannerLabel,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            l10n.admissionBannerTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            l10n.admissionBannerDescription,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),

          const SizedBox(height: 12),

          const Align(
            alignment: Alignment.centerRight,
            child: Icon(Icons.school_rounded, size: 60, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  // Сетка разделов.
  Widget _buildGrid(bool isWide, AppLocalizations l10n) {
    final items = [
      _AdmissionsItem(
        section: AdmissionsSection.programs,
        title: l10n.programsTitle,
        subtitle: l10n.programsSubtitle,
        icon: Icons.menu_book_outlined,
      ),
      _AdmissionsItem(
        section: AdmissionsSection.tuition,
        title: l10n.tuitionTitle,
        subtitle: l10n.tuitionSubtitle,
        icon: Icons.payments_outlined,
      ),
      _AdmissionsItem(
        section: AdmissionsSection.calendar,
        title: l10n.calendarTitle,
        subtitle: l10n.calendarSubtitle,
        icon: Icons.calendar_month_outlined,
      ),
      _AdmissionsItem(
        section: AdmissionsSection.applications,
        title: l10n.applicationEntryTitle,
        subtitle: l10n.applicationEntrySubtitle,
        icon: Icons.fact_check_outlined,
        isDemo: true,
      ),
      _AdmissionsItem(
        section: AdmissionsSection.dormitory,
        title: l10n.dormitoryTitle,
        subtitle: l10n.dormitorySubtitle,
        icon: Icons.apartment_outlined,
      ),
      _AdmissionsItem(
        section: AdmissionsSection.contacts,
        title: l10n.contactsTitle,
        subtitle: l10n.contactsSubtitle,
        icon: Icons.support_agent_outlined,
      ),
      _AdmissionsItem(
        section: AdmissionsSection.faq,
        title: 'Частые вопросы',
        subtitle: 'Ответы о поступлении',
        icon: Icons.help_outline_rounded,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 3 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 170,
      ),
      itemBuilder: (context, index) {
        return _ApplicantCard(item: items[index]);
      },
    );
  }

  // Информационный блок.
  Widget _buildInfoCard(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              l10n.admissionInfo,
              style: const TextStyle(color: AppColors.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}

// Модель элемента меню.
class _AdmissionsItem {
  final AdmissionsSection section;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isDemo;

  const _AdmissionsItem({
    required this.section,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isDemo = false,
  });
}

// Карточка раздела.
class _ApplicantCard extends StatelessWidget {
  final _AdmissionsItem item;

  const _ApplicantCard({required this.item});

  void _openSection(BuildContext context) {
    Widget? screen;

    switch (item.section) {
      case AdmissionsSection.programs:
        screen = const ProgramsScreen();
        break;

      case AdmissionsSection.tuition:
        screen = const TuitionScreen();
        break;

      case AdmissionsSection.contacts:
        screen = const ContactsScreen();
        break;

      case AdmissionsSection.applications:
        screen = const ApplicationsScreen();
        break;

      case AdmissionsSection.calendar:
        screen = const AdmissionCalendarScreen();
        break;

      case AdmissionsSection.dormitory:
        screen = null;
        break;

      case AdmissionsSection.faq:
        screen = const FaqScreen();
        break;
    }

    if (screen != null) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen!));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${item.title}: '
          '${_comingSoonMessage(context)}',
        ),
      ),
    );
  }

  String _comingSoonMessage(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;

    switch (language) {
      case 'kk':
        return 'Бөлім әзірленуде';
      case 'en':
        return 'Coming soon';
      default:
        return 'Раздел пока в разработке';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openSection(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: AppColors.primary),
              ),

              if (item.isDemo)
                const Text(
                  'DEMO',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),

              const Spacer(),

              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
