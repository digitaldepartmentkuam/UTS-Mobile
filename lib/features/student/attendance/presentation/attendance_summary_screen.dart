import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AttendanceSummaryScreen extends ConsumerWidget {
  const AttendanceSummaryScreen({
    super.key,
    required this.termIdEnc,
    this.terms = const [],
    this.onTermSelected,
    this.isChangingTerm = false,
    this.changeError,
  });

  final String termIdEnc;
  final List<AcademicTerm> terms;
  final ValueChanged<AcademicTerm>? onTermSelected;
  final bool isChangingTerm;
  final String? changeError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(myAttendanceSummaryProvider(termIdEnc));
    final references = ref.watch(scheduleReferencesProvider);
    return Column(
      children: [
        if (terms.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: StudentGlassCard(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.scheduleSemester,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0x9E111111),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      key: ValueKey('attendance-term-$termIdEnc'),
                      initialValue: termIdEnc,
                      isExpanded: true,
                      dropdownColor: Colors.white,
                      iconEnabledColor: AppColors.primary,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: .78),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0x1A111111),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      items: terms
                          .map(
                            (term) => DropdownMenuItem(
                              value: term.idEnc,
                              child: Text(studentTermName(context, term.name)),
                            ),
                          )
                          .toList(),
                      onChanged: isChangingTerm || onTermSelected == null
                          ? null
                          : (id) {
                              final term = terms
                                  .where((item) => item.idEnc == id)
                                  .firstOrNull;
                              if (term != null) onTermSelected!(term);
                            },
                    ),
                    if (changeError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          studentWeekError(context, changeError!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: summary.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _ErrorState(
              error: error,
              onRetry: () =>
                  ref.invalidate(myAttendanceSummaryProvider(termIdEnc)),
            ),
            data: (data) => RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(myAttendanceSummaryProvider(termIdEnc).future),
              child: _SummaryContent(summary: data, references: references),
            ),
          ),
        ),
      ],
    );
  }
}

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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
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

class _AttendanceScoreCard extends StatefulWidget {
  const _AttendanceScoreCard({required this.summary});

  final MyAttendanceSummary summary;

  @override
  State<_AttendanceScoreCard> createState() => _AttendanceScoreCardState();
}

class _AttendanceScoreCardState extends State<_AttendanceScoreCard> {
  static const _colors = [
    AppColors.primary,
    Color(0xFFB7791F),
    Color(0xFFB42318),
    Color(0xFF718096),
  ];

  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final counts = [
      widget.summary.present,
      widget.summary.late,
      widget.summary.absent,
      widget.summary.excused,
    ];
    final labels = [
      l10n.attendancePresentCount,
      l10n.attendanceLateCount,
      l10n.attendanceAbsentCount,
      l10n.attendanceExcusedCount,
    ];
    final total = counts.fold<int>(0, (sum, count) => sum + count);
    final percent = total == 0 ? null : counts[_selected] / total * 100;
    final segments = List.generate(
      4,
      (index) => (counts[index], _colors[index]),
    );

    return StudentGlassCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          children: [
            Text(
              l10n.attendanceRate,
              style: const TextStyle(
                color: Color(0xFF111111),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 156,
              height: 156,
              child: GestureDetector(
                key: const Key('attendance-ring'),
                onTapDown: (details) {
                  if (total == 0) return;
                  final position = details.localPosition - const Offset(78, 78);
                  final radius = position.distance;
                  if (radius < 53 || radius > 78) return;
                  final angle =
                      (math.atan2(position.dy, position.dx) +
                          math.pi / 2 +
                          2 * math.pi) %
                      (2 * math.pi);
                  var boundary = 0.0;
                  for (var index = 0; index < counts.length; index++) {
                    boundary += 2 * math.pi * counts[index] / total;
                    if (angle <= boundary) {
                      setState(() => _selected = index);
                      break;
                    }
                  }
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CustomPaint(
                        painter: _AttendanceRingPainter(segments, _selected),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          percent == null ? '—' : '${percent.round()}%',
                          key: const Key('attendance-category-percent'),
                          style: TextStyle(
                            color: _colors[_selected],
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          labels[_selected],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0x9E111111),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var row = 0; row < 2; row++) ...[
              Row(
                children: [
                  for (var column = 0; column < 2; column++) ...[
                    if (column > 0) const SizedBox(width: 12),
                    Expanded(
                      child: _LegendItem(
                        label: labels[row * 2 + column],
                        count: counts[row * 2 + column],
                        color: _colors[row * 2 + column],
                        selected: _selected == row * 2 + column,
                        onTap: () =>
                            setState(() => _selected = row * 2 + column),
                      ),
                    ),
                  ],
                ],
              ),
              if (row == 0) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? color.withValues(alpha: .10) : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? const Color(0xFF111111)
                      : const Color(0x9E111111),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AttendanceRingPainter extends CustomPainter {
  const _AttendanceRingPainter(this.segments, this.selected);

  final List<(int, Color)> segments;
  final int selected;

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<int>(0, (sum, segment) => sum + segment.$1);
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 8,
    );
    final track = Paint()
      ..color = const Color(0x14111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13;
    canvas.drawArc(rect, 0, 2 * 3.141592653589793, false, track);
    if (total == 0) return;

    var start = -3.141592653589793 / 2;
    for (var index = 0; index < segments.length; index++) {
      final (count, color) = segments[index];
      if (count <= 0) continue;
      final sweep = 2 * 3.141592653589793 * count / total;
      final gap = (sweep * .18).clamp(0.0, .045);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = index == selected ? 17 : 13
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, start + gap / 2, sweep - gap, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _AttendanceRingPainter oldDelegate) {
    if (selected != oldDelegate.selected) return true;
    for (var i = 0; i < segments.length; i++) {
      if (segments[i] != oldDelegate.segments[i]) return true;
    }
    return false;
  }
}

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
          color: Color(0xFF111111),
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
          DateFormat.yMMMd(
            Localizations.localeOf(context).toString(),
          ).format(item.date),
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
                        color: Color(0x9E111111),
                      ),
                    ),
                    if (item.topicTitle != null)
                      Text(
                        item.topicTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0x9E111111),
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
