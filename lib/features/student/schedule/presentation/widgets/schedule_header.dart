import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../schedule_error_localization.dart';

String _weekRange(BuildContext context, ScheduleState data) {
  if (data.dates.isEmpty) return '—';
  final format = DateFormat.MMMd(
    Localizations.localeOf(context).toLanguageTag(),
  );
  return '${format.format(data.dates.first)} – ${format.format(data.dates.last)}';
}

class ScheduleHeader extends ConsumerStatefulWidget {
  const ScheduleHeader({super.key, required this.data});
  final ScheduleState data;

  @override
  ConsumerState<ScheduleHeader> createState() => _ScheduleHeaderState();
}

class _ScheduleHeaderState extends ConsumerState<ScheduleHeader> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final l10n = context.l10n;
    final controller = ref.read(scheduleProvider.notifier);
    final group = data.student.groupName.trim().isEmpty
        ? l10n.studentUiStudyGroup
        : data.student.groupName;
    final information = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.scheduleAcademicWeek(data.week),
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$group · ${_weekRange(context, data)}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _NavButton(
          key: const Key('schedule-previous-week'),
          tooltip: l10n.schedulePreviousWeek,
          icon: Icons.chevron_left_rounded,
          enabled: !data.isChangingWeek && data.week > 1,
          onPressed: () => controller.changeWeek(-1),
        ),
        const SizedBox(width: 4),
        _NavButton(
          key: const Key('schedule-next-week'),
          tooltip: l10n.scheduleNextWeek,
          icon: Icons.chevron_right_rounded,
          enabled: !data.isChangingWeek && data.week < data.term.weeksCount,
          onPressed: () => controller.changeWeek(1),
        ),
        const SizedBox(width: 8),
        Semantics(
          expanded: _expanded,
          child: SizedBox.square(
            dimension: 48,
            child: IconButton.filledTonal(
              key: const Key('schedule-settings-button'),
              tooltip: l10n.scheduleSettingsTitle,
              style: IconButton.styleFrom(
                foregroundColor: AppColors.primary,
                backgroundColor: AppColors.primary.withValues(alpha: .08),
              ),
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => setState(() => _expanded = !_expanded),
            ),
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: StudentGlassCard(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked =
                      constraints.maxWidth < 280 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20;
                  return stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            information,
                            const SizedBox(height: 8),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: actions,
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: information),
                            const SizedBox(width: 12),
                            actions,
                          ],
                        );
                },
              ),
              if (_expanded) ...[
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.disabledSurface),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .5,
                  ),
                  child: SingleChildScrollView(
                    key: const Key('schedule-settings-content'),
                    primary: false,
                    child: _ScheduleSettingsContent(data: data),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleSettingsContent extends ConsumerWidget {
  const _ScheduleSettingsContent({required this.data});
  final ScheduleState data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(scheduleProvider.notifier);
    final l10n = context.l10n;
    final currentWeek = academicWeek(data.term, DateTime.now());
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.scheduleSemester,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: const Key('schedule-term-selector'),
            value: data.term.idEnc,
            isExpanded: true,
            borderRadius: BorderRadius.circular(16),
            dropdownColor: AppColors.background,
            iconEnabledColor: AppColors.primary,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.text, fontWeight: FontWeight.w600),
            items: [
              for (final term in data.terms)
                DropdownMenuItem(
                  value: term.idEnc,
                  child: Text(
                    studentTermName(context, term.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: data.isChangingWeek
                ? null
                : (id) {
                    final term = data.terms
                        .where((item) => item.idEnc == id)
                        .firstOrNull;
                    if (term != null) {
                      controller.selectAcademicTerm(term);
                    }
                  },
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: AppColors.disabledSurface),
        ),
        TextButton.icon(
          key: const Key('schedule-current-week'),
          onPressed: data.isChangingWeek || data.week == currentWeek
              ? null
              : () => controller.goToCurrentWeek(),
          icon: const Icon(Icons.today_outlined, size: 20),
          label: Text(l10n.scheduleCurrentWeek),
        ),
        if (data.isChangingWeek) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(minHeight: 2),
        ],
        if (data.changeError case final message?) ...[
          const SizedBox(height: 12),
          Text(
            studentWeekError(context, message),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: enabled ? onPressed : null,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    icon: Icon(icon, size: 24),
    style: IconButton.styleFrom(
      backgroundColor: AppColors.primary.withValues(alpha: .08),
      foregroundColor: AppColors.primary,
      disabledBackgroundColor: AppColors.disabledSurface,
      disabledForegroundColor: AppColors.textDisabled,
    ),
  );
}
