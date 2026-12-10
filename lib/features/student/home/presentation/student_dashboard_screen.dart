import 'editable_dashboard_services.dart';

import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import '../application/upcoming_sessions.dart';
import '../../academic_calendar/presentation/academic_calendar_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_details_sheet.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_week_list.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class StudentDashboardScreen extends ConsumerWidget {
  const StudentDashboardScreen({
    super.key,
    required this.openSchedule,
    required this.openSyllabus,
    required this.openCurriculum,
    this.openAcademicCalendar,
  });
  final ValueChanged<ScheduleSection> openSchedule;
  final VoidCallback openSyllabus;
  final VoidCallback openCurriculum;
  final VoidCallback? openAcademicCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final schedule = ref.watch(currentScheduleProvider);
    final references = ref.watch(scheduleReferencesProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l10n.studentHomeTab)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final futures = <Future<Object?>>[
              ref.refresh(currentScheduleProvider.future),
            ];
            final refs = ref.read(scheduleReferencesProvider);
            if (refs.hasError || refs.value?.failed.isNotEmpty == true) {
              futures.add(
                ref.read(scheduleReferencesProvider.notifier).reload(),
              );
            }
            await Future.wait(futures);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            key: const PageStorageKey<String>('student-dashboard-scroll'),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          heightFactor: 1,
                          child: Text(
                            l10n.studentUniversityServices,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      EditableDashboardServices(
                        modules: [
                          DashboardModule(
                            l10n.scheduleTitle,
                            Icons.calendar_month_outlined,
                            () => openSchedule(ScheduleSection.lessons),
                          ),
                          DashboardModule(
                            l10n.studentMyAttendance,
                            Icons.fact_check_outlined,
                            () => openSchedule(ScheduleSection.attendance),
                          ),
                          DashboardModule(
                            l10n.studentUiSyllabusModule,
                            Icons.menu_book_outlined,
                            openSyllabus,
                          ),
                          DashboardModule(
                            l10n.studentUiCurriculum,
                            Icons.account_tree_outlined,
                            openCurriculum,
                          ),
                          DashboardModule(
                            l10n.acTitle,
                            Icons.date_range_outlined,
                            openAcademicCalendar ??
                                () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const AcademicCalendarScreen(),
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    overflowAlignment: OverflowBarAlignment.end,
                    spacing: 8,
                    children: [
                      Text(
                        l10n.studentUpcomingLessons,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => openSchedule(ScheduleSection.lessons),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: Text(l10n.studentAllLessons),
                      ),
                    ],
                  ),
                ),
              ),
              schedule.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (_, _) => SliverToBoxAdapter(
                  child: _Message(
                    text: l10n.studentScheduleUnavailable,
                    onRetry: () {
                      ref.invalidate(currentScheduleProvider);
                      final refs = ref.read(scheduleReferencesProvider);
                      if (refs.hasError ||
                          refs.value?.failed.isNotEmpty == true) {
                        ref.read(scheduleReferencesProvider.notifier).reload();
                      }
                    },
                  ),
                ),
                data: (data) {
                  final now = ref.watch(scheduleNowProvider)();
                  final upcoming = upcomingSessions(data.sessions, now);
                  if (upcoming.isEmpty) {
                    return SliverToBoxAdapter(
                      child: _Message(text: l10n.studentNoUpcomingLessons),
                    );
                  }
                  final groups = groupSessionsByServerDates(
                    upcoming
                        .map((session) => DateUtils.dateOnly(session.date))
                        .toSet()
                        .toList(),
                    upcoming,
                  );
                  return SliverList.list(
                    children: [
                      for (final group in groups) ...[
                        _UpcomingDate(date: group.date, now: now),
                        for (final session in group.sessions)
                          LessonCard(
                            session: session,
                            references: references,
                            onTap: () => showModalBottomSheet<void>(
                              context: context,
                              useRootNavigator: true,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) =>
                                  LessonDetailsSheet(session: session),
                            ),
                          ),
                      ],
                    ],
                  );
                },
              ),
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: FloatingGlassDock.clearance(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingDate extends StatelessWidget {
  const _UpcomingDate({required this.date, required this.now});

  final DateTime date;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final weekday = DateFormat.EEEE(locale).format(date);
    final dayLabel = DateUtils.isSameDay(date, now)
        ? l10n.studentUiToday
        : DateUtils.isSameDay(date, tomorrow)
        ? l10n.studentUiTomorrow
        : weekday[0].toUpperCase() + weekday.substring(1);
    final dateLabel = DateFormat.MMMMd(locale).format(date);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 1),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_today_outlined,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.studentUpcomingDate(dayLabel, dateLabel),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});
  final String text;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      children: [
        const Icon(
          Icons.event_available_outlined,
          size: 44,
          color: AppColors.primary,
        ),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.text),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: Text(context.l10n.studentUiRetry),
          ),
        ],
      ],
    ),
  );
}
