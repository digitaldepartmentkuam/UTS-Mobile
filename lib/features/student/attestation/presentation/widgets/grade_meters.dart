import 'dart:math' as math;

// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../domain/attestation_models.dart';
import '../grades_labels.dart';

/// Длина дуги и полосы. Оценки сервера — по шкале 0–100.
double _share(num? value) => ((value ?? 0) / 100).clamp(0, 1).toDouble();

class _Growing extends StatelessWidget {
  const _Growing({required this.share, required this.builder});

  final double share;
  final Widget Function(double share) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: share),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 600),
    curve: Curves.easeOutCubic,
    builder: (_, value, _) => builder(value),
  );
}

/// Кольцо с главным числом: итог, а пока его нет — рейтинг допуска.
/// Засечка на кольце рейтинга — порог допуска.
class GradeRing extends StatelessWidget {
  const GradeRing({
    super.key,
    required this.subject,
    required this.minimum,
    this.size = 54,
  });

  final AttestationSubject subject;
  final int? minimum;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isFinal = subject.finalMark != null;
    final value = isFinal
        ? subject.finalMark
        : subject.unavailable
        ? null
        : subject.rating;
    // Цвет говорит о допуске. Итог не оцениваем: порога для него сервер не даёт.
    final color = switch (isFinal ? null : subject.admitted) {
      _ when value == null => AppColors.textSecondary,
      true => AppColors.success,
      false => AppColors.error,
      null => AppColors.primary,
    };
    return SizedBox(
      width: size,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: size,
            child: _Growing(
              share: _share(value),
              builder: (share) => CustomPaint(
                painter: _RingPainter(
                  share: share,
                  mark: isFinal || value == null || minimum == null
                      ? null
                      : _share(minimum),
                  color: color,
                  stroke: size * .1,
                ),
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(size * .18),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        gradesScore(context, value),
                        style: TextStyle(
                          fontSize: size * .33,
                          fontWeight: FontWeight.w800,
                          color: value == null
                              ? AppColors.textMuted
                              : AppColors.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              isFinal ? l.gradesFinal : l.gradesRating,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.share,
    required this.mark,
    required this.color,
    required this.stroke,
  });

  final double share;
  final double? mark;
  final Color color;
  final double stroke;

  static const _top = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: .12);
    canvas.drawCircle(center, radius, paint);
    if (share > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        _top,
        share * 2 * math.pi,
        false,
        paint..color = color,
      );
    }
    if (mark case final mark?) {
      final angle = _top + mark * 2 * math.pi;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (radius - stroke / 2),
        center + direction * (radius + stroke / 2),
        Paint()
          ..strokeWidth = 2
          ..color = AppColors.text,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.share != share ||
      old.mark != mark ||
      old.color != color ||
      old.stroke != stroke;
}

/// Оценка словом или числом: «нет оценки» не спутать с нулём.
class GradeValue extends StatelessWidget {
  const GradeValue(this.value, {super.key, this.size = 16});

  final num? value;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    value == null ? context.l10n.gradesNoMark : gradesScore(context, value),
    style: value == null
        ? const TextStyle(fontSize: 12, color: AppColors.textSecondary)
        : TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: value == 0 ? AppColors.error : AppColors.text,
          ),
  );
}

/// Оценка с тонкой полосой. Ноль красный, без оценки полоса серая.
class GradeBar extends StatelessWidget {
  const GradeBar(this.label, this.value, {super.key});

  final String label;
  final num? value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
      // Одна высота у числа и слов, чтобы полосы стояли вровень.
      SizedBox(
        height: MediaQuery.textScalerOf(context).scale(16) * 1.4,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: GradeValue(value),
        ),
      ),
      const SizedBox(height: 4),
      _Growing(
        share: _share(value),
        builder: (share) => Container(
          height: 4,
          alignment: AlignmentDirectional.centerStart,
          decoration: BoxDecoration(
            color: value == null
                ? AppColors.subtleSurface
                : value == 0
                ? AppColors.error.withValues(alpha: .12)
                : AppColors.primary.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(2),
          ),
          child: FractionallySizedBox(
            widthFactor: share,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// Полосы оценок в один ряд, одинаковой ширины.
class GradeBars extends StatelessWidget {
  const GradeBars(this.items, {super.key});

  final List<(String, num?)> items;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, (label, value)) in items.indexed) ...[
        if (index > 0) const SizedBox(width: 10),
        Expanded(child: GradeBar(label, value)),
      ],
    ],
  );
}
