import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class ScheduleHeader extends ConsumerWidget {
  const ScheduleHeader({super.key, required this.data});
  final ScheduleState data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currentWeek = academicWeek(data.term, DateTime.now());
    final dateFormat = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final range = data.dates.isEmpty
        ? '—'
        : '${dateFormat.format(data.dates.first)} – '
              '${dateFormat.format(data.dates.last)}';
    final group = data.student.groupName.trim().isEmpty
        ? l10n.studentUiStudyGroup
        : data.student.groupName;
    final controller = ref.read(scheduleProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: StudentGlassCard(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                group,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      l10n.scheduleSemester,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const Key('schedule-term-selector'),
                        value: data.term.idEnc,
                        isDense: true,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(12),
                        dropdownColor: Colors.white,
                        iconEnabledColor: AppColors.primary,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                        selectedItemBuilder: (context) => [
                          for (final term in data.terms)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                studentTermName(context, term.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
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
                  ),
                ],
              ),
              Row(
                children: [
                  _NavButton(
                    key: const Key('schedule-previous-week'),
                    icon: Icons.chevron_left,
                    enabled: !data.isChangingWeek && data.week > 1,
                    onPressed: () => controller.changeWeek(-1),
                  ),
                  Expanded(
                    child: Text(
                      '${l10n.scheduleAcademicWeek(data.week)} · $range',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (data.week != currentWeek)
                    IconButton(
                      key: const Key('schedule-current-week'),
                      tooltip: l10n.scheduleCurrentWeek,
                      onPressed: data.isChangingWeek
                          ? null
                          : () => controller.goToCurrentWeek(),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      icon: const Icon(Icons.today_outlined, size: 18),
                      color: AppColors.primary,
                    ),
                  _NavButton(
                    key: const Key('schedule-next-week'),
                    icon: Icons.chevron_right,
                    enabled:
                        !data.isChangingWeek &&
                        data.week < data.term.weeksCount,
                    onPressed: () => controller.changeWeek(1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: enabled ? onPressed : null,
    visualDensity: VisualDensity.compact,
    padding: const EdgeInsets.all(4),
    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
    icon: Icon(icon, size: 22),
    style: IconButton.styleFrom(
      backgroundColor: AppColors.primary.withValues(alpha: .11),
      foregroundColor: AppColors.primary,
      disabledBackgroundColor: AppColors.disabledSurface,
      disabledForegroundColor: AppColors.textDisabled,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}
