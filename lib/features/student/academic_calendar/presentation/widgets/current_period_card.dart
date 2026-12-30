import 'package:material_ui/material_ui.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';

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
            if (showProgress && current) ...[
              const SizedBox(height: _gap),
              _PeriodTimeline(period: period, today: today, color: color),
            ] else if (period.start.isAfter(today)) ...[
              const SizedBox(height: _lineGap),
              Text(
                l10n.acStartsIn(
                  l10n.acDays(period.start.difference(today).inDays),
                ),
                style: const TextStyle(color: AppColors.textSecondary),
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

class _PeriodTimeline extends StatelessWidget {
  const _PeriodTimeline({
    required this.period,
    required this.today,
    required this.color,
  });

  final CalendarPeriod period;
  final DateTime today;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final span = period.end.difference(period.start).inDays;
    final fraction = span == 0
        ? 0.5
        : today.difference(period.start).inDays / span;
    final position = Alignment(fraction.clamp(0.0, 1.0) * 2 - 1, 0);
    final style = Theme.of(context).textTheme.labelMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: position,
          child: Text(
            '${context.l10n.acToday} · ${calendarDateLabel(context, today)}',
            style: style?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 4),
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(
                  colors: [Color.lerp(color, Colors.white, .55)!, color],
                ),
              ),
            ),
            Align(
              alignment: position,
              child: Container(
                key: const Key('period-today-marker'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                calendarDateLabel(context, period.start),
                style: style,
              ),
            ),
            Expanded(
              child: Text(
                calendarDateLabel(context, period.end),
                textAlign: TextAlign.end,
                style: style,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
