import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../student/profile/presentation/profile_detail_screens.dart'
    show showUsernameEditDialog;
import '../../../student/profile/presentation/profile_edit_forms.dart';

/// Student profile layout with only self-scoped Applicant account actions.
class ApplicantProfileContent extends ConsumerWidget {
  const ApplicantProfileContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(authStateProvider).user;
    if (user == null || !user.isApplicant) return const SizedBox.shrink();
    final initials = user.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    final locale =
        ref.watch(localeProvider)?.languageCode ??
        Localizations.localeOf(context).languageCode;
    return ListView(
      key: const PageStorageKey('applicant-profile-scroll'),
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.primary,
                    child: initials.isEmpty
                        ? const Icon(Icons.person_outline, size: 44)
                        : Text(
                            initials,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.displayName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
        _ProfileSection(
          key: const Key('applicant-profile-personal'),
          title: l.studentPersonalInfo,
          icon: Icons.person_outline_rounded,
          initiallyExpanded: true,
          children: [
            ListTile(
              leading: const Icon(Icons.alternate_email),
              title: Text(l.profileUsername),
              subtitle: SelectableText(
                user.username ?? '—',
                key: const Key('applicant-profile-login'),
              ),
              trailing: IconButton(
                key: const Key('applicant-profile-edit-login'),
                tooltip: l.studentUiEditUsername,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                onPressed: () => showUsernameEditDialog(
                  context,
                  ref,
                  currentUsername: user.username ?? '',
                ),
              ),
            ),
            if (user.phoneNumber?.trim().isNotEmpty == true)
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(l.profilePhone),
                subtitle: SelectableText(displayPhone(user.phoneNumber)),
              ),
            if (user.email?.trim().isNotEmpty == true)
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(l.studentUiEmail),
                subtitle: SelectableText(user.email!),
              ),
          ],
        ),
        _ProfileSection(
          key: const Key('applicant-profile-settings'),
          title: l.studentSettings,
          icon: Icons.tune_rounded,
          children: [
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(l.appLanguage),
              subtitle: SingleChildScrollView(
                key: const PageStorageKey('applicant-profile-language-scroll'),
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<String>(
                  key: const Key('applicant-profile-language'),
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: AppColors.primary.withValues(
                      alpha: .12,
                    ),
                    selectedForegroundColor: AppColors.primary,
                    side: const BorderSide(color: Color(0x18111111)),
                  ),
                  segments: const [
                    ButtonSegment(value: 'ru', label: Text('RU')),
                    ButtonSegment(value: 'kk', label: Text('ҚАЗ')),
                    ButtonSegment(value: 'en', label: Text('EN')),
                  ],
                  selected: {locale},
                  onSelectionChanged: (selection) => ref
                      .read(localeProvider.notifier)
                      .changeLocale(Locale(selection.first)),
                ),
              ),
            ),
            ListTile(
              key: const Key('applicant-profile-logout'),
              leading: Icon(
                Icons.logout,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                l.studentLogout,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l.studentLogout),
                    content: Text(l.studentLogoutConfirm),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l.calendarClose),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l.studentLogout),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && context.mounted) {
                  await ref.read(authStateProvider.notifier).logout();
                }
              },
            ),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('UTS Mobile'),
              subtitle: Text('1.0.0'),
            ),
          ],
        ),
        _ProfileSection(
          key: const Key('applicant-profile-security'),
          title: l.studentSecurity,
          icon: Icons.shield_outlined,
          children: [
            ListTile(
              key: const Key('applicant-profile-password'),
              leading: const Icon(Icons.password_outlined),
              title: Text(l.profileChangePassword),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const ChangePasswordSheet(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Matches Student's compact section headers while keeping its private widgets untouched.
class _ProfileSection extends StatelessWidget {
  const _ProfileSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.initiallyExpanded = false,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;
  final bool initiallyExpanded;
  @override
  Widget build(BuildContext context) => StudentGlassCard(
    margin: const EdgeInsets.only(top: 14),
    child: ExpansionTile(
      key: PageStorageKey('applicant-section-$key'),
      initiallyExpanded: initiallyExpanded,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.primary,
      leading: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: AppColors.text, fontWeight: FontWeight.w800),
      ),
      children: [
        const Divider(
          height: 1,
          indent: 16,
          endIndent: 16,
          color: AppColors.divider,
        ),
        ListTileTheme(
          data: const ListTileThemeData(
            iconColor: AppColors.primary,
            dense: true,
            minVerticalPadding: 6,
            horizontalTitleGap: 12,
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    indent: 54,
                    endIndent: 16,
                    color: AppColors.divider,
                  ),
                children[i],
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
    ),
  );
}
