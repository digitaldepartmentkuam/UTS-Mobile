import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/constants/app_colors.dart';

class ScheduleDayStrip extends StatelessWidget {
  const ScheduleDayStrip({
    super.key,
    required this.dates,
    required this.selected,
    required this.hasLessons,
    required this.onChanged,
  });

  final List<DateTime> dates;
  final int selected;
  final bool Function(DateTime date) hasLessons;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 86,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        scrollDirection: Axis.horizontal,
        itemCount: dates.length.clamp(0, 6),
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final date = dates[index];
          final active = selected == index;

          final dayName = DateFormat.E(locale).format(date);

          return Semantics(
            button: true,
            selected: active,
            label: '$dayName ${date.day}',
            child: InkWell(
              key: Key('schedule-day-$index'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 54,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primary
                      : Colors.white.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active
                        ? AppColors.primary
                        : Colors.white.withValues(alpha: .75),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: active
                          ? AppColors.primary.withValues(alpha: .18)
                          : const Color(0x10000000),
                      blurRadius: active ? 12 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      dayName,
                      style: TextStyle(
                        fontSize: 12,
                        color: active
                            ? colorScheme.onPrimary.withValues(alpha: .75)
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: active
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                      ),
                    ),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hasLessons(date)
                            ? (active ? Colors.white : AppColors.primary)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
