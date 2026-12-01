import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../schedule/application/schedule_controller.dart';
import '../../schedule/application/schedule_references_controller.dart';
import '../../schedule/domain/schedule_models.dart';
import '../../schedule/presentation/widgets/lesson_card.dart';
import '../../schedule/presentation/widgets/lesson_details_sheet.dart';
import '../../shell/presentation/student_shell_navigation.dart';

class StudentDashboardScreen extends ConsumerWidget {
  const StudentDashboardScreen({
    super.key,
    required this.openSchedule,
    required this.openSyllabus,
  });
  final ValueChanged<ScheduleSection> openSchedule;
  final VoidCallback openSyllabus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final schedule = ref.watch(scheduleProvider);
    final references = ref.watch(scheduleReferencesProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F2ED),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final futures = <Future<Object?>>[
              ref.refresh(scheduleProvider.future),
            ];
            final refs = ref.read(scheduleReferencesProvider);
            if (refs.hasError || refs.value?.failed.isNotEmpty == true) {
              futures.add(ref.read(scheduleReferencesProvider.notifier).reload());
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
                    Text(
                      l10n.studentUniversityServices,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = (constraints.maxWidth - 36) / 4;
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
                              title: 'УМКД',
                              subtitle: 'Силлабусы дисциплин',
                              onTap: openSyllabus,
                            ),
                            _AddServiceCard(
                              key: const Key('dashboard-add-service'),
                              width: width,
                              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Других сервисов пока нет')),
                              ),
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
                child: _Message(
                  text: l10n.studentScheduleUnavailable,
                  onRetry: () {
                    ref.invalidate(scheduleProvider);
                    final refs = ref.read(scheduleReferencesProvider);
                    if (refs.hasError || refs.value?.failed.isNotEmpty == true) {
                      ref.read(scheduleReferencesProvider.notifier).reload();
                    }
                  },
                ),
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
              color: const Color(0xFF111111),
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AddServiceCard extends StatelessWidget {
  const _AddServiceCard({super.key, required this.width, required this.onTap});
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Semantics(
      button: true,
      label: 'Добавить сервис',
      child: Column(
        children: [
          SizedBox.square(
            dimension: width,
            child: _GlassSurface(
              onTap: onTap,
              child: const Center(
                child: Icon(Icons.add, color: AppColors.primary, size: 30),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Добавить',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: const Color(0xFF111111),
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
  const _GlassSurface({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 8)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .55),
            borderRadius: BorderRadius.circular(24),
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
          TextButton(onPressed: onRetry, child: const Text('Повторить')),
        ],
      ],
    ),
  );
}
