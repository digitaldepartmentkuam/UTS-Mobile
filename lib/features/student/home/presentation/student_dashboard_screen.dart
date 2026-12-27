import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';

import 'editable_dashboard_services.dart';

import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import '../../schedule/application/personal_exams.dart';
import '../../schedule/domain/exam_session.dart';
import '../application/upcoming_sessions.dart';
import '../../academic_calendar/presentation/academic_calendar_screen.dart';
import '../../dormitory/presentation/student_dormitory_screen.dart';
import '../../remote_courses/presentation/remote_courses_screen.dart';
import '../../teacher_rating/presentation/teacher_rating_screen.dart';
import '../../attendance/application/attendance_action_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_details_sheet.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_week_list.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class StudentDashboardScreen extends ConsumerStatefulWidget {
  const StudentDashboardScreen({
    super.key,
    required this.openSchedule,
    required this.openSyllabus,
    required this.openCurriculum,
    this.openAcademicCalendar,
    this.openRemoteCourses,
    this.openTeacherRating,
    this.isActive = true,
  });
  final ValueChanged<ScheduleSection> openSchedule;
  final VoidCallback openSyllabus;
  final VoidCallback openCurriculum;
  final VoidCallback? openAcademicCalendar;
  final VoidCallback? openRemoteCourses;
  final VoidCallback? openTeacherRating;
  final bool isActive;

  @override
  ConsumerState<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends ConsumerState<StudentDashboardScreen>
    with WidgetsBindingObserver {
  Timer? _boundary;
  ScheduleState? _previousSnapshot;
  List<TimetableSession> _overnight = const [];
  List<String> _attendanceIds = const [];
  int? _attendanceGeneration;
  int _attendanceBatch = 0;
  bool _refreshAttendance = false;
  bool _refreshingSchedule = false;

  bool get _isForeground {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  void _syncUpcomingAttendance(List<TimetableSession> upcoming) {
    if (!widget.isActive || !_isForeground || _refreshingSchedule) return;
    final coordinator = ref.read(sessionCoordinatorProvider);
    final generation = coordinator.generation;
    final ids = upcoming
        .where((session) => session is! ExamSession)
        .map((session) => session.idEnc)
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (!_refreshAttendance &&
        generation == _attendanceGeneration &&
        listEquals(ids, _attendanceIds)) {
      return;
    }
    _refreshAttendance = false;
    _attendanceGeneration = generation;
    _attendanceIds = ids;
    final batch = ++_attendanceBatch;
    if (ids.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          batch != _attendanceBatch ||
          !coordinator.isCurrent(generation)) {
        return;
      }
      if (!widget.isActive || !_isForeground || _refreshingSchedule) {
        _refreshAttendance = true;
        return;
      }
      final attendance = ref.read(confirmedAttendanceProvider.notifier);
      for (final id in ids) {
        unawaited(
          attendance
              .load(id, updateRecent: false)
              .then<void>(
                (_) {},
                onError: (Object _, StackTrace _) {
                  // The schedule stays available and cached marks remain last known.
                },
              ),
        );
      }
    });
  }

  List<TimetableSession> _fromCurrentSchedule(
    ScheduleState data,
    DateTime now,
  ) {
    final previous = _previousSnapshot;
    _previousSnapshot = data;
    if (previous == null || previous.student.idEnc != data.student.idEnc) {
      _overnight = const [];
    } else {
      final changedWeek =
          previous.week != data.week || previous.term.idEnc != data.term.idEnc;
      final today = DateTime.utc(now.year, now.month, now.day);
      final seen = data.sessions.map((session) => session.idEnc).toSet();
      // A class from yesterday can still be running when the weekly grid changes.
      _overnight = upcomingSessions([
        for (final session in [
          ..._overnight,
          if (changedWeek) ...previous.sessions,
        ])
          if (DateTime.utc(
                session.date.year,
                session.date.month,
                session.date.day,
              ).isBefore(today) &&
              seen.add(session.idEnc))
            session,
      ], now);
    }
    return upcomingSessions([..._overnight, ...data.sessions], now);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(examTabProvider);
      setState(() => _refreshAttendance = true);
    } else {
      _boundary?.cancel();
    }
  }

  @override
  void dispose() {
    _boundary?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final schedule = ref.watch(currentScheduleProvider);
    final exams = ref.watch(examsProvider);
    final AsyncValue<ScheduleState?> timeline =
        exams.rows.isNotEmpty && !schedule.hasValue
        ? const AsyncData(null)
        : schedule;
    final references = ref.watch(scheduleReferencesProvider);
    _boundary?.cancel();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l10n.studentHomeTab)),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            _refreshingSchedule = true;
            ref.invalidate(examTabProvider);
            try {
              final futures = <Future<Object?>>[
                ref.refresh(currentScheduleProvider.future),
              ];
              final refs = ref.read(scheduleReferencesProvider);
              if (refs.hasError || refs.value?.failed.isNotEmpty == true) {
                futures.add(
                  ref.read(scheduleReferencesProvider.notifier).reload(),
                );
              }
              await Future.wait(futures)
                  .then<void>((_) {}, onError: (Object _) {});
            } finally {
              _refreshingSchedule = false;
              if (mounted) setState(() => _refreshAttendance = true);
            }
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
                        // Persisted slot indices: append new modules only.
                        modules: [
                          DashboardModule(
                            l10n.scheduleTitle,
                            Icons.calendar_month_outlined,
                            () => widget.openSchedule(ScheduleSection.lessons),
                          ),
                          DashboardModule(
                            l10n.studentMyAttendance,
                            Icons.fact_check_outlined,
                            () =>
                                widget.openSchedule(ScheduleSection.attendance),
                          ),
                          DashboardModule(
                            l10n.studentUiSyllabusModule,
                            Icons.menu_book_outlined,
                            widget.openSyllabus,
                          ),
                          DashboardModule(
                            l10n.studentUiCurriculumShort,
                            Icons.account_tree_outlined,
                            widget.openCurriculum,
                          ),
                          DashboardModule(
                            l10n.acTitle,
                            Icons.date_range_outlined,
                            widget.openAcademicCalendar ??
                                () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const AcademicCalendarScreen(),
                                  ),
                                ),
                          ),
                          DashboardModule(
                            l10n.remoteCourses,
                            Icons.school_outlined,
                            widget.openRemoteCourses ??
                                () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const RemoteCoursesScreen(),
                                  ),
                                ),
                          ),
                          DashboardModule(
                            l10n.teacherRatingTitle,
                            Icons.star_border,
                            widget.openTeacherRating ??
                                () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const TeacherRatingScreen(),
                                  ),
                                ),
                          ),
                          DashboardModule(
                            l10n.dormitoryTitle,
                            Icons.apartment_outlined,
                            () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const StudentDormitoryScreen(),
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
                    overflowAlignment: OverflowBarAlignment.start,
                    overflowSpacing: 4,
                    spacing: 8,
                    children: [
                      Text(
                        l10n.studentUpcomingEvents,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            widget.openSchedule(ScheduleSection.lessons),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: Text(l10n.studentOpenSchedule),
                      ),
                    ],
                  ),
                ),
              ),
              if (exams.error)
                SliverToBoxAdapter(
                  child: TextButton(
                    onPressed: () => ref.invalidate(examTabProvider),
                    child: Text(
                      '${l10n.scheduleExamFailure} · ${l10n.studentUiRetry}',
                    ),
                  ),
                ),
              if (schedule.hasError && exams.rows.isNotEmpty)
                SliverToBoxAdapter(
                  child: TextButton(
                    onPressed: () => ref.invalidate(currentScheduleProvider),
                    child: Text(
                      '${l10n.scheduleLessonsFailure} · ${l10n.studentUiRetry}',
                    ),
                  ),
                ),
              timeline.when(
                loading: () => SliverToBoxAdapter(
                  child: AppStateView.loading(title: l10n.scheduleLoading),
                ),
                error: (_, _) => SliverToBoxAdapter(
                  child: AppStateView(
                    icon: Icons.cloud_off_outlined,
                    tone: AppStateTone.error,
                    title: l10n.studentScheduleUnavailable,
                    actionLabel: l10n.studentUiRetry,
                    onAction: () {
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
                  final now = ref.watch(scheduleCampusNowProvider)();
                  var upcoming = upcomingSessions([
                    if (data != null) ..._fromCurrentSchedule(data, now),
                    ...exams.rows,
                  ], now);
                  Widget? warning;
                  if (data != null) {
                    for (final next in followingScheduleWeeks(data)) {
                      final dates = upcomingSessionDates(upcoming);
                      // A future exam may occupy the second date before we
                      // have loaded the lessons on or before that date.
                      final monday = weekMonday(next.term, next.week);
                      if (dates.length >= upcomingDayLimit &&
                          (dates.last.isBefore(monday) ||
                              !upcoming.any((s) => s is ExamSession))) {
                        break;
                      }
                      final provider = followingUpcomingWeekProvider(next);
                      final following = ref.watch(provider);
                      if (following.isLoading && !following.hasValue) {
                        if (upcoming.isNotEmpty) break;
                        return SliverToBoxAdapter(
                          child: AppStateView.loading(
                            title: l10n.scheduleLoading,
                          ),
                        );
                      }
                      if (following.hasError) {
                        if (upcoming.isNotEmpty) {
                          warning = TextButton(
                            onPressed: () => ref.invalidate(provider),
                            child: Text(
                              '${l10n.scheduleLessonsFailure} · ${l10n.studentUiRetry}',
                            ),
                          );
                          break;
                        }
                        return SliverToBoxAdapter(
                          child: AppStateView(
                            icon: Icons.cloud_off_outlined,
                            tone: AppStateTone.error,
                            title: l10n.studentScheduleUnavailable,
                            actionLabel: l10n.studentUiRetry,
                            onAction: () => ref.invalidate(provider),
                          ),
                        );
                      }
                      upcoming = upcomingSessions([
                        ...upcoming,
                        ...following.requireValue,
                      ], now);
                    }
                  }
                  _syncUpcomingAttendance(upcoming);
                  if (upcoming.isEmpty) {
                    if (exams.loading || schedule.isLoading) {
                      return SliverToBoxAdapter(
                        child: AppStateView.loading(
                          title: l10n.scheduleLoading,
                        ),
                      );
                    }
                    return SliverToBoxAdapter(
                      child: AppStateView(
                        icon: Icons.event_busy_outlined,
                        title: l10n.studentNoUpcomingLessons,
                      ),
                    );
                  }
                  if (widget.isActive && _isForeground) {
                    _boundary = Timer(
                      untilUpcomingBoundary(upcoming, now),
                      () => setState(() {}),
                    );
                  }
                  final groups = groupSessionsByServerDates(
                    upcomingSessionDates(upcoming),
                    upcoming,
                  );
                  return SliverList.list(
                    children: [
                      ?warning,
                      for (final group in groups) ...[
                        _UpcomingDate(date: group.date, now: now),
                        for (final session in group.sessions)
                          LessonCard(
                            session: session,
                            references: references,
                            onTap: () => showScheduleDetails(context, session),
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
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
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
