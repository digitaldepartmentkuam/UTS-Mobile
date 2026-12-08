import '../application/upcoming_sessions.dart';
import '../../academic_calendar/presentation/academic_calendar_screen.dart';
import '../../../../shared/widgets/student_glass_card.dart';

import 'dart:ui';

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
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = (constraints.maxWidth - 36) / 4;
                          final l10n = context.l10n;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 16,
                            children: [
                              _ServiceCard(
                                key: const Key('dashboard-schedule-service'),
                                width: width,
                                icon: Icons.calendar_month_outlined,
                                title: l10n.scheduleTitle,
                                subtitle: l10n.studentScheduleServiceSubtitle,
                                onTap: () =>
                                    openSchedule(ScheduleSection.lessons),
                              ),
                              _ServiceCard(
                                key: const Key('dashboard-attendance-service'),
                                width: width,
                                icon: Icons.fact_check_outlined,
                                title: l10n.studentMyAttendance,
                                subtitle: l10n.studentAttendanceServiceSubtitle,
                                onTap: () =>
                                    openSchedule(ScheduleSection.attendance),
                              ),
                              _ServiceCard(
                                key: const Key('dashboard-syllabus-service'),
                                width: width,
                                icon: Icons.menu_book_outlined,
                                title: l10n.studentUiSyllabusModule,
                                subtitle: l10n.studentUiSyllabiSubtitle,
                                onTap: openSyllabus,
                              ),
                              _ServiceCard(
                                key: const Key('dashboard-curriculum-service'),
                                width: width,
                                icon: Icons.account_tree_outlined,
                                title: l10n.studentUiCurriculum,
                                subtitle: l10n.studentUiCurriculumSubtitle,
                                onTap: openCurriculum,
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: StudentGlassCard(
                    child: ListTile(
                      key: const Key('dashboard-academic-calendar-service'),
                      leading: const Icon(Icons.date_range_outlined),
                      title: Text(
                        l10n.acTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        l10n.acSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap:
                          openAcademicCalendar ??
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AcademicCalendarScreen(),
                            ),
                          ),
                    ),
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
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => LessonDetailsSheet(session: session),
                        ),
                      );
                    },
                  );
                },
              ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    super.key,
    required this.width,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Column(
        children: [
          SizedBox.square(
            dimension: width,
            child: _GlassSurface(
              onTap: onTap,
              child: Center(
                child: Icon(icon, color: AppColors.primary, size: 30),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.text,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    ),
  );
}

class _GlassSurface extends StatelessWidget {
  static const _borderRadius = BorderRadius.all(Radius.circular(24));

  const _GlassSurface({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: _borderRadius,
      boxShadow: const [
        BoxShadow(
          color: AppColors.shadow,
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: _borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .55),
            borderRadius: _borderRadius,
            border: Border.all(color: Colors.white.withValues(alpha: .75)),
          ),
          child: Material(
            color: Colors.transparent,
            child: onTap == null ? child : InkWell(onTap: onTap, child: child),
          ),
        ),
      ),
    ),
  );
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
