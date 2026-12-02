part of '../attendance_summary_screen.dart';

class _AttendanceScoreCard extends StatefulWidget {
  const _AttendanceScoreCard({required this.summary});

  final MyAttendanceSummary summary;

  @override
  State<_AttendanceScoreCard> createState() => _AttendanceScoreCardState();
}

class _AttendanceScoreCardState extends State<_AttendanceScoreCard> {
  static const _colors = [
    AppColors.primary,
    Color(0xFFB7791F),
    Color(0xFFB42318),
    Color(0xFF718096),
  ];

  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final counts = [
      widget.summary.present,
      widget.summary.late,
      widget.summary.absent,
      widget.summary.excused,
    ];
    final labels = [
      l10n.attendancePresentCount,
      l10n.attendanceLateCount,
      l10n.attendanceAbsentCount,
      l10n.attendanceExcusedCount,
    ];
    final total = counts.fold<int>(0, (sum, count) => sum + count);
    final percent = total == 0 ? null : counts[_selected] / total * 100;
    final segments = List.generate(
      4,
      (index) => (counts[index], _colors[index]),
    );

    return StudentGlassCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          children: [
            Text(
              l10n.attendanceRate,
              style: const TextStyle(
                color: Color(0xFF111111),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 156,
              height: 156,
              child: GestureDetector(
                key: const Key('attendance-ring'),
                onTapDown: (details) {
                  if (total == 0) return;
                  final position = details.localPosition - const Offset(78, 78);
                  final radius = position.distance;
                  if (radius < 53 || radius > 78) return;
                  final angle =
                      (math.atan2(position.dy, position.dx) +
                          math.pi / 2 +
                          2 * math.pi) %
                      (2 * math.pi);
                  var boundary = 0.0;
                  for (var index = 0; index < counts.length; index++) {
                    boundary += 2 * math.pi * counts[index] / total;
                    if (angle <= boundary) {
                      setState(() => _selected = index);
                      break;
                    }
                  }
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CustomPaint(
                        painter: _AttendanceRingPainter(segments, _selected),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          percent == null ? '—' : '${percent.round()}%',
                          key: const Key('attendance-category-percent'),
                          style: TextStyle(
                            color: _colors[_selected],
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          labels[_selected],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0x9E111111),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var row = 0; row < 2; row++) ...[
              Row(
                children: [
                  for (var column = 0; column < 2; column++) ...[
                    if (column > 0) const SizedBox(width: 12),
                    Expanded(
                      child: _LegendItem(
                        label: labels[row * 2 + column],
                        count: counts[row * 2 + column],
                        color: _colors[row * 2 + column],
                        selected: _selected == row * 2 + column,
                        onTap: () =>
                            setState(() => _selected = row * 2 + column),
                      ),
                    ),
                  ],
                ],
              ),
              if (row == 0) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? color.withValues(alpha: .10) : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? const Color(0xFF111111)
                      : const Color(0x9E111111),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AttendanceRingPainter extends CustomPainter {
  const _AttendanceRingPainter(this.segments, this.selected);

  final List<(int, Color)> segments;
  final int selected;

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<int>(0, (sum, segment) => sum + segment.$1);
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 8,
    );
    final track = Paint()
      ..color = const Color(0x14111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13;
    canvas.drawArc(rect, 0, 2 * 3.141592653589793, false, track);
    if (total == 0) return;

    var start = -3.141592653589793 / 2;
    for (var index = 0; index < segments.length; index++) {
      final (count, color) = segments[index];
      if (count <= 0) continue;
      final sweep = 2 * 3.141592653589793 * count / total;
      final gap = (sweep * .18).clamp(0.0, .045);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = index == selected ? 17 : 13
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, start + gap / 2, sweep - gap, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _AttendanceRingPainter oldDelegate) {
    if (selected != oldDelegate.selected) return true;
    for (var i = 0; i < segments.length; i++) {
      if (segments[i] != oldDelegate.segments[i]) return true;
    }
    return false;
  }
}
