import 'dart:typed_data';

import 'package:flutter_application_1/features/app_lock/presentation/app_lock_settings_section.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/notifications/presentation/notification_settings_screen.dart';
import 'package:flutter_application_1/features/student/profile/application/profile_photo_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_detail_screens.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_edit_forms.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/features/student/profile/presentation/mobile_sessions_screen.dart';
import 'package:flutter_application_1/features/support/presentation/support_entry_button.dart';

const _profileSegmentBorder = Color(0x18111111);

class AccountProfile extends ConsumerWidget {
  const AccountProfile({
    super.key,
    this.onLoggedOut,
    this.embedded = false,
    this.onBack,
  });
  final VoidCallback? onLoggedOut;
  final bool embedded;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final user = ref.watch(authStateProvider).user;
    final isStudent = user?.isStudent == true;
    if (embedded && user?.isApplicant != true) return const SizedBox.shrink();
    final photoFileName = isStudent
        ? profilePhotoFileName(user?.photoUrl)
        : null;
    final photo = photoFileName == null
        ? null
        : ref.watch(profilePhotoBytesProvider(photoFileName));
    final photoAction = isStudent
        ? ref.watch(profilePhotoControllerProvider)
        : null;
    final photoRequirement = isStudent
        ? ref.watch(profilePhotoRequirementProvider)
        : null;
    final student = isStudent
        ? ref.watch(scheduleProvider).value?.student
        : null;
    final locale =
        ref.watch(localeProvider)?.languageCode ??
        Localizations.localeOf(context).languageCode;

