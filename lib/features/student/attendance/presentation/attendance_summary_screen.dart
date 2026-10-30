import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../schedule/application/schedule_references_controller.dart';
import '../../schedule/domain/schedule_references.dart';
import '../application/attendance_summary_provider.dart';
import '../domain/attendance_summary.dart';
import '../domain/attendance_summary_repository.dart';

class AttendanceSummaryScreen extends ConsumerWidget {
  const AttendanceSummaryScreen({super.key, required this.termIdEnc});
  final String termIdEnc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(myAttendanceSummaryProvider(termIdEnc));
    final references = ref.watch(scheduleReferencesProvider);
    return summary.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorState(
        error: error,
        onRetry: () => ref.invalidate(myAttendanceSummaryProvider(termIdEnc)),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () =>
            ref.refresh(myAttendanceSummaryProvider(termIdEnc).future),
        child: data.marked == 0 && data.absences.isEmpty
            ? ListView(
                key: const PageStorageKey('attendance-empty'),
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [SizedBox(height: 160), _EmptyState()],
              )
            : _SummaryContent(summary: data, references: references),
      ),
    );
  }
}

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary, required this.references});
  final MyAttendanceSummary summary;
  final AsyncValue<ScheduleReferences> references;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final names = references.value?.subjects ?? const <String, String>{};
    final referencesIncomplete =
        references.hasError ||
        references.value?.failed.contains(ScheduleReferenceKind.subjects) ==
            true;
    return ListView(
      key: const PageStorageKey('attendance-summary'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        _OverviewCard(summary: summary),
        const SizedBox(height: 20),
        Text(
          l10n.attendanceBySubject,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (referencesIncomplete) const _ReferenceNotice(),
        const SizedBox(height: 8),
        if (summary.subjects.isEmpty)
          Text(l10n.attendanceNoSubjectStats)
        else
          ...summary.subjects.map(
            (item) => _SubjectCard(
              item: item,
              name: names[item.subjectIdEnc] ?? l10n.attendanceUnknownSubject,
            ),
          ),
        const SizedBox(height: 20),
        Text(
          l10n.attendanceHistory,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (summary.absences.isEmpty)
          Text(l10n.attendanceNoHistory)
        else
          ...summary.absences.map(
            (item) => _HistoryCard(
              item: item,
              subjectName:
                  names[item.subjectIdEnc] ?? l10n.attendanceUnknownSubject,
            ),
          ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.summary});
  final MyAttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.attendanceOverall,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _Rate(label: l10n.attendanceRate, value: summary.ratePct),
                _Rate(
                  label: l10n.attendanceRateWithExcused,
                  value: summary.rateWithExcusedPct,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Metric(l10n.attendanceMarkedCount, summary.marked),
                _Metric(l10n.attendancePresentCount, summary.present),
                _Metric(l10n.attendanceLateCount, summary.late),
                _Metric(l10n.attendanceAbsentCount, summary.absent),
                _Metric(l10n.attendanceExcusedCount, summary.excused),
                _Metric(l10n.attendanceMadeUpCount, summary.madeUp),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Rate extends StatelessWidget {
  const _Rate({required this.label, required this.value});
  final String label;
  final double? value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 130,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value == null ? '—' : '${value!.round()}%',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        Text(label),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Chip(label: Text('$label: $value'));
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.item, required this.name});
  final SubjectAttendanceSummary item;
  final String name;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  item.marked == 0 ? '—' : '${item.ratePct.round()}%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: item.marked == 0 ? 0 : item.ratePct / 100,
              minHeight: 7,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 10),
            Text(
              '${l10n.attendanceMarkedCount}: ${item.marked}  ·  '
              '${l10n.attendanceLateCount}: ${item.late}  ·  '
              '${l10n.attendanceAbsentCount}: ${item.absent}',
            ),
          ],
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
    final l10n = AppLocalizations.of(context)!;
    final status = switch (item.status) {
      AttendanceRecordStatus.absent => l10n.attendanceStatusAbsent,
      AttendanceRecordStatus.late => l10n.attendanceStatusLate,
      AttendanceRecordStatus.excused => l10n.attendanceStatusExcused,
      AttendanceRecordStatus.present => l10n.attendanceStatusPresent,
      AttendanceRecordStatus.unknown => l10n.attendanceStatusUnknown,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        title: Text(subjectName, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(item.date)}'
              ' · ${l10n.attendanceWeek(item.weekNo)}',
            ),
            if (item.topicTitle != null) Text(item.topicTitle!),
          ],
        ),
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 105),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(status, textAlign: TextAlign.end),
              if (item.isMadeUp)
                Text(
                  l10n.attendanceMadeUp,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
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
    child: Text(AppLocalizations.of(context)!.attendanceReferencesPartial),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(
            Icons.insights_outlined,
            size: 56,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.attendanceEmptyTitle,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(l10n.attendanceEmptyMessage, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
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
