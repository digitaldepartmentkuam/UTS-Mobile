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
  });
  final CalendarPeriod period;
  final AcademicCalendar calendar;
  final List<AcademicPeriodType> types;
  static const _padding = 12.0;
  static const _gap = 8.0;
  static const _lineGap = 4.0;
  static const _indicatorSize = 8.0;
  static const _metadataGap = 12.0;
  static const _progressHeight = 6.0;
  static const _progressRadius = BorderRadius.all(
    Radius.circular(_progressHeight),
  );
  static const _currentSurfaceOpacity = .62;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = calendarDay(DateTime.now());
    final current = period.contains(today);
    final completed = period.end.isBefore(today);
    final color = periodColor(period.type, types);
    final name = periodName(context, period.type, types);
    final term = calendar.terms.where((t) => t.id == period.termId).firstOrNull;
    final theme = Theme.of(context).textTheme;
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: _gap),
      color: current
          ? AppColors.primaryContainer.withValues(alpha: _currentSurfaceOpacity)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(_padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: _lineGap, right: _gap),
                  child: Icon(Icons.circle, size: _indicatorSize, color: color),
                ),
                Expanded(
                  child: Text(
                    name,
                    style: (current ? theme.titleSmall : theme.bodyMedium)
                        ?.copyWith(
                          color: completed
                              ? AppColors.textSecondary
                              : AppColors.text,
                          fontWeight: current
                              ? FontWeight.w700
                              : completed
                              ? FontWeight.w500
                              : FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: _lineGap),
            Text(
              calendarRangeLabel(context, period),
              style: theme.bodyMedium?.copyWith(
                color: current
                    ? AppColors.primaryText
                    : AppColors.textSecondary,
                fontWeight: current ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (current) ...[
              const SizedBox(height: _gap),
              LinearProgressIndicator(
                value: period.progress(today),
                color: color,
                backgroundColor: AppColors.outline,
                minHeight: _progressHeight,
                borderRadius: _progressRadius,
                semanticsLabel: name,
              ),
            ],
            const SizedBox(height: _gap),
            DefaultTextStyle(
              style: (theme.bodySmall ?? const TextStyle()).copyWith(
                color: AppColors.textSecondary,
              ),
              child: Wrap(
                spacing: _metadataGap,
                runSpacing: _lineGap,
                children: [
                  if (current)
                    Text(
                      l10n.acRemaining(period.remaining(today)),
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (current && term != null)
                    for (final week in term.weeks.where(
                      (w) => w.contains(today),
                    ))
                      Text(l10n.acWeek(localizedNumber(context, week.number))),
                  if (term != null)
                    Text(
                      l10n.acSemester(localizedNumber(context, term.semester)),
                    ),
                  Text(l10n.acDays(period.days)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
