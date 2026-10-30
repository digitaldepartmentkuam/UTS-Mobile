import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../application/schedule_controller.dart';
import '../../domain/schedule_models.dart';

class ScheduleHeader extends ConsumerWidget {
  const ScheduleHeader({super.key, required this.data});
  final ScheduleState data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentWeek = academicWeek(data.term, DateTime.now());
    final range = data.dates.isEmpty
        ? '—'
        : '${DateFormat('dd.MM').format(data.dates.first)} — '
              '${DateFormat('dd.MM').format(data.dates.last)}';
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.scheduleTitle,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data.student.groupName.isEmpty
                    ? 'Учебная группа'
                    : data.student.groupName,
                style: const TextStyle(color: Color(0xFFDDE8FF), fontSize: 15),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('schedule-term-selector'),
                initialValue: data.term.idEnc,
                dropdownColor: Colors.white,
                iconEnabledColor: AppColors.primary,
                decoration: InputDecoration(
                  labelText: 'Семестр',
                  labelStyle: const TextStyle(color: AppColors.primaryText),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: data.terms
                    .map(
                      (term) => DropdownMenuItem(
                        value: term.idEnc,
                        child: Text(term.name),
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
              const SizedBox(height: 18),
              Row(
                children: [
                  _NavButton(
                    key: const Key('schedule-previous-week'),
                    icon: Icons.chevron_left,
                    enabled: !data.isChangingWeek && data.week > 1,
                    onPressed: () =>
                        ref.read(scheduleProvider.notifier).changeWeek(-1),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${data.week}-я учебная неделя',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          range,
                          style: const TextStyle(
                            color: Color(0xFFDDE8FF),
                            fontSize: 13,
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
                const SizedBox(height: 10),
                Center(
                  child: TextButton.icon(
                    key: const Key('schedule-current-week'),
                    onPressed: data.isChangingWeek
                        ? null
                        : () => ref
                              .read(scheduleProvider.notifier)
                              .goToCurrentWeek(),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    icon: const Icon(Icons.today_outlined, size: 18),
                    label: Text(
                      AppLocalizations.of(context)!.scheduleCurrentWeek,
                    ),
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
      backgroundColor: Colors.white.withValues(alpha: .15),
      foregroundColor: Colors.white,
      disabledBackgroundColor: Colors.white.withValues(alpha: .06),
      disabledForegroundColor: Colors.white38,
    ),
  );
}
