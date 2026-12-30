import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/language_selector_button.dart';

import '../application/presentation/applicant_applications_content.dart';

import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';

import 'package:flutter_application_1/features/admissions/documents/presentation/documents_screen.dart';
import 'package:flutter_application_1/features/admissions/calendar/presentation/admission_calendar_screen.dart';
import 'package:flutter_application_1/features/admissions/contacts/presentation/contacts_screen.dart';
import 'package:flutter_application_1/features/admissions/dormitory/presentation/dormitory_screen.dart';
import 'package:flutter_application_1/features/admissions/faq/presentation/faq_screen.dart';
import 'package:flutter_application_1/features/admissions/programs/presentation/programs_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/nested_navigator_transition_scope.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/swipe_tab_stack.dart';

import 'applicant_card_metrics.dart';

enum AdmissionsSection {
  programs,
  calendar,
  documents,
  dormitory,
  contacts,
  faq,
}

class AdmissionsHomeScreen extends StatefulWidget {
  const AdmissionsHomeScreen({super.key});

  @override
  State<AdmissionsHomeScreen> createState() => _AdmissionsHomeScreenState();
}

class _AdmissionsHomeScreenState extends State<AdmissionsHomeScreen> {
  int _selectedTab = 0;
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _tab = ValueNotifier<int>(0);
  final _swipe = ValueNotifier<double?>(null);
  final _applicationsOpened = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _tab.dispose();
    _swipe.dispose();
    _applicationsOpened.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    _peekTab(index);
    setState(() => _selectedTab = index);
    _tab.value = index;
  }

  void _peekTab(int index) {
    if (index == 1) _applicationsOpened.value = true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Builder(
        builder: (context) {
          return Stack(
            children: [
              FloatingGlassDock.positionedContent(
                child: NavigatorPopHandler<Object?>(
                  onPopWithResult: (_) => _navigatorKey.currentState?.pop(),
                  child: NestedNavigatorTransitionScope(
                    swipeBack: true,
                    child: Navigator(
                      key: _navigatorKey,
                      onGenerateRoute: (_) => MaterialPageRoute<void>(
                        builder: (context) {
                          final l10n = AppLocalizations.of(context)!;
                          final sections = _sections(context);
                          return Scaffold(
                            backgroundColor: AppColors.background,
                            appBar: UniversalAppBar(
                              showNotifications: false,
                              showSupport: false,
                              centeredActionsWidth: 88,
                              actions: const [LanguageSelectorButton()],
                              title: ValueListenableBuilder<int>(
                                valueListenable: _tab,
                                builder: (_, index, _) => SwipeTabTitle(
                                  titles: [
                                    l10n.applicant,
                                    l10n.applicantApplicationsTab,
                                  ],
                                  index: index,
                                  swipe: _swipe,
                                ),
                              ),
                              // This State's context belongs to the outer login route.
                              onBack: () =>
                                  Navigator.of(this.context).maybePop(),
                            ),
                            body: ListenableBuilder(
                              listenable: Listenable.merge([
                                _tab,
                                _applicationsOpened,
                              ]),
                              builder: (context, _) => SwipeTabStack(
                                index: _tab.value,
                                tabs: const [0, 1],
                                swipe: _swipe,
                                onPeek: _peekTab,
                                onChanged: _selectTab,
                                children: [
                                  SafeArea(
                                    bottom: false,
                                    child: ListView(
                                      key: const PageStorageKey(
                                        'admissions-home-scroll',
                                      ),
                                      padding: EdgeInsets.fromLTRB(
                                        20,
                                        4,
                                        20,
                                        FloatingGlassDock.clearance(context),
                                      ),
                                      children: [
                                        Text(
                                          l10n.admissionSection,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 12),
                                        for (final section in sections) ...[
                                          StudentGlassCard(
                                            child: SizedBox(
                                              height: applicantCardBodyHeight(
                                                context,
                                              ),
                                              child: ListTile(
                                                minTileHeight:
                                                    applicantCardBodyHeight(
                                                      context,
                                                    ),
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                    ),
                                                leading: Icon(section.icon),
                                                title: Text(
                                                  section.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                subtitle: Text(
                                                  section.subtitle,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                trailing: const Icon(
                                                  Icons.chevron_right,
                                                ),
                                                onTap: () => _openSection(
                                                  context,
                                                  section,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (_applicationsOpened.value)
                                    const SafeArea(
                                      child: ApplicantApplicationsContent(),
                                    )
                                  else
                                    const SizedBox.shrink(),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: FloatingGlassDock.bottomOffset(context),
                left: 24,
                right: 24,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: FloatingGlassDock(
                      key: const Key('admissions-navigation-bar'),
                      swipe: _swipe,
                      tabs: [
                        GlassDockTab(
                          label: l10n.studentHomeTab,
                          semanticsKey: const Key('admissions-tab-home'),
                          icon: (color, _) =>
                              Icon(Icons.home_outlined, size: 22, color: color),
                        ),
                        GlassDockTab(
                          label: l10n.applicantApplicationsTab,
                          semanticsKey: const Key(
                            'admissions-tab-applications',
                          ),
                          icon: (color, _) => Icon(
                            Icons.description_outlined,
                            size: 22,
                            color: color,
                          ),
                        ),
                      ],
                      selectedIndex: _selectedTab,
                      onSelected: _selectTab,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<_Section> _sections(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      _Section(
        section: AdmissionsSection.programs,
        title: l10n.programsTitle,
        subtitle: l10n.programsSubtitle,
        icon: Icons.menu_book_outlined,
      ),
      _Section(
        section: AdmissionsSection.calendar,
        title: l10n.calendarTitle,
        subtitle: l10n.calendarSubtitle,
        icon: Icons.calendar_month_outlined,
      ),
      _Section(
        section: AdmissionsSection.documents,
        title: l10n.applicationDocumentsTitle,
        subtitle: l10n.documentsSubtitle,
        icon: Icons.fact_check_outlined,
      ),
      _Section(
        section: AdmissionsSection.dormitory,
        title: l10n.dormitoryTitle,
        subtitle: l10n.dormitorySubtitle,
        icon: Icons.apartment_outlined,
      ),
      _Section(
        section: AdmissionsSection.contacts,
        title: l10n.contactsTitle,
        subtitle: l10n.contactsSubtitle,
        icon: Icons.support_agent_outlined,
      ),
      _Section(
        section: AdmissionsSection.faq,
        title: context.l10n.supportHubFaqTitle,
        subtitle: context.l10n.admissionFaqSubtitle,
        icon: Icons.help_outline_rounded,
      ),
    ];
  }

  Future<void> _openSection(BuildContext context, _Section section) async {
    final Widget screen = switch (section.section) {
      AdmissionsSection.programs => const ProgramsScreen(),
      AdmissionsSection.contacts => const ContactsScreen(),
      AdmissionsSection.documents => const DocumentsScreen(),
      AdmissionsSection.calendar => const AdmissionCalendarScreen(),
      AdmissionsSection.faq => const FaqScreen(),
      AdmissionsSection.dormitory => const DormitoryScreen(),
    };
    final applied = await _navigatorKey.currentState!.push<bool>(
      MaterialPageRoute<bool>(builder: (_) => screen),
    );
    if (mounted &&
        applied == true &&
        section.section == AdmissionsSection.programs) {
      _selectTab(1);
    }
  }
}

class _Section {
  const _Section({
    required this.section,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final AdmissionsSection section;
  final String title;
  final String subtitle;
  final IconData icon;
}
