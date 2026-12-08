import 'schedule_error_localization.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_summary_screen.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/schedule_view_mode.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_card.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_details_sheet.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_day_strip.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_header.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_week_list.dart';
import 'package:flutter_application_1/features/student/shell/presentation/student_shell_navigation.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'widgets/schedule_states.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.section,
    required this.onSectionChanged,
    this.onBack,
  });

  final ScheduleSection section;
  final ValueChanged<ScheduleSection> onSectionChanged;
  final VoidCallback? onBack;
  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  int _selectedDayIndex = DateTime.now().weekday.clamp(1, 6) - 1;
  ScheduleViewMode _viewMode = ScheduleViewMode.weekList;
  bool _attendanceOpened = false;

  @override
  void initState() {
    super.initState();
    _attendanceOpened = widget.section == ScheduleSection.attendance;
  }

  @override
  void didUpdateWidget(covariant ScheduleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.section == ScheduleSection.attendance) {
      _attendanceOpened = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(scheduleProvider);
    final references = ref.watch(scheduleReferencesProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(context.l10n.scheduleTitle),
        onBack: widget.onBack,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: schedule.when(
          loading: () => const _LoadingView(key: ValueKey('loading')),
          error: (error, _) => _ErrorView(
            key: const ValueKey('error'),
            statusCode: error is ScheduleFailure ? error.statusCode : null,
            onRetry: () {
              ref.invalidate(currentScheduleProvider);
              final refs = ref.read(scheduleReferencesProvider);
              if (refs.hasError || refs.value?.failed.isNotEmpty == true) {
                ref.read(scheduleReferencesProvider.notifier).reload();
              }
            },
          ),
          data: (data) {
            final l10n = context.l10n;
            return Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: SegmentedButton<int>(
                      key: const Key('schedule-mode-switch'),
                      style: SegmentedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .55),
                        selectedBackgroundColor: AppColors.primary.withValues(
                          alpha: .12,
                        ),
                        selectedForegroundColor: AppColors.primary,
                        foregroundColor: AppColors.text,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: .75),
                        ),
                      ),
                      segments: [
                        ButtonSegment(
                          value: 0,
                          icon: const Icon(Icons.calendar_view_week_outlined),
                          label: Text(
                            key: const Key('schedule-mode-lessons'),
                            l10n.scheduleLessonsTab,
                          ),
                        ),
                        ButtonSegment(
                          value: 1,
                          icon: const Icon(Icons.insights_outlined),
                          label: Text(
                            key: const Key('schedule-mode-attendance'),
                            l10n.attendanceTitle,
                          ),
                        ),
                      ],
                      selected: {widget.section.index},
                      onSelectionChanged: (selection) =>
                          widget.onSectionChanged(
                            ScheduleSection.values[selection.first],
                          ),
                    ),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: widget.section.index,
                    children: [
                      _content(data, references),
                      if (_attendanceOpened)
                        AttendanceSummaryScreen(
                          termIdEnc: data.term.idEnc,
                          terms: data.terms,
                          isChangingTerm: data.isChangingWeek,
                          changeError: data.changeError,
                          onTermSelected: (term) => ref
                              .read(scheduleProvider.notifier)
                              .selectAcademicTerm(term),
                        )
                      else
                        const SizedBox.shrink(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _content(
    ScheduleState data,
    AsyncValue<ScheduleReferences> references,
  ) {
    final safeIndex = data.dates.isEmpty
        ? 0
        : _selectedDayIndex.clamp(0, data.dates.length - 1);
    final selectedDate = data.dates.isEmpty ? null : data.dates[safeIndex];
    final lessons = selectedDate == null
        ? <TimetableSession>[]
        : (data.sessions
              .where((session) => _sameDay(session.date, selectedDate))
              .toList()
            ..sort((a, b) => a.slot.startTime.compareTo(b.slot.startTime)));
    final weekGroups = groupSessionsByServerDates(data.dates, data.sessions);
    final hasUnmatchedSessions = data.sessions.any(
      (session) => !sessionMatchesServerDate(session, data.dates),
    );
    final hasInvalidData =
        data.invalidDateCount > 0 ||
        data.undeterminedCount > 0 ||
        hasUnmatchedSessions;
    final l10n = context.l10n;
    return RefreshIndicator(
      onRefresh: () async {
        final futures = <Future<Object?>>[
          ref.refresh(currentScheduleProvider.future),
        ];
        final refs = ref.read(scheduleReferencesProvider);
        if (refs.hasError || refs.value?.failed.isNotEmpty == true) {
          futures.add(ref.read(scheduleReferencesProvider.notifier).reload());
        }
        await Future.wait(futures);
      },
      child: CustomScrollView(
        key: const ValueKey('schedule-content'),
        slivers: [
          SliverToBoxAdapter(child: ScheduleHeader(data: data)),
          if (data.isChangingWeek)
            const SliverToBoxAdapter(
              child: LinearProgressIndicator(minHeight: 3),
            ),
          if (data.changeError case final message?)
            SliverToBoxAdapter(
              child: _InlineNotice(
                message: studentWeekError(context, message),
                error: true,
              ),
            ),
          if (references.value?.failed.isNotEmpty == true)
            SliverToBoxAdapter(
              child: _InlineNotice(
                message: l10n.studentUiReferencesPartial,
                action: () =>
                    ref.read(scheduleReferencesProvider.notifier).reload(),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
              child: SegmentedButton<ScheduleViewMode>(
                key: const Key('schedule-view-mode-switch'),
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: .55),
                  selectedBackgroundColor: AppColors.primary.withValues(
                    alpha: .12,
                  ),
                  selectedForegroundColor: AppColors.primary,
                  foregroundColor: AppColors.text,
                  side: BorderSide(color: Colors.white.withValues(alpha: .75)),
                ),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ScheduleViewMode.day,
                    icon: const Icon(Icons.view_day_outlined),
                    label: Text(
                      key: const Key('schedule-view-day'),
                      l10n.scheduleViewByDay,
                    ),
                  ),
                  ButtonSegment(
                    value: ScheduleViewMode.weekList,
                    icon: const Icon(Icons.view_list_outlined),
                    label: Text(
                      key: const Key('schedule-view-week-list'),
                      l10n.scheduleViewWeekList,
                    ),
                  ),
                ],
                selected: {_viewMode},
                onSelectionChanged: (selection) =>
                    setState(() => _viewMode = selection.first),
              ),
            ),
          ),
          if (_viewMode == ScheduleViewMode.day) ...[
            SliverToBoxAdapter(
              child: ScheduleDayStrip(
                dates: data.dates,
                selected: safeIndex,
                hasLessons: (date) => data.sessions.any(
                  (session) => _sameDay(session.date, date),
                ),
                onChanged: (day) => setState(() => _selectedDayIndex = day),
              ),
            ),
            if (data.dates.length < 6)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  icon: Icons.event_busy_outlined,
                  title: l10n.studentUiWeekDatesMissing,
                  message: l10n.studentUiIncompleteGrid,
                ),
              )
            else if (lessons.isEmpty && hasInvalidData)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  icon: Icons.warning_amber_rounded,
                  title: l10n.studentUiEmptyDayUnconfirmed,
                  message: l10n.studentUiInvalidScheduleData,
                ),
              )
            else if (lessons.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  icon: Icons.free_breakfast_outlined,
                  title: l10n.scheduleNoLessons,
                  message: l10n.studentUiDayFree,
                ),
              )
            else
              SliverToBoxAdapter(
                child: LessonListCard(
                  sessions: lessons,
                  references: references,
                  onLessonTap: _showDetails,
                ),
              ),
          ] else if (weekGroups.isEmpty && hasInvalidData)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(
                icon: Icons.warning_amber_rounded,
                title: l10n.scheduleInvalidWeekTitle,
                message: l10n.scheduleInvalidWeekMessage,
              ),
            )
          else if (weekGroups.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(
                icon: Icons.event_busy_outlined,
                title: l10n.scheduleNoLessonsWeek,
                message: l10n.scheduleNoLessonsWeekMessage,
              ),
            )
          else
            ScheduleWeekListSliver(
              groups: weekGroups,
              references: references,
              onLessonTap: _showDetails,
            ),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: FloatingGlassDock.clearance(context),
            ),
          ),
        ],
      ),
    );
  }

  bool _sameDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  void _showDetails(TimetableSession session) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      builder: (_) => LessonDetailsSheet(session: session),
    );
  }
}
