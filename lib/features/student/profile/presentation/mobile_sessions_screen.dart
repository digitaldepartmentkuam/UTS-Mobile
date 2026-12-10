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
      appBar: UniversalAppBar(title: Text(l10n.mobileSessionsTitle)),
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
        data: (items) => RefreshIndicator(
          onRefresh: () async => ref.refresh(mobileSessionsProvider.future),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              FloatingGlassDock.clearance(context),
            ),
            children: [
              if (items.isEmpty)
                AppStateView(
                  icon: Icons.devices_outlined,
                  title: l10n.mobileSessionsEmpty,
                ),
              for (final session in items) _SessionCard(session: session),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => _passwordAction(context, ref, all: false),
                child: Text(l10n.mobileSessionsLogoutOthers),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () => _passwordAction(context, ref, all: true),
                child: Text(l10n.mobileSessionsLogoutAll),
              ),
            ],
          ),
        ),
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(
        widget.all
            ? l10n.mobileSessionsLogoutAll
            : l10n.mobileSessionsLogoutOthers,
      ),
      content: TextField(
        controller: _controller,
        obscureText: true,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.mobileSessionsPassword),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.calendarClose),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.mobileSessionsConfirm),
        ),
      ],
    );
  }
}

class _SessionCard extends ConsumerWidget {
  const _SessionCard({required this.session});
  final MobileSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final seen = session.lastSeenAt?.toLocal().toString().split('.').first;
    return Card(
      child: ListTile(
        leading: Icon(
          session.clientType == 'iOS'
              ? Icons.phone_iphone
              : Icons.phone_android,
        ),
        title: Text(
          session.deviceName.isEmpty
              ? context.l10n.authUnknownDevice
              : session.deviceName,
        ),
        subtitle: Text(
          [
            session.clientType,
            if (session.isCurrent) l10n.mobileSessionsCurrent,
            ?seen,
          ].where((value) => value.isNotEmpty).join(' • '),
        ),
        trailing: session.isCurrent
            ? null
            : IconButton(
                tooltip: l10n.mobileSessionsRevoke,
                icon: const Icon(Icons.logout),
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
      ),
    );
  }
}
