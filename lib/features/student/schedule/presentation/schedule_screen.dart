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
          data: (data) => _content(data, references),
        ),
      ),
    );
  }

  Widget _content(
    ScheduleState data,
    AsyncValue<ScheduleReferences> references,
  ) {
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
