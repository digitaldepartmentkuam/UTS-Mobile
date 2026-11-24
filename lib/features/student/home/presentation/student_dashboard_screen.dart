import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../notifications/presentation/notification_bell.dart';
import '../../schedule/application/schedule_controller.dart';
import '../../schedule/domain/schedule_models.dart';
import '../../shell/presentation/student_shell_navigation.dart';

class StudentDashboardScreen extends ConsumerWidget {
  const StudentDashboardScreen({super.key, required this.openSchedule});
  final ValueChanged<ScheduleSection> openSchedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).user;
    final schedule = ref.watch(scheduleProvider);
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          key: const PageStorageKey<String>('student-dashboard-scroll'),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.studentGreeting,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary
                                  .withValues(alpha: .75),
                            ),
                          ),
                        ),
                        // The bell is taller than the greeting line; let it overflow instead of growing the card.
                        SizedBox(
                          height: 20,
                          width: 48,
                          child: OverflowBox(
                            maxHeight: 48,
                            child: NotificationBell(
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      user?.displayName ?? l10n.student,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (schedule.value?.student.groupName case final group?
                        when group.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        group,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimary
                              .withValues(alpha: .85),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.studentUniversityServices,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth >= 620
                            ? (constraints.maxWidth - 12) / 2
                            : constraints.maxWidth;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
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
                child: _Message(text: l10n.studentScheduleUnavailable),
              ),
              data: (data) {
                final upcoming = _upcoming(data.sessions);
                if (upcoming.isEmpty) {
                  return SliverToBoxAdapter(
                    child: _Message(text: l10n.studentNoUpcomingLessons),
                  );
                }
                return SliverList.builder(
                  itemCount: upcoming.length,
                  itemBuilder: (_, index) => _UpcomingLesson(
                    session: upcoming[index],
                    onTap: () => openSchedule(ScheduleSection.lessons),
                  ),
                );
              },
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
          ],
        ),
      ),
    );
  }

  List<TimetableSession> _upcoming(List<TimetableSession> sessions) {
    final now = DateTime.now();
    final result =
        sessions.where((session) {
          final parts = session.slot.endTime.split(':');
          final end = DateTime(
            session.date.year,
            session.date.month,
            session.date.day,
            int.tryParse(parts.first) ?? 23,
            parts.length > 1 ? int.tryParse(parts[1]) ?? 59 : 59,
          );
          return end.isAfter(now);
        }).toList()..sort((a, b) {
          final date = a.date.compareTo(b.date);
          return date == 0
              ? a.slot.startTime.compareTo(b.slot.startTime)
              : date;
        });
    return result.take(3).toList(growable: false);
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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        label: '$title. $subtitle',
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: colors.onPrimaryContainer),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingLesson extends StatelessWidget {
  const _UpcomingLesson({required this.session, required this.onTap});
  final TimetableSession session;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 5, 16, 5),
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: AppColors.primary,
        child: const Icon(Icons.schedule),
      ),
      title: Text(
        session.subjectName?.trim().isNotEmpty == true
            ? session.subjectName!
            : AppLocalizations.of(context)!.studentLesson,
      ),
      subtitle: Text(
        '${session.slot.startTime}–${session.slot.endTime} · ${session.lessonType.label}',
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.text});
  final String text;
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
      ],
    ),
  );
}
