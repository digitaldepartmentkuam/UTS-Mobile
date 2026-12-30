import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';

/// One kind of study time: a short caption, the full name for the screen
/// reader, and the number of hours.
class StudyHourEntry {
  const StudyHourEntry({
    required this.label,
    required this.spoken,
    required this.hours,
  });

  final String label;
  final String spoken;
  final double hours;
}

/// Lectures, practice, labs, SROP and SRO on one line: "30 Лекции · 15 Практика".
///
/// The hour letter is omitted so four kinds fit. A narrow phone scales the
/// line down instead of wrapping it. Screen readers still hear the full unit.
class StudyHoursStrip extends StatelessWidget {
  const StudyHoursStrip({required this.entries, super.key});

  final List<StudyHourEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    const style = TextStyle(fontSize: 13, height: 1.2);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, entry) in entries.indexed) ...[
            if (index > 0)
              const Text(
                ' · ',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  color: AppColors.textSecondary,
                ),
              ),
            Semantics(
              label:
                  '${entry.spoken}, ${l10n.studentUiHourValue(localizedNumber(context, entry.hours))}',
              child: Text.rich(
                TextSpan(
                  style: style,
                  children: [
                    TextSpan(
                      text: localizedNumber(context, entry.hours),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    TextSpan(
                      text: ' ${entry.label}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                maxLines: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
