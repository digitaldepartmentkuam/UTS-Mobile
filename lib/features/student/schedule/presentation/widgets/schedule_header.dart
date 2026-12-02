import 'dart:ui';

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
    final range = data.dates.isEmpty
        ? '—'
        : '${DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag()).format(data.dates.first)} — '
              '${DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag()).format(data.dates.last)}';

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .75),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.scheduleTitle,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.student.groupName.isEmpty
                          ? l10n.studentUiStudyGroup
                          : data.student.groupName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0x9E111111),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.scheduleSemester,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0x9E111111),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      key: const Key('schedule-term-selector'),
                      initialValue: data.term.idEnc,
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
                            color: Color(0x1A111111),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      items: data.terms
                          .map(
                            (term) => DropdownMenuItem(
                              value: term.idEnc,
                              child: Text(studentTermName(context, term.name)),
                            ),
                          )
                          .toList(),
                      onChanged: data.isChangingWeek
                          ? null
                          : (id) {
                              final term = data.terms
                                  .where((item) => item.idEnc == id)
                                  .firstOrNull;
                              if (term != null) {
                                ref
                                    .read(scheduleProvider.notifier)
                                    .selectAcademicTerm(term);
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _NavButton(
                          key: const Key('schedule-previous-week'),
                          icon: Icons.chevron_left,
                          enabled: !data.isChangingWeek && data.week > 1,
                          onPressed: () => ref
                              .read(scheduleProvider.notifier)
                              .changeWeek(-1),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                l10n.scheduleAcademicWeek(data.week),
                                style: const TextStyle(
                                  color: Color(0xFF111111),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                range,
                                style: const TextStyle(
                                  color: Color(0x9E111111),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _NavButton(
                          key: const Key('schedule-next-week'),
                          icon: Icons.chevron_right,
                          enabled:
                              !data.isChangingWeek &&
                              data.week < data.term.weeksCount,
                          onPressed: () =>
                              ref.read(scheduleProvider.notifier).changeWeek(1),
                        ),
                      ],
                    ),
                    if (data.week != currentWeek) ...[
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton.icon(
                          key: const Key('schedule-current-week'),
                          onPressed: data.isChangingWeek
                              ? null
                              : () => ref
                                    .read(scheduleProvider.notifier)
                                    .goToCurrentWeek(),
                          icon: const Icon(Icons.today_outlined, size: 18),
                          label: Text(l10n.scheduleCurrentWeek),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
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
  Widget build(BuildContext context) => IconButton.filledTonal(
    onPressed: enabled ? onPressed : null,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      backgroundColor: AppColors.primary.withValues(alpha: .11),
      foregroundColor: AppColors.primary,
      disabledBackgroundColor: const Color(0x0D111111),
      disabledForegroundColor: const Color(0x66111111),
    ),
  );
}
