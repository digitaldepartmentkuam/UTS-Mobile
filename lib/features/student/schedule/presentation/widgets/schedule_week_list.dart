import '../../domain/exam_session.dart';

import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class ScheduleDayGroup {
  const ScheduleDayGroup({required this.date, required this.sessions});

  final DateTime date;
  final List<TimetableSession> sessions;
}

List<ScheduleDayGroup> groupSessionsByServerDates(
  List<DateTime> dates,
  List<TimetableSession> sessions,
) {
  final groups = <ScheduleDayGroup>[];
  for (final date in dates) {
    final lessons =
        sessions
            .where((session) => _sameDay(session.date, date))
            .toList(growable: false)
          ..sort(
            (left, right) =>
                formatClockTime(left.slot.startTime)
                    .compareTo(formatClockTime(right.slot.startTime)),
          );
    if (lessons.isNotEmpty) {
      groups.add(ScheduleDayGroup(date: date, sessions: lessons));
    }
  }
  return groups;
}

bool sessionMatchesServerDate(TimetableSession session, List<DateTime> dates) =>
    dates.any((date) => _sameDay(session.date, date));

bool _sameDay(DateTime left, DateTime right) =>
    left.year == right.year &&
    left.month == right.month &&
    left.day == right.day;

class ScheduleWeekListSliver extends StatelessWidget {
  const ScheduleWeekListSliver({
    super.key,
    required this.groups,
    required this.references,
    required this.onLessonTap,
  });

  final List<ScheduleDayGroup> groups;
  final AsyncValue<ScheduleReferences> references;
  final ValueChanged<TimetableSession> onLessonTap;

  @override
  Widget build(BuildContext context) => SliverList.builder(
    itemCount: groups.length,
    itemBuilder: (context, index) => _DayCard(
      key: ValueKey(
        'schedule-day-card-${groups[index].date.toIso8601String().replaceFirst('Z', '')}',
      ),
      group: groups[index],
      references: references,
      onLessonTap: onLessonTap,
    ),
  );
}

class _DayCard extends StatefulWidget {
  const _DayCard({
    super.key,
    required this.group,
    required this.references,
    required this.onLessonTap,
  });

  final ScheduleDayGroup group;
  final AsyncValue<ScheduleReferences> references;
  final ValueChanged<TimetableSession> onLessonTap;

  @override
  State<_DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<_DayCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final l10n = context.l10n;
    final total = group.sessions.length;
    final exams = group.sessions.whereType<ExamSession>().length;
    final count = exams == 0
        ? l10n.scheduleLessonCount(total)
        : exams == total
        ? l10n.scheduleExamCount(total)
        : l10n.scheduleEventCount(total);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final weekday = DateFormat('EEEE', locale).format(group.date);
    final weekdayLabel = weekday.isEmpty
        ? weekday
        : weekday[0].toUpperCase() + weekday.substring(1);
    final day = DateFormat('d MMMM', locale).format(group.date);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: StudentGlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            '$weekdayLabel · $day',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: dark
                                  ? theme.colorScheme.onSurface
                                  : AppColors.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            count,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: dark
                                  ? theme.colorScheme.onSurfaceVariant
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? .5 : 0,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: AppColors.divider,
                  ),
                  LessonRows(
                    sessions: group.sessions,
                    references: widget.references,
                    onLessonTap: widget.onLessonTap,
                  ),
                ],
              ),
              secondChild: const SizedBox(width: double.infinity),
              crossFadeState: _expanded
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              sizeCurve: Curves.easeInOut,
            ),
          ],
        ),
      ),
    );
  }
}