    final content = ListView(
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
                  child: _ProfileAvatar(
                    photo: photo,
                    showEdit: isStudent,
                    initials: _initials(user?.displayName),
                    isBusy: (photoAction?.isBusy ?? false),
                    onEdit: (photoAction?.isBusy ?? false)
                        ? null
                        : () => _showPhotoActions(
                            context,
                            ref,
                            hasPhoto: photoFileName != null,
                          ),
                  ),
                ),
                if (photoRequirement?.hasError == true)
                  AppStateView(
                    icon: Icons.cloud_off_outlined,
                    tone: AppStateTone.error,
                    title: l10n.studentUiCheckConnectionRetry,
                    onAction: () =>
                        ref.invalidate(profilePhotoRequirementProvider),
                    actionIcon: Icons.refresh,
                    actionLabel: l10n.studentUiRetry,
                  ),
                if (photoRequirement?.value?.replacementRequired == true) ...[
                  const SizedBox(height: 12),
                  MaterialBanner(
                    content: Text(
                      photoRequirement?.value?.reason?.trim().isNotEmpty == true
                          ? '${l10n.profilePhotoReplacementRequired}: ${photoRequirement?.value!.reason}'
                          : l10n.profilePhotoReplacementRequired,
                    ),
                    actions: const [SizedBox.shrink()],
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  student?.fullName.trim().isNotEmpty == true
                      ? student!.fullName
                      : user?.displayName ?? l10n.student,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                if ((student?.groupName.trim().isNotEmpty == true
                        ? student!.groupName
                        : user?.groupName?.trim())
                    case final group? when group.isNotEmpty)
                  Text(
                    group,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (user?.hasMobileAccess == true)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: StudentGlassCard(child: SupportProfileTile()),
          ),
        _Section(
          key: Key(
            isStudent
                ? 'profile-section-personal'
                : 'applicant-profile-personal',
          ),
          initiallyExpanded: true,
          icon: Icons.person_outline_rounded,
          title: l10n.studentPersonalInfo,
          children: [
            ListTile(
              leading: const Icon(Icons.alternate_email),
              title: Text(l10n.profileUsername),
              subtitle: SelectableText(
                user?.username ?? '—',
                key: Key(
                  isStudent
                      ? 'student-profile-login'
                      : 'applicant-profile-login',
                ),
              ),
              trailing: user == null
                  ? null
                  : IconButton(
                      key: Key(
                        isStudent
                            ? 'profile-edit-data'
                            : 'applicant-profile-edit-login',
                      ),
                      tooltip: l10n.studentUiEditUsername,
                      onPressed: () => showUsernameEditDialog(
                        context,
                        ref,
                        currentUsername: user.username ?? '',
                      ),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
            ),
            ListTile(
              key: const Key('profile-personal-data'),
              leading: const Icon(Icons.person_outline_rounded),
              title: Text(l10n.studentUiPersonalData),
              subtitle: Text(l10n.studentUiPersonalSummary),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => isStudent
                      ? const ProfilePersonalDataScreen()
                      : _ApplicantDetails(
                          title: l10n.studentUiPersonalData,
                          values: {
                            l10n.studentUiFullName: user?.displayName ?? '',
                          },
                        ),
                ),
              ),
            ),
            ListTile(
              key: const Key('profile-contacts'),
              leading: const Icon(Icons.contacts_outlined),
              title: Text(l10n.studentUiContacts),
              subtitle: Text(
                displayPhone(user?.phoneNumber).isEmpty
                    ? l10n.studentUiContactsSummary
                    : displayPhone(user?.phoneNumber),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ProfileContactsScreen(),
                ),
              ),
            ),
            if (isStudent)
              ListTile(
                key: const Key('profile-identity-document'),
                leading: const Icon(Icons.badge_outlined),
                title: Text(l10n.studentUiIdentityDocument),
                subtitle: Text(l10n.studentUiIdentitySummary),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileDocumentScreen(),
                  ),
                ),
              ),
            if (isStudent)
              ListTile(
                key: const Key('profile-study'),
                leading: const Icon(Icons.school_outlined),
                title: Text(l10n.studentUiStudy),
                subtitle: Text(
                  user?.courseName?.trim().isNotEmpty == true
                      ? user!.courseName!
                      : l10n.studentUiStudySummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileStudyScreen(),
                  ),
                ),
              ),
          ],
        ),
        _Section(
          key: Key(
            isStudent
                ? 'profile-section-settings'
                : 'applicant-profile-settings',
          ),
          icon: Icons.tune_rounded,
          title: l10n.studentSettings,
          children: [
            ListTile(
              key: const Key('profile-language'),
              leading: const Icon(Icons.language),
              title: Text(l10n.appLanguage),
              subtitle: _LanguageSegments(
                isStudent: isStudent,
                child: SegmentedButton<String>(
                  key: isStudent
                      ? null
                      : const Key('applicant-profile-language'),
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: AppColors.primary.withValues(
                      alpha: .12,
                    ),
                    selectedForegroundColor: AppColors.primary,
                    side: const BorderSide(color: _profileSegmentBorder),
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
            if (isStudent)
              ListTile(
                key: const Key('profile-notification-settings'),
                leading: const Icon(Icons.notifications_outlined),
                title: Text(l10n.notificationsSettings),
                subtitle: Text(l10n.notificationsSettingsSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationSettingsScreen(),
                  ),
                ),
              ),
            ListTile(
              key: Key(
                isStudent
                    ? 'profile-logout-button'
                    : 'applicant-profile-logout',
              ),
              leading: Icon(
                Icons.logout,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                l10n.studentLogout,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () => _confirmLogout(context, ref),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('UTS Mobile'),
              subtitle: Text('1.0.0'),
            ),
          ],
        ),
        _Section(
          key: Key(
            isStudent
                ? 'profile-section-security'
                : 'applicant-profile-security',
          ),
          icon: Icons.shield_outlined,
          title: l10n.studentSecurity,
          children: [
            if (isStudent)
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(l10n.studentServerSession),
                subtitle: Text(l10n.studentServerSessionDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MobileSessionsScreen(),
                  ),
                ),
              ),
            ListTile(
              key: Key(
                isStudent
                    ? 'profile-change-password'
                    : 'applicant-profile-password',
              ),
              leading: const Icon(Icons.password_outlined),
              title: Text(l10n.profileChangePassword),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const ChangePasswordSheet(),
              ),
            ),
            const AppLockSettingsSection(embedded: true),
          ],
        ),
      ],
    );
    if (embedded) return content;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l10n.studentProfile), onBack: onBack),
      body: content,
    );
  }

  String _initials(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .toList();
    return parts.map((part) => part.characters.first.toUpperCase()).join();
  }

  Future<void> _showPhotoActions(
    BuildContext context,
    WidgetRef ref, {
    required bool hasPhoto,
  }) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              key: const Key('profile-photo-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.profilePhotoChooseGallery),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickAndUpload(context, ref, ProfileImageSource.gallery);
              },
            ),
            ListTile(
              key: const Key('profile-photo-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.profilePhotoTakePhoto),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickAndUpload(context, ref, ProfileImageSource.camera);
              },
            ),
            if (hasPhoto)
              ListTile(
                key: const Key('profile-photo-delete'),
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  l10n.profilePhotoDelete,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _confirmPhotoDelete(context, ref);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUpload(
    BuildContext context,
    WidgetRef ref,
    ProfileImageSource source,
  ) async {
    try {
      final file = await ref.read(profileImagePickerProvider).pick(source);
      if (file == null || !context.mounted) return;
      final success = await ref
          .read(profilePhotoControllerProvider.notifier)
          .upload(file);
      if (!context.mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.profilePhotoUpdated)),
        );
      } else {
        await _showPhotoFailure(
          context,
          ref.read(profilePhotoControllerProvider).failure,
        );
      }
    } catch (_) {
      if (context.mounted) await _showPhotoFailure(context, null);
    }
  }

  Future<void> _confirmPhotoDelete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.profilePhotoDelete),
        content: Text(l10n.profilePhotoDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.calendarClose),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.profilePhotoDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final success = await ref
        .read(profilePhotoControllerProvider.notifier)
        .delete();
    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.profilePhotoDeleted)));
    } else {
      await _showPhotoFailure(
        context,
        ref.read(profilePhotoControllerProvider).failure,
      );
    }
  }

  Future<void> _showPhotoFailure(
    BuildContext context,
    ProfilePhotoFailure? failure,
  ) {
    final l10n = context.l10n;
    final rejected = failure?.type == ProfilePhotoFailureType.rejectedByAi;
    final reason = failure?.aiReason?.trim();
    final message = rejected
        ? reason?.isNotEmpty == true
              ? '${l10n.profilePhotoRejectionReason}: $reason'
              : l10n.profilePhotoRejected
        : switch (failure?.type) {
            ProfilePhotoFailureType.tooLarge => l10n.profilePhotoTooLarge,
            ProfilePhotoFailureType.invalidFile => l10n.profilePhotoInvalidFile,
            ProfilePhotoFailureType.unauthorized ||
            ProfilePhotoFailureType.forbidden => l10n.profilePhotoNoAccess,
            ProfilePhotoFailureType.timeout => l10n.profilePhotoTimeout,
            _ => failure?.message ?? l10n.profilePhotoUploadFailed,
          };
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          rejected ? l10n.profilePhotoRejected : l10n.profilePhotoUploadFailed,
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.calendarClose),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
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
    if (context.mounted) onLoggedOut?.call();
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.photo,
    required this.initials,
    required this.isBusy,
    required this.onEdit,
    this.showEdit = true,
  });

  final AsyncValue<Uint8List>? photo;
  final String initials;
  final bool isBusy;
  final VoidCallback? onEdit;
  final bool showEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      image: true,
      label: showEdit ? l10n.profilePhotoChange : initials,
      child: SizedBox.square(
        dimension: 92,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CircleAvatar(
                key: const Key('profile-photo-avatar'),
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.primary,
                child: ClipOval(
                  child:
                      photo?.when(
                        data: (bytes) => bytes.isEmpty
                            ? _AvatarFallback(initials: initials)
                            : Image.memory(
                                bytes,
                                width: 92,
                                height: 92,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) =>
                                    _AvatarFallback(initials: initials),
                              ),
                        loading: () => _AvatarFallback(initials: initials),
                        error: (_, _) => _AvatarFallback(initials: initials),
                      ) ??
                      _AvatarFallback(initials: initials),
                ),
              ),
            ),
            if (showEdit)
              Positioned(
                right: -2,
                bottom: -2,
                child: IconButton.filled(
                  key: const Key('profile-photo-edit'),
                  tooltip: l10n.profilePhotoChange,
                  onPressed: onEdit,
                  icon: const Icon(Icons.photo_camera_outlined, size: 20),
                ),
              ),
            if (isBusy)
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.initials});
  final String initials;

  @override
  Widget build(BuildContext context) => Center(
    child: initials.isEmpty
        ? const Icon(Icons.person_outline, size: 44)
        : Text(
            initials,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
  );
}

