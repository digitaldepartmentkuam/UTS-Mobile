import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/admissions_draft_providers.dart';
import '../domain/admissions_draft.dart';
import '../../account/presentation/activation_screen.dart';

String admissionStatusLabel(AppLocalizations l, String status) =>
    switch (status) {
      'submitted' => l.admissionSubmitted,
      'rejected' => l.admissionRejected,
      'accepted' => l.admissionAccepted,
      'awaiting_contact' => l.admissionAccepted,
      'enrolled' => l.admissionEnrolled,
      _ => status,
    };

enum AdmissionVisualTone { success, waiting, rejected }

AdmissionVisualTone admissionVisualTone(String status) => switch (status) {
  'rejected' => AdmissionVisualTone.rejected,
  'submitted' => AdmissionVisualTone.waiting,
  'accepted' || 'awaiting_contact' || 'enrolled' => AdmissionVisualTone.success,
  _ => AdmissionVisualTone.waiting,
};

IconData admissionStatusIcon(String status) =>
    switch (admissionVisualTone(status)) {
      AdmissionVisualTone.rejected => Icons.close_rounded,
      AdmissionVisualTone.waiting => Icons.schedule_outlined,
      AdmissionVisualTone.success => Icons.check_circle_outline_rounded,
    };

Color admissionStatusAccent(AdmissionVisualTone tone) => switch (tone) {
  AdmissionVisualTone.rejected => AppColors.error,
  AdmissionVisualTone.waiting => AppColors.warning,
  AdmissionVisualTone.success => AppColors.success,
};

Color admissionStatusContainer(AdmissionVisualTone tone) => switch (tone) {
  AdmissionVisualTone.rejected => AppColors.errorContainer,
  AdmissionVisualTone.waiting => AppColors.warningContainer,
  AdmissionVisualTone.success => AppColors.successContainer,
};

String admissionFailureText(AppLocalizations l, Object? failure) {
  if (failure is! SubmissionFailure) return l.admissionNetwork;
  if (failure.status == 400 && failure.code == 'iin_invalid') {
    return l.studentUiInvalidIin;
  }
  return switch (failure.status) {
    400 => l.admissionBadFields,
    404 => l.admissionMissing,
    409 => l.admissionConflict,
    429 => [
      l.admissionRate,
      if (failure.retryAfter != null)
        Duration(seconds: failure.retryAfter!).toString().split('.').first,
    ].join(' '),
    503 => l.admissionUnavailable,
    _ => l.admissionNetwork,
  };
}

/// Readable server state of one submitted application.
class ApplicationStatusScreen extends ConsumerStatefulWidget {
  const ApplicationStatusScreen({required this.number, super.key});
  final String number;

  @override
  ConsumerState<ApplicationStatusScreen> createState() =>
      _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState
    extends ConsumerState<ApplicationStatusScreen>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _busy = false;
  Object? _failure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  ServerApplication? _entry(AdmissionsDraft? draft) {
    if (draft == null) return null;
    for (final entry in draft.history) {
      if (entry.number == widget.number) return entry;
    }
    return null;
  }

