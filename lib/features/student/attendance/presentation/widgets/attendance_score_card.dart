part of '../attendance_summary_screen.dart';

// Геометрия рисунка и hit-test используют одну систему координат.
const _ringDiameter = 156.0;
const _ringOuterRadius = _ringDiameter / 2;
const _ringCenter = Offset(_ringOuterRadius, _ringOuterRadius);
const _ringInnerHitRadius = 53.0;
const _ringInset = 8.0;
const _ringStroke = 13.0;
const _ringSelectedStroke = 17.0;
const _ringFullTurn = 2 * math.pi;
const _ringStartAngle = -math.pi / 2;
const _ringGapRatio = .18;
const _ringMaxGap = .045;
const _legendColumns = 2;
const _legendItemRadius = BorderRadius.all(Radius.circular(10));

class _AttendanceScoreCard extends StatefulWidget {
  const _AttendanceScoreCard({required this.summary, required this.termName});
  final String? termName;

  final MyAttendanceSummary summary;

  @override
  State<_AttendanceScoreCard> createState() => _AttendanceScoreCardState();
}

class _AttendanceScoreCardState extends State<_AttendanceScoreCard> {
  static const _colors = [
    AppColors.primary,
    AppColors.attendanceLate,
    AppColors.error,
    AppColors.attendanceExcused,
  ];

  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final largeText = MediaQuery.textScalerOf(context).scale(28) > 36;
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
      counts.length,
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
                color: AppColors.text,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (widget.termName case final name?)
              Text(
                name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: _ringDiameter,
              height: _ringDiameter,
              child: GestureDetector(
                key: const Key('attendance-ring'),
                onTapDown: (details) {
                  if (total == 0) return;
                  final position = details.localPosition - _ringCenter;
                  final radius = position.distance;
                  if (radius < _ringInnerHitRadius ||
                      radius > _ringOuterRadius) {
                    return;
                  }
                  final angle =
                      (math.atan2(position.dy, position.dx) -
                          _ringStartAngle +
                          _ringFullTurn) %
                      _ringFullTurn;
                  var boundary = 0.0;
                  for (var index = 0; index < counts.length; index++) {
                    boundary += _ringFullTurn * counts[index] / total;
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
                        painter: _AttendanceRingPainter(
                          segments,
                          _selected,
                          total,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: _ringInnerHitRadius * 2,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              percent == null ? '—' : '${percent.round()}%',
                              key: const Key('attendance-category-percent'),
                              style: TextStyle(
                                color: _colors[_selected],
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (!largeText)
                          Text(
                            labels[_selected],
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (largeText) Text(labels[_selected], textAlign: TextAlign.center),
            const SizedBox(height: 16),
            for (var row = 0; row < 2; row++) ...[
              Row(
                children: [
                  for (var column = 0; column < _legendColumns; column++) ...[
                    if (column > 0) const SizedBox(width: 12),
                    Expanded(
                      child: _LegendItem(
                        label: labels[row * _legendColumns + column],
                        count: counts[row * _legendColumns + column],
                        color: _colors[row * _legendColumns + column],
                        selected: _selected == row * _legendColumns + column,
                        onTap: () => setState(
                          () => _selected = row * _legendColumns + column,
                        ),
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
    borderRadius: _legendItemRadius,
    child: InkWell(
      onTap: onTap,
      borderRadius: _legendItemRadius,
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
                  color: selected ? AppColors.text : AppColors.textSecondary,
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
  const _AttendanceRingPainter(this.segments, this.selected, this.total);

  final List<(int, Color)> segments;
  final int selected;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - _ringInset,
    );
    final track = Paint()
      ..color = AppColors.subtleSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringStroke;
    canvas.drawArc(rect, 0, _ringFullTurn, false, track);
    if (total == 0) return;

    var start = _ringStartAngle;
    for (var index = 0; index < segments.length; index++) {
      final (count, color) = segments[index];
      if (count <= 0) continue;
      final sweep = _ringFullTurn * count / total;
      final gap = (sweep * _ringGapRatio).clamp(0.0, _ringMaxGap);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = index == selected ? _ringSelectedStroke : _ringStroke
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
