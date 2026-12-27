import '../application/personal_exams.dart';
import 'schedule_error_localization.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/lesson_details_sheet.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_header.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/widgets/schedule_week_list.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'widgets/schedule_states.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(scheduleProvider);
    final exams = ref.watch(examsProvider);
    final references = ref.watch(scheduleReferencesProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(context.l10n.scheduleTitle),
        onBack: widget.onBack,
      ),
      body: SafeArea(
        // Scaffold already offsets the body below the app bar. The dock's
        // bottom reserve belongs inside the scroll view.
        top: false,
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: !schedule.hasValue && exams.rows.isNotEmpty
              ? _content(null, references, exams, schedule.hasError)
              : schedule.when(
                  loading: () => const _LoadingView(key: ValueKey('loading')),
                  error: (error, _) => Column(
                    children: [
                      if (exams.error)
                        _InlineNotice(
                          message: context.l10n.scheduleExamFailure,
                          error: true,
                        ),
                      Expanded(
                        child: _ErrorView(
                          key: const ValueKey('error'),
                          statusCode: error is ScheduleFailure
                              ? error.statusCode
                              : null,
                          onRetry: () {
                            ref.invalidate(examTabProvider);
                            ref.invalidate(currentScheduleProvider);
                            final refs = ref.read(scheduleReferencesProvider);
                            if (refs.hasError ||
                                refs.value?.failed.isNotEmpty == true) {
                              ref
                                  .read(scheduleReferencesProvider.notifier)
                                  .reload();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  data: (data) => _content(data, references, exams, false),
                ),
        ),
      ),
    );
  }

  Widget _content(
    ScheduleState? data,
    AsyncValue<ScheduleReferences> references,
    ExamSnapshot exams,
    bool lessonError,
  ) {
    final monday = data == null ? null : weekMonday(data.term, data.week);
    final visible = exams.rows.where(
      (exam) =>
          monday == null ||
          (!exam.date.isBefore(monday) &&
              exam.date.difference(monday).inDays < 7),
    );
    final dates = <DateTime>{
      for (final date in data?.dates ?? const <DateTime>[])
        DateTime.utc(date.year, date.month, date.day),
      for (final exam in visible) exam.date,
    }.toList()..sort();
    final weekGroups = groupSessionsByServerDates(dates, [
      ...?data?.sessions,
      ...visible,
    ]);
    final hasUnmatchedSessions =
        data != null &&
        data.sessions.any(
          (session) => !sessionMatchesServerDate(session, data.dates),
        );
    final hasInvalidData =
        (data?.invalidDateCount ?? 0) > 0 ||
        (data?.undeterminedCount ?? 0) > 0 ||
        hasUnmatchedSessions;
    final l10n = context.l10n;
    final dockClearance = FloatingGlassDock.clearance(context);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(examTabProvider);
        final futures = <Future<Object?>>[
          ref.refresh(currentScheduleProvider.future),
        ];
        final refs = ref.read(scheduleReferencesProvider);
        if (refs.hasError || refs.value?.failed.isNotEmpty == true) {
          futures.add(ref.read(scheduleReferencesProvider.notifier).reload());
        }
        await Future.wait(futures).then<void>((_) {}, onError: (Object _) {});
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        key: const ValueKey('schedule-content'),
        slivers: [
          if (data != null)
            SliverToBoxAdapter(child: ScheduleHeader(data: data)),
          if (lessonError)
            SliverToBoxAdapter(
              child: _InlineNotice(
                message: l10n.scheduleLessonsFailure,
                error: true,
                action: () => ref.invalidate(currentScheduleProvider),
              ),
            ),
          if (exams.error)
            SliverToBoxAdapter(
              child: _InlineNotice(
                message: l10n.scheduleExamFailure,
                error: true,
                action: () => ref.invalidate(examTabProvider),
              ),
            ),
          if (data == null && !lessonError ||
              data?.isChangingWeek == true ||
              exams.loading)
            const SliverToBoxAdapter(
              child: LinearProgressIndicator(minHeight: 3),
            ),
          if (data?.changeError case final message?)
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
          if (weekGroups.isEmpty && hasInvalidData)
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
            SliverPadding(
              padding: EdgeInsets.only(bottom: dockClearance),
              sliver: ScheduleWeekListSliver(
                groups: weekGroups,
                references: references,
                onLessonTap: (session) => showScheduleDetails(context, session),
              ),
            ),
          if (weekGroups.isEmpty)
            SliverToBoxAdapter(child: SizedBox(height: dockClearance)),
        ],
      ),
    );
  }
}
