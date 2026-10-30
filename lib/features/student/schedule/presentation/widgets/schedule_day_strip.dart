import 'package:flutter/material.dart';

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
  static const _names = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 86,
    child: ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      scrollDirection: Axis.horizontal,
      itemCount: dates.length.clamp(0, 6),
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, index) {
        final date = dates[index];
        final active = selected == index;
        return Semantics(
          button: true,
          selected: active,
          label: '${_names[index]} ${date.day}',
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
                    : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: active
                      ? AppColors.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                ),
                boxShadow: active
                    ? const [
                        BoxShadow(
                          color: Color(0x302456B8),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _names[index],
                    style: TextStyle(
                      fontSize: 12,
                      color: active
                          ? Theme.of(context).colorScheme.onPrimary
                                .withValues(alpha: .75)
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: active
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface,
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
