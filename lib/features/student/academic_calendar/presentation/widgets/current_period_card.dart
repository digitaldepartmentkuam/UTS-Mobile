import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../../../../shared/widgets/student_glass_card.dart';
import '../../domain/academic_calendar.dart';
import '../calendar_formatters.dart';

class CalendarPeriodCard extends StatelessWidget {
  const CalendarPeriodCard({
    super.key,
    required this.period,
    required this.calendar,
    required this.types,
    this.showProgress = false,
    this.showStatus = true,
    this.embedded = false,
  });
  final CalendarPeriod period;
  final AcademicCalendar calendar;
  final List<AcademicPeriodType> types;
  final bool showProgress;
  final bool showStatus;
  final bool embedded;
  static const _padding = 12.0;
  static const _cardGap = 8.0;
  static const _indicatorSize = 10.0;
  static const _indicatorTop = 4.0;
  static const _lineGap = 4.0;
  static const _metadataGap = 12.0;
  static const _gap = 8.0;

  void _details(BuildContext context, String name) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(name),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(calendarRangeLabel(context, period)),
            Text(l10n.acDays(period.days)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = calendarDay(DateTime.now());
    final current = period.contains(today);
    final color = periodColor(period.type, types);
    final name = periodName(context, period.type, types);
    final term = calendar.terms.where((t) => t.id == period.termId).firstOrNull;
    final status = current
        ? l10n.acCurrent
        : period.end.isBefore(today)
        ? l10n.acPast
        : l10n.acUpcoming;
    final body = InkWell(
      onTap: () => _details(context, name),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          embedded ? 16 : _padding,
          embedded ? 10 : _padding,
          embedded ? 8 : _padding,
          embedded ? 10 : _padding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    top: _indicatorTop,
                    right: _gap,
                  ),
                  child: Icon(Icons.circle, size: _indicatorSize, color: color),
                ),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: _lineGap),
            Text(
              showStatus
                  ? '$status · ${calendarRangeLabel(context, period)}'
                  : calendarRangeLabel(context, period),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            Wrap(
              spacing: _metadataGap,
              runSpacing: _lineGap,
              children: [
                Text(l10n.acDays(period.days)),
                if (period.termId == null) Text(l10n.acNoTerm),
                if (term != null)
                  Text(
                    l10n.acSemester(localizedNumber(context, term.semester)),
                  ),
              ],
            ),
            if (current && term != null)
              for (final week in term.weeks.where((w) => w.contains(today)))
                Text(l10n.acWeek(localizedNumber(context, week.number))),
            if (showProgress && current) ...[
              const SizedBox(height: _gap),
              Text(l10n.acRemaining(period.remaining(today))),
              const SizedBox(height: _gap),
              LinearProgressIndicator(
                value: period.progress(today),
                color: color,
                backgroundColor: AppColors.outline,
                semanticsLabel: name,
              ),
            ],
          ],
        ),
      ),
    );
    if (embedded) return body;
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: _cardGap),
      color: current ? AppColors.primaryContainer.withValues(alpha: .65) : null,
      child: body,
    );
  }
}
