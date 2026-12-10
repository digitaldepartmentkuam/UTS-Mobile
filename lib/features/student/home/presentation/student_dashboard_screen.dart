import 'editable_dashboard_services.dart';

import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import '../application/upcoming_sessions.dart';
import '../../academic_calendar/presentation/academic_calendar_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/notifications/presentation/notification_bell.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_details_sheet.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.studentUniversityServices,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const NotificationBell(),
                        ],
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
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.studentUpcomingLessons,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton(
                        onPressed: () => openSchedule(ScheduleSection.lessons),
                        child: Text(l10n.studentOpenSchedule),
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
                  final upcoming = upcomingSessions(
                    data.sessions,
                    DateTime.now(),
                  );
                  if (upcoming.isEmpty) {
                    return SliverToBoxAdapter(
                      child: _Message(text: l10n.studentNoUpcomingLessons),
                    );
                  }
                  return SliverList.builder(
                    itemCount: upcoming.length,
                    itemBuilder: (_, index) {
                      final session = upcoming[index];
                      return LessonCard(
                        session: session,
                        references: references,
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          useRootNavigator: true,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => LessonDetailsSheet(session: session),
                        ),
                      );
                    },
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

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});
  final String text;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      children: [
        Icon(
          Icons.event_available_outlined,
          size: 44,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center),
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
