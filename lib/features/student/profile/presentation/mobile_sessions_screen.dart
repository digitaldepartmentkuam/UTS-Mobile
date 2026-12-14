import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/student_glass_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';

import '../../../../shared/widgets/floating_glass_dock.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import '../../../auth/application/mobile_sessions_controller.dart';
import '../../../auth/domain/mobile_session.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../auth/domain/auth_failure.dart';
import '../../../auth/presentation/auth_error_localization.dart';

class MobileSessionsScreen extends ConsumerWidget {
  const MobileSessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final sessions = ref.watch(mobileSessionsProvider);
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surface
          : AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l10n.mobileSessionsTitle),
        showNotifications: false,
        showSupport: false,
      ),
      body: sessions.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (_, _) => AppStateView(
          compact: false,
          icon: Icons.error_outline,
          tone: AppStateTone.error,
          title: l10n.studentUiCheckConnectionRetry,
          actionLabel: l10n.mobileSessionsRetry,
          actionIcon: Icons.refresh,
          onAction: () => ref.invalidate(mobileSessionsProvider),
        ),
        data: (items) {
          final current = items.where((s) => s.isCurrent).toList();
          final others = items.where((s) => !s.isCurrent).toList();

          return RefreshIndicator(
            onRefresh: () async {
              await ref.refresh(mobileSessionsProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                FloatingGlassDock.clearance(context, spacing: 24),
              ),
              children: [
                if (items.isEmpty)
                  AppStateView(
                    icon: Icons.devices_outlined,
                    title: l10n.mobileSessionsEmpty,
                  ),

                if (current.isNotEmpty) ...[
                  _SessionSectionTitle(title: l10n.mobileSessionsCurrentDevice),
                  const SizedBox(height: 12),
                  for (final session in current)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SessionCard(session: session),
                    ),
                ],
                if (current.isNotEmpty && others.isNotEmpty)
                  const SizedBox(height: 12),
                if (others.isNotEmpty) ...[
                  _SessionSectionTitle(title: l10n.mobileSessionsOtherDevices),
                  const SizedBox(height: 12),
                  for (final session in others)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SessionCard(session: session),
                    ),
                ],
                const SizedBox(height: 16),

                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => _passwordAction(context, ref, all: false),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(
                    l10n.mobileSessionsLogoutOthers,
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 12),

                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: AppColors.errorContainer,
                    foregroundColor: AppColors.error,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => _passwordAction(context, ref, all: true),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(
                    l10n.mobileSessionsLogoutAll,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _passwordAction(
    BuildContext context,
    WidgetRef ref, {
    required bool all,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final password = await showDialog<String>(
      context: context,
      builder: (_) => _LogoutPasswordDialog(all: all),
    );
    if (password?.isNotEmpty != true || !context.mounted) return;
    try {
      final actions = ref.read(mobileSessionActionsProvider);
      if (all) {
        await actions.logoutAll(password!);
      } else {
        await actions.logoutOthers(password!);
      }
      if (context.mounted && all) Navigator.pop(context);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is AuthFailure
                  ? authFailureText(context, error)
                  : l10n.mobileSessionsActionFailed,
            ),
          ),
        );
      }
    }
  }
}

class _LogoutPasswordDialog extends StatefulWidget {
  const _LogoutPasswordDialog({required this.all});

  final bool all;

  @override
  State<_LogoutPasswordDialog> createState() => _LogoutPasswordDialogState();
}

class _LogoutPasswordDialogState extends State<_LogoutPasswordDialog> {
  // Keep the controller alive through the route's reverse transition.
  final _controller = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    final accent = widget.all ? colors.error : AppColors.primary;

    return AlertDialog(
      backgroundColor: dark
          ? colors.surfaceContainerHigh
          : AppColors.background,
      surfaceTintColor: Colors.transparent,
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      icon: Icon(Icons.logout_rounded, size: 32, color: accent),
      title: Text(
        widget.all
            ? l10n.mobileSessionsLogoutAll
            : l10n.mobileSessionsLogoutOthers,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      content: TextField(
        controller: _controller,
        obscureText: _obscurePassword,
        enableSuggestions: false,
        autocorrect: false,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: l10n.mobileSessionsPassword,
          suffixIcon: IconButton(
            tooltip: _obscurePassword ? l10n.studentUiShow : l10n.studentUiHide,
            onPressed: () => setState(() {
              _obscurePassword = !_obscurePassword;
            }),
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.studentUiCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
          ),
          onPressed: _controller.text.isEmpty
              ? null
              : () => Navigator.pop(context, _controller.text),
          child: Text(l10n.mobileSessionsConfirm),
        ),
      ],
    );
  }
}

class _SessionCard extends ConsumerWidget {
  const _SessionCard({required this.session});

  final MobileSession session;

  IconData get _deviceIcon {
    final type = session.clientType.toLowerCase();
    final name = session.deviceName.trim().toLowerCase();

    if (name == 'browser' || type == 'web') {
      return Icons.language_rounded;
    }

    return switch (type) {
      'ios' => Icons.phone_iphone_rounded,
      'android' => Icons.phone_android_rounded,
      'windows' || 'macos' || 'linux' => Icons.computer_rounded,
      _ => Icons.devices_outlined,
    };
  }

  String? _formatLastSeen(BuildContext context) {
    final at = session.lastSeenAt;
    if (at == null) return null;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final local = at.toLocal();
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final time = DateFormat.Hm(locale).format(local);
    if (DateUtils.isSameDay(local, now)) {
      return '${l10n.studentUiToday}, $time';
    }
    if (DateUtils.isSameDay(local, yesterday)) {
      return '${l10n.notificationsYesterday}, $time';
    }
    return DateFormat.yMMMd(locale).add_Hm().format(local);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    final seen = _formatLastSeen(context);

    return StudentGlassCard(
      color: dark ? colors.surfaceContainerHigh : null,
      borderColor: dark ? colors.outlineVariant : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_deviceIcon, color: AppColors.primary, size: 24),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.deviceName.isEmpty
                            ? l10n.authUnknownDevice
                            : session.deviceName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        [
                          session.clientType,
                          if (!session.isCurrent && seen != null) seen,
                        ].where((value) => value.isNotEmpty).join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),

                      if (session.isCurrent) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.mobileSessionsCurrent,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: dark
                                ? const Color(0xFF81C995)
                                : AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                if (session.isCurrent)
                  Icon(
                    Icons.verified_user_outlined,
                    color: dark ? const Color(0xFF81C995) : AppColors.success,
                    size: 24,
                  )
                else
                  IconButton(
                    tooltip: l10n.mobileSessionsRevoke,
                    icon: Icon(
                      Icons.logout_rounded,
                      color: colors.onSurfaceVariant,
                    ),
                    onPressed: () async {
                      try {
                        await ref
                            .read(mobileSessionActionsProvider)
                            .revoke(session.id);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                error is AuthFailure
                                    ? authFailureText(context, error)
                                    : l10n.mobileSessionsActionFailed,
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
              ],
            ),

            if (session.isCurrent && seen != null) ...[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: dark ? colors.outlineVariant : AppColors.divider,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.mobileSessionsLastActivity(seen),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SessionSectionTitle extends StatelessWidget {
  const _SessionSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700),
  );
}
