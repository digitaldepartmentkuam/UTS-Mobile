import '../../schedule/domain/schedule_repository.dart';
import '../../schedule/presentation/schedule_error_localization.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

part 'widgets/attendance_summary_content.dart';
part 'widgets/attendance_score_card.dart';
part 'widgets/attendance_summary_sections.dart';

class AttendanceSummaryScreen extends ConsumerWidget {
  const AttendanceSummaryScreen({
    super.key,
    required this.termIdEnc,
    this.terms = const [],
    this.onTermSelected,
    this.isChangingTerm = false,
    this.changeError,
  });

  final String termIdEnc;
  final List<AcademicTerm> terms;
  final ValueChanged<AcademicTerm>? onTermSelected;
  final bool isChangingTerm;
  final ScheduleFailure? changeError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(myAttendanceSummaryProvider(termIdEnc));
    final references = ref.watch(scheduleReferencesProvider);
    return Column(
      children: [
        if (terms.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: StudentGlassCard(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.scheduleSemester,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      key: ValueKey('attendance-term-$termIdEnc'),
                      initialValue: termIdEnc,
                      isExpanded: true,
                      dropdownColor: Colors.white,
                      iconEnabledColor: AppColors.primary,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: .78),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.outline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      items: terms
                          .map(
                            (term) => DropdownMenuItem(
                              value: term.idEnc,
                              child: Text(studentTermName(context, term.name)),
                            ),
                          )
                          .toList(),
                      onChanged: isChangingTerm || onTermSelected == null
                          ? null
                          : (id) {
                              final term = terms
                                  .where((item) => item.idEnc == id)
                                  .firstOrNull;
                              if (term != null) onTermSelected!(term);
                            },
                    ),
                    if (changeError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          studentWeekError(context, changeError!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: summary.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _ErrorState(
              error: error,
              onRetry: () =>
                  ref.invalidate(myAttendanceSummaryProvider(termIdEnc)),
            ),
            data: (data) => RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(myAttendanceSummaryProvider(termIdEnc).future),
              child: _SummaryContent(summary: data, references: references),
            ),
          ),
        ),
      ],
    );
  }
}
