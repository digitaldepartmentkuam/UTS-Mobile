import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'dart:math' as math;

import 'package:flutter_application_1/shared/widgets/app_expansion_tile.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../application/attendance_action_controller.dart';

part 'widgets/attendance_summary_content.dart';
part 'widgets/attendance_score_card.dart';
part 'widgets/attendance_summary_sections.dart';

class AttendanceSummaryScreen extends ConsumerWidget {
  const AttendanceSummaryScreen({
    super.key,
    required this.termIdEnc,
    this.termName,
  });

  final String termIdEnc;
  final String? termName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(myAttendanceSummaryProvider(termIdEnc));
    final references = ref.watch(scheduleReferencesProvider);
    return summary.when(
      loading: () => const AppStateView.loading(compact: false),
      error: (error, _) => _ErrorState(
        error: error,
        onRetry: () => ref.invalidate(myAttendanceSummaryProvider(termIdEnc)),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref.refresh(myAttendanceSummaryProvider(termIdEnc).future),
            ref.read(confirmedAttendanceProvider.notifier).refreshRecent(),
          ]);
        },
        child: _SummaryContent(
          summary: data,
          references: references,
          termName: termName,
        ),
      ),
    );
  }
}

class AttendanceModuleScreen extends ConsumerWidget {
  const AttendanceModuleScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final schedule = ref.watch(currentScheduleProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l10n.studentMyAttendance),
        onBack: onBack,
      ),
      body: schedule.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (_, _) => AppStateView(
          compact: false,
          icon: Icons.error_outline,
          tone: AppStateTone.error,
          title: l10n.studentScheduleUnavailable,
          onAction: () => ref.invalidate(currentScheduleProvider),
          actionLabel: l10n.studentUiRetry,
        ),
        data: (data) => AttendanceSummaryScreen(
          termIdEnc: data.term.idEnc,
          termName: studentTermName(context, data.term.name),
        ),
      ),
    );
  }
}
