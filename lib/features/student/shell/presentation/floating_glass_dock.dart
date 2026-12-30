import 'package:material_ui/material_ui.dart';

export 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';

/// Outline icons for the three student dock destinations.
class StudentDockIcon extends StatelessWidget {
  const StudentDockIcon({
    super.key,
    required this.index,
    required this.color,
    required this.stroke,
  });

  final int index;
  final Color color;
  final double stroke;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(22, 22),
    painter: _StudentDockIconPainter(index, color, stroke),
  );
}

class _StudentDockIconPainter extends CustomPainter {
  static const _viewBoxSize = 24.0;
  const _StudentDockIconPainter(this.index, this.color, this.stroke);
  final int index;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _viewBoxSize, size.height / _viewBoxSize);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (index == 0) {
      final roof = Path()
        ..moveTo(3, 10)
        ..lineTo(12, 3)
        ..lineTo(21, 10);
      final house = Path()
        ..moveTo(5, 9)
        ..lineTo(5, 20)
        ..lineTo(19, 20)
        ..lineTo(19, 9);
      final door = Path()
        ..moveTo(9, 20)
        ..lineTo(9, 13)
        ..lineTo(15, 13)
        ..lineTo(15, 20);
      canvas.drawPath(roof, paint);
      canvas.drawPath(house, paint);
      canvas.drawPath(door, paint);
    } else if (index == 1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(3, 5, 18, 16),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.drawLine(const Offset(3, 10), const Offset(21, 10), paint);
      canvas.drawLine(const Offset(8, 3), const Offset(8, 7), paint);
      canvas.drawLine(const Offset(16, 3), const Offset(16, 7), paint);
    } else {
      canvas.drawCircle(const Offset(12, 8), 4, paint);
      final shoulders = Path()
        ..moveTo(4, 21)
        ..lineTo(4, 19)
        ..cubicTo(4, 13, 20, 13, 20, 19)
        ..lineTo(20, 21);
      canvas.drawPath(shoulders, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StudentDockIconPainter oldDelegate) =>
      index != oldDelegate.index ||
      color != oldDelegate.color ||
      stroke != oldDelegate.stroke;
}
