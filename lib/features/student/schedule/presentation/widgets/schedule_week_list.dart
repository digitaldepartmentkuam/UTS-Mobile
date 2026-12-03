import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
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
                left.slot.startTime.compareTo(right.slot.startTime),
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
        'schedule-day-card-${groups[index].date.toIso8601String()}',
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
    final locale = Localizations.localeOf(context).toLanguageTag();
    final weekday = DateFormat('EEEE', locale).format(group.date);
    final day = DateFormat('d MMMM', locale).format(group.date);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowSubtle,
              blurRadius: 16,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .58),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: .78)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: .11),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              Icons.calendar_today_outlined,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  weekday[0].toUpperCase() +
                                      weekday.substring(1),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                Text(
                                  day,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            l10n.scheduleLessonCount(group.sessions.length),
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _expanded ? Icons.expand_less : Icons.expand_more,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    firstChild: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        children: [
                          for (final session in group.sessions)
                            LessonCard(
                              session: session,
                              references: widget.references,
                              onTap: () => widget.onLessonTap(session),
                            ),
                        ],
                      ),
                    ),
                    secondChild: const SizedBox(width: double.infinity),
                    crossFadeState: _expanded
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    duration: const Duration(milliseconds: 220),
                    sizeCurve: Curves.easeInOut,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
