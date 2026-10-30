import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_controller.dart';
import '../../schedule/application/schedule_controller.dart';
import '../../schedule/application/schedule_references_controller.dart';
import '../../attendance/application/attendance_summary_provider.dart';

class StudentProfileScreen extends ConsumerWidget {
  const StudentProfileScreen({super.key, required this.onLoggedOut});
  final VoidCallback onLoggedOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).user;
    final student = ref.watch(scheduleProvider).value?.student;
    final locale =
        ref.watch(localeProvider)?.languageCode ??
        Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.studentProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.primary,
                    child: Icon(Icons.person_outline, size: 36),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    student?.fullName.trim().isNotEmpty == true
                        ? student!.fullName
                        : user?.displayName ?? l10n.student,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  if (student?.groupName.trim().isNotEmpty == true)
                    Text(
                      student!.groupName,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
          _Section(
            title: l10n.studentPersonalInfo,
            children: [
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: Text(l10n.studentFullName),
                subtitle: Text(
                  student?.fullName.trim().isNotEmpty == true
                      ? student!.fullName
                      : user?.displayName ?? '—',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: Text(l10n.studentGroup),
                subtitle: Text(
                  student?.groupName.trim().isNotEmpty == true
                      ? student!.groupName
                      : '—',
                ),
              ),
            ],
          ),
          _Section(
            title: l10n.studentSettings,
            children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(l10n.appLanguage),
                subtitle: SegmentedButton<String>(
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
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('UTS Mobile'),
                subtitle: Text('1.0.0'),
              ),
            ],
          ),
          _Section(
            title: l10n.studentSecurity,
            children: [
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(l10n.studentServerSession),
                subtitle: Text(l10n.studentServerSessionDescription),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('profile-logout-button'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _confirmLogout(context, ref),
            icon: const Icon(Icons.logout),
            label: Text(l10n.studentLogout),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.studentLogout),
        content: Text(l10n.studentLogoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.calendarClose),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.studentLogout),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(authStateProvider.notifier).logout();
    ref.invalidate(scheduleProvider);
    ref.invalidate(scheduleReferencesProvider);
    ref.invalidate(attendanceActionProvider);
    ref.invalidate(myAttendanceSummaryProvider);
    if (context.mounted) onLoggedOut();
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        Card(child: Column(children: children)),
      ],
    ),
  );
}
