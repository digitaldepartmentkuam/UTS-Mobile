part of '../schedule_screen.dart';

class _LoadingView extends StatelessWidget {
  const _LoadingView({super.key});
  @override
  Widget build(BuildContext context) =>
      AppStateView.loading(title: context.l10n.scheduleLoading, compact: false);
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.message, this.error = false, this.action});
  final String message;
  final bool error;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    decoration: BoxDecoration(
      color: error ? AppColors.errorContainer : AppColors.primaryContainer,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(
          error ? Icons.error_outline : Icons.info_outline,
          color: error ? AppColors.error : AppColors.primary,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
        if (action != null)
          TextButton(
            onPressed: action,
            child: Text(context.l10n.studentUiRetry),
          ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => AppStateView(
    compact: false,
    scrollable: false,
    icon: icon,
    title: title,
    description: message,
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    super.key,
    required this.statusCode,
    required this.onRetry,
  });
  final int? statusCode;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final forbidden = statusCode == 403;
    final badRequest = statusCode == 400;
    final unavailable = (statusCode ?? 0) >= 500;
    final l10n = context.l10n;
    return AppStateView(
      compact: false,
      tone: AppStateTone.error,
      icon: forbidden
          ? Icons.lock_outline
          : badRequest
          ? Icons.event_busy_outlined
          : Icons.cloud_off_outlined,
      title: forbidden
          ? l10n.studentUiScheduleForbidden
          : badRequest
          ? l10n.studentUiWeekUnavailable
          : unavailable
          ? l10n.studentUiServerUnavailable
          : l10n.studentUiScheduleLoadFailed,
      description: forbidden
          ? l10n.studentUiScheduleHttpForbidden
          : badRequest
          ? l10n.studentUiScheduleHttpInvalid
          : unavailable
          ? null
          : l10n.studentUiCheckConnectionRetry,
      actionLabel: l10n.studentUiRetry,
      actionIcon: Icons.refresh,
      onAction: onRetry,
    );
  }
}
