part of '../attendance_summary_screen.dart';

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({
    required this.summary,
    required this.references,
    required this.termName,
  });
  final String? termName;
  final MyAttendanceSummary summary;
  final AsyncValue<ScheduleReferences> references;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = references.value?.subjects ?? const <String, String>{};
    final referencesIncomplete =
        references.hasError ||
        references.value?.failed.contains(ScheduleReferenceKind.subjects) ==
            true;
    return ListView(
      key: const PageStorageKey('attendance-summary'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: [
        _AttendanceScoreCard(summary: summary, termName: termName),
        const SizedBox(height: 10),
        _AttendanceSection(
          title: l10n.attendanceBySubject,
          icon: Icons.menu_book_outlined,
          childrenPadding: EdgeInsets.zero,
          children: [
            if (referencesIncomplete)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: _ReferenceNotice(),
              ),
            if (summary.subjects.isEmpty)
              AppStateView(
                icon: Icons.inbox_outlined,
                title: l10n.attendanceNoSubjectStats,
              )
            else
              ...ListTile.divideTiles(
                color: AppColors.outline,
                tiles: summary.subjects.map(
                  (item) => _SubjectCard(
                    item: item,
                    name:
                        names[item.subjectIdEnc] ??
                        l10n.attendanceUnknownSubject,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _HistoryList(
          key: ValueKey(summary.termIdEnc),
          records: summary.absences,
          names: names,
        ),
      ],
    );
  }
}
