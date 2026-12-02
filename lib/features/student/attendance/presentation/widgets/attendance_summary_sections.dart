part of '../attendance_summary_screen.dart';

class _AttendanceSection extends StatelessWidget {
  const _AttendanceSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    child: ExpansionTile(
      key: PageStorageKey('attendance-section-$title'),
      initiallyExpanded: false,
      tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.primary,
      leading: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .55,
          ),
          child: SingleChildScrollView(
            key: PageStorageKey('attendance-content-$title'),
            primary: false,
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.item, required this.name});
  final SubjectAttendanceSummary item;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -2),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        onTap: () => _showAttendanceDetails(context, name, [
          '${l10n.attendanceMarkedCount}: ${item.marked}',
          '${l10n.attendancePresentCount}: ${item.present}',
          '${l10n.attendanceLateCount}: ${item.late}',
          '${l10n.attendanceAbsentCount}: ${item.absent}',
          '${l10n.attendanceExcusedCount}: ${item.excused}',
          '${l10n.attendanceMadeUpCount}: ${item.madeUp}',
        ]),
        title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${l10n.attendanceMarkedCount}: ${item.marked}  ·  '
          '${l10n.attendanceLateCount}: ${item.late}  ·  '
          '${l10n.attendanceAbsentCount}: ${item.absent}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          item.marked == 0 ? '—' : '${item.ratePct.round()}%',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, required this.subjectName});
  final AttendanceHistoryRecord item;
  final String subjectName;
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = switch (item.status) {
      AttendanceRecordStatus.absent => l10n.attendanceStatusAbsent,
      AttendanceRecordStatus.late => l10n.attendanceStatusLate,
      AttendanceRecordStatus.excused => l10n.attendanceStatusExcused,
      AttendanceRecordStatus.present => l10n.attendanceStatusPresent,
      AttendanceRecordStatus.unknown => l10n.attendanceStatusUnknown,
    };
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _showAttendanceDetails(context, subjectName, [
          DateFormat.yMMMd(Localizations.localeOf(context).toString())
              .format(item.date),
          l10n.attendanceWeek(item.weekNo),
          status,
          if (item.isMadeUp) l10n.attendanceMadeUp,
          if (item.topicTitle != null) item.topicTitle!,
        ]),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subjectName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(item.date)}'
                      ' · ${l10n.attendanceWeek(item.weekNo)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (item.topicTitle != null)
                      Text(
                        item.topicTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      status,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (item.isMadeUp)
                    Text(
                      l10n.attendanceMadeUp,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferenceNotice extends StatelessWidget {
  const _ReferenceNotice();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(context.l10n.attendanceReferencesPartial),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = error is AttendanceSummaryFailure
        ? error as AttendanceSummaryFailure
        : null;
    final message = switch (failure?.kind) {
      AttendanceSummaryFailureKind.unauthorized =>
        l10n.attendanceSummaryUnauthorized,
      AttendanceSummaryFailureKind.forbidden => l10n.attendanceSummaryForbidden,
      AttendanceSummaryFailureKind.invalid => l10n.attendanceSummaryInvalid,
      _ => l10n.attendanceSummaryNetwork,
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              failure?.kind == AttendanceSummaryFailureKind.unauthorized ||
                      failure?.kind == AttendanceSummaryFailureKind.forbidden
                  ? Icons.lock_outline
                  : Icons.cloud_off_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

void _showAttendanceDetails(
  BuildContext context,
  String title,
  List<String> details,
) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: SelectableText(title),
      content: SelectableText(details.join('\n\n')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.studentUiClose),
        ),
      ],
    ),
  );
}
