// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../../shared/widgets/student_glass_card.dart';

const documentsSecondaryStyle = TextStyle(
  fontSize: 13,
  height: 1.35,
  color: AppColors.textSecondary,
);

EdgeInsets documentsPagePadding(BuildContext context) =>
    EdgeInsets.fromLTRB(16, 8, 16, FloatingGlassDock.clearance(context));

/// Строка списка: значок, название, под ним подробности, справа стрелка.
/// Каждый текст — одна строка, чтобы строки списка были одной высоты.
class DocumentsRow extends StatelessWidget {
  const DocumentsRow({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor = AppColors.textSecondary,
    this.details = const [],
    this.onTap,
  });

  /// Отступ разделителя до текста строки.
  static const textIndent = 58.0;

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<Widget> details;

  /// `null` — строка серая и не нажимается.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Icon(
              icon,
              size: 22,
              color: onTap == null ? AppColors.textMuted : iconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: onTap == null
                        ? AppColors.textMuted
                        : AppColors.text,
                  ),
                ),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: detail,
                  ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ],
      ),
    ),
  );
}

/// Янтарный значков для текста слишком светлый.
Color documentsTextColor(Color color) =>
    color == AppColors.warning ? AppColors.warningText : color;

/// Значок на подложке своего цвета.
class DocumentsIconTile extends StatelessWidget {
  const DocumentsIconTile(
    this.icon, {
    super.key,
    this.color = AppColors.primary,
    this.size = 32,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(size * .34),
    ),
    child: Icon(icon, size: size * .56, color: color),
  );
}

/// Шапка внутренней страницы: что это, в каком состоянии и подробности.
class DocumentsHero extends StatelessWidget {
  const DocumentsHero({
    super.key,
    required this.icon,
    required this.title,
    this.color = AppColors.primary,
    this.status,
    this.statusKey,
    this.lines = const [],
  });

  final IconData icon;
  final String title;
  final Color color;
  final String? status;
  final Key? statusKey;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        // Один заголовок стоит по центру значка, длинный текст — от его верха.
        crossAxisAlignment: status == null && lines.every((l) => l.isEmpty)
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          DocumentsIconTile(icon, color: color, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                if (status case final status?)
                  Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      status,
                      key: statusKey,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: documentsTextColor(color),
                      ),
                    ),
                  ),
                for (final line in lines)
                  if (line.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(line, style: documentsSecondaryStyle),
                    ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Шаг цепочки подписей.
class DocumentsStep {
  const DocumentsStep({
    required this.icon,
    required this.title,
    this.color = AppColors.primary,
    this.lines = const [],
  });

  final IconData icon;
  final String title;
  final Color color;
  final List<String> lines;
}

/// Подписанты по порядку, соединённые линией.
class DocumentsSteps extends StatelessWidget {
  const DocumentsSteps({
    super.key,
    required this.title,
    required this.steps,
    this.done,
  });

  final String title;
  final List<DocumentsStep> steps;

  /// Сколько шагов пройдено. `null` — цепочка ещё не началась.
  final int? done;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ),
              if (done case final done?)
                Text(
                  '${localizedNumber(context, done)} / '
                  '${localizedNumber(context, steps.length)}',
                  style: documentsSecondaryStyle.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (done case final done?) ...[
            const SizedBox(height: 10),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: done / steps.length,
                minHeight: 5,
                borderRadius: BorderRadius.circular(3),
                color: AppColors.success,
                backgroundColor: AppColors.success.withValues(alpha: .12),
              ),
            ),
          ],
          const SizedBox(height: 14),
          for (final (index, step) in steps.indexed)
            _step(step, last: index == steps.length - 1),
        ],
      ),
    ),
  );

  Widget _step(DocumentsStep step, {required bool last}) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          children: [
            DocumentsIconTile(step.icon, color: step.color),
            if (!last)
              Expanded(
                child: Container(
                  width: 2,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: AppColors.outline,
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5, bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                for (final line in step.lines)
                  Text(line, style: documentsSecondaryStyle),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Подпись слева сверху, значение под ней: длинные ФИО помещаются целиком.
class DocumentsValue extends StatelessWidget {
  const DocumentsValue({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.trailing,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Row(
      children: [
        if (icon case final icon?) ...[
          DocumentsIconTile(icon, color: AppColors.textSecondary),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: documentsSecondaryStyle),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Предупреждение или отказ внутри страницы.
class DocumentsNotice extends StatelessWidget {
  const DocumentsNotice({
    super.key,
    required this.title,
    this.lines = const [],
    this.isError = false,
  });

  final String title;
  final List<String> lines;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.error : AppColors.warningText;
    return Semantics(
      liveRegion: isError,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isError
              ? AppColors.errorContainer
              : AppColors.warningContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              size: 20,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        line,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Кнопка на всю ширину с индикатором.
class DocumentsButton extends StatelessWidget {
  const DocumentsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.primary = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (icon != null)
          Icon(icon, size: 20),
        if (busy || icon != null) const SizedBox(width: 8),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    const size = Size.fromHeight(50);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: primary
          ? FilledButton(
              onPressed: busy ? null : onPressed,
              style: FilledButton.styleFrom(minimumSize: size),
              child: child,
            )
          : OutlinedButton(
              onPressed: busy ? null : onPressed,
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                foregroundColor: AppColors.primary,
              ),
              child: child,
            ),
    );
  }
}
