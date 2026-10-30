import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_controller.dart';
import '../../schedule/application/schedule_controller.dart';
import '../../schedule/domain/schedule_models.dart';

class StudentDashboardScreen extends ConsumerWidget {
  const StudentDashboardScreen({super.key, required this.openSchedule});
  final VoidCallback openSchedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).user;
    final schedule = ref.watch(scheduleProvider);
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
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
                    Text(
                      l10n.studentGreeting,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary
                            .withValues(alpha: .75),
                      ),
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
                      onPressed: openSchedule,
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
                    onTap: openSchedule,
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
