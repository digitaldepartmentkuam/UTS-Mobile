part of '../attendance_summary_screen.dart';

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary, required this.references});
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
        _AttendanceScoreCard(summary: summary),
        const SizedBox(height: 10),
        _AttendanceSection(
          title: l10n.attendanceBySubject,
          icon: Icons.menu_book_outlined,
          children: [
            if (referencesIncomplete) const _ReferenceNotice(),
            if (summary.subjects.isEmpty)
              Text(l10n.attendanceNoSubjectStats)
            else
              ...summary.subjects.map(
                (item) => _SubjectCard(
                  item: item,
                  name:
                      names[item.subjectIdEnc] ?? l10n.attendanceUnknownSubject,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _AttendanceSection(
          title: l10n.attendanceHistory,
          icon: Icons.history_outlined,
          children: [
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
        ),
      ],
    );
  }
}