class _Section extends StatefulWidget {
  const _Section({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.initiallyExpanded = false,
  });

  final bool initiallyExpanded;
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState extends State<_Section> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: StudentGlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        widget.icon,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? .5 : 0,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: AppColors.divider,
                  ),
                  ListTileTheme(
                    data: const ListTileThemeData(
                      dense: true,
                      minVerticalPadding: 6,
                      horizontalTitleGap: 12,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < widget.children.length; i++) ...[
                          if (i > 0)
                            const Divider(
                              height: 1,
                              indent: 54,
                              endIndent: 16,
                              color: AppColors.divider,
                            ),
                          widget.children[i],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
              secondChild: const SizedBox(width: double.infinity),
              crossFadeState: _expanded
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              sizeCurve: Curves.easeInOut,
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageSegments extends StatelessWidget {
  const _LanguageSegments({required this.isStudent, required this.child});
  final bool isStudent;
  final Widget child;
  @override
  Widget build(BuildContext context) => isStudent
      ? child
      : SingleChildScrollView(
          key: const PageStorageKey('applicant-profile-language-scroll'),
          scrollDirection: Axis.horizontal,
          child: child,
        );
}

class _ApplicantDetails extends StatelessWidget {
  const _ApplicantDetails({required this.title, required this.values});
  final String title;
  final Map<String, String> values;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: UniversalAppBar(title: Text(title)),
    body: ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        StudentGlassCard(
          child: Column(
            children: [
              for (final entry in values.entries)
                if (entry.value.trim().isNotEmpty)
                  ListTile(
                    title: Text(entry.key),
                    subtitle: SelectableText(entry.value),
                  ),
            ],
          ),
        ),
      ],
    ),
  );
}