  Future<void> _reload() async {
    if (_busy) return;
    _busy = true;
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      await ref.read(admissionsDraftProvider.notifier).refresh(widget.number);
    } catch (error) {
      if (mounted) setState(() => _failure = error);
    } finally {
      _busy = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final draft = ref.watch(admissionsDraftProvider).asData?.value;
    final entry = _entry(draft);
    final canRestart =
        !_loading &&
        _failure == null &&
        entry?.status == 'rejected' &&
        draft != null &&
        draft.pending == null &&
        draft.history.isNotEmpty &&
        draft.history.first.number == entry!.number;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l.admissionApplicationsHistory),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: _GlassIconButton(
                tooltip: l.retry,
                icon: Icons.refresh_rounded,
                onPressed: _loading ? null : _reload,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading)
            const LinearProgressIndicator(
              color: AppColors.primary,
              minHeight: 2,
              backgroundColor: AppColors.primaryContainer,
            ),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                FloatingGlassDock.clearance(context),
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (entry == null)
                          _Notice(
                            icon: Icons.assignment_outlined,
                            text: _failure == null
                                ? l.admissionDraftLoadError
                                : admissionFailureText(l, _failure),
                            action: l.retry,
                            onAction: _reload,
                          )
                        else ...[
                          if (_failure != null)
                            _Notice(
                              icon: Icons.error_outline_rounded,
                              text: admissionFailureText(l, _failure),
                              action: l.retry,
                              onAction: _reload,
                            ),
                          _StatusCard(entry: entry),
                          if (!_loading &&
                              _failure == null &&
                              entry.canActivate &&
                              !entry.isActivated)
                            _ActionTile(
                              icon: Icons.lock_open_outlined,
                              title: context.l10n.admissionActivationTitle,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ActivationScreen(
                                    number: entry.number,
                                    token: entry.applicationToken,
                                  ),
                                ),
                              ),
                            ),
                          if (canRestart)
                            _ActionTile(
                              icon: Icons.edit_outlined,
                              title: l.admissionRestart,
                              onTap: () => Navigator.pop(context, 'edit'),
                            ),
                          _ActionTile(
                            icon: Icons.support_agent_outlined,
                            title: l.contactsTitle,
                            onTap: () => Navigator.pop(context, 'contacts'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.entry});
  final ServerApplication entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final message = switch (entry.status) {
      'accepted' || 'awaiting_contact' => l.admissionAwaitFeedback,
      'rejected' => l.admissionRejectedBody,
      _ => null,
    };
    final submitted = entry.submittedAt;
    final updated = entry.updatedAt;
    final showUpdated =
        updated != null &&
        (submitted == null ||
            updated.toUtc().difference(submitted.toUtc()).inSeconds.abs() > 1);
    final accent = admissionStatusAccent(admissionVisualTone(entry.status));
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: admissionStatusContainer(
                        admissionVisualTone(entry.status),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      admissionStatusIcon(entry.status),
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      admissionStatusLabel(l, entry.status),
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '№ ${entry.number}',
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.left,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.primaryText,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                if (entry.program.isNotEmpty) ...[
                  _MetaLine(label: l.applicationProgram, value: entry.program),
                  const SizedBox(height: 4),
                ],
                if (submitted != null)
                  _MetaLine(
                    label: l.applicationCreatedAt,
                    value: _dateTime(context, submitted),
                  ),
                if (showUpdated) ...[
                  const SizedBox(height: 4),
                  _MetaLine(
                    label: l.admissionUpdated,
                    value: _dateTime(context, updated),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: StudentGlassCard(
      child: _IslandHeader(icon: icon, title: title, onTap: onTap),
    ),
  );
}

class _IslandHeader extends StatelessWidget {
  const _IslandHeader({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          _MiniBadge(icon),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.left,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.primary, size: 22),
        ],
      ),
    ),
  );
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, size: 18, color: AppColors.primary),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    required this.action,
    required this.onAction,
  });
  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: StudentGlassCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MiniBadge(icon),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onAction,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(action),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$label  ',
          style: const TextStyle(
            fontSize: 13,
            height: 1.3,
            color: AppColors.textSecondary,
          ),
        ),
        TextSpan(
          text: value,
          style: const TextStyle(
            fontSize: 13,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
      ],
    ),
  );
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.glassSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.glassBorder),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onPressed,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Tooltip(
          message: tooltip,
          child: Icon(
            icon,
            color: onPressed == null
                ? AppColors.textDisabled
                : AppColors.primary,
            size: 20,
          ),
        ),
      ),
    ),
  );
}

String _dateTime(BuildContext context, DateTime value) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .add_Hm()
        .format(value.toLocal());
