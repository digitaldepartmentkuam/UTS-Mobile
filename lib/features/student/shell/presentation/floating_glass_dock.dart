import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';

const _dockShadow = Color(0x17000000);

/// The mobile navigation surface. Colors can be changed through [primary].
class FloatingGlassDock extends StatefulWidget {
  const FloatingGlassDock({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.badgeCounts = const [0, 0, 0],
    this.primary = AppColors.primary,
  }) : assert(labels.length == 3),
       assert(badgeCounts.length == 3);

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<int> badgeCounts;
  final Color primary;

  @override
  State<FloatingGlassDock> createState() => _FloatingGlassDockState();
}

class _FloatingGlassDockState extends State<FloatingGlassDock> {
  static const _buttonHeight = 64.0;
  static const _gap = 4.0;
  final ScrollController _scrollController = ScrollController();
  Timer? _frameTimer;
  Offset? _start;
  double _fingerX = 0;
  double _fingerY = 0;
  double _lensX = 0;
  double _lensTargetX = 0;
  double _viewportWidth = 0;
  double _buttonWidth = 0;
  double _lensWidth = 0;
  int? _hovered;
  int? _focused;
  bool _dragging = false;
  bool _pressed = false;
  int? _pressedIndex;
  DateTime? _lastFrame;
  DateTime? _ignoreTapUntil;

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  Duration _duration(int ms) =>
      _reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  @override
  void didUpdateWidget(covariant FloatingGlassDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _centerSelected();
      });
    }
  }

  @override
  void dispose() {
    _frameTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  double _centerFor(int index) =>
      6 + index * (_buttonWidth + _gap) + _buttonWidth / 2;
  double _selectedLensX() => _centerFor(widget.selectedIndex) - _lensWidth / 2;

  int _nearest(double x) {
    final contentX =
        x + (_scrollController.hasClients ? _scrollController.offset : 0);
    final slot = ((contentX - 6) / (_buttonWidth + _gap)).floor();
    return slot.clamp(0, widget.labels.length - 1);
  }

  void _centerSelected() {
    if (!_scrollController.hasClients || _viewportWidth == 0) return;
    final target = (_centerFor(widget.selectedIndex) - _viewportWidth / 2)
        .clamp(0.0, _scrollController.position.maxScrollExtent);
    if (_reduceMotion) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onDown(PointerDownEvent event) {
    if (_ignoreTapUntil case final until? when DateTime.now().isBefore(until)) {
      return;
    }
    _start = event.localPosition;
    _fingerX = event.localPosition.dx;
    _fingerY = event.localPosition.dy;
    _lensX = _selectedLensX();
    _lensTargetX = _lensX;
    setState(() {
      _pressed = true;
      _pressedIndex = _nearest(event.localPosition.dx);
    });
  }

  void _onMove(PointerMoveEvent event) {
    final start = _start;
    if (start == null) return;
    _fingerX = event.localPosition.dx;
    _fingerY = event.localPosition.dy;
    if (!_dragging && (event.localPosition - start).distance > 5) {
      _dragging = true;
      _lastFrame = DateTime.now();
      _frameTimer?.cancel();
      _frameTimer = Timer.periodic(
        const Duration(milliseconds: 16),
        (_) => _tick(),
      );
    }
    if (_dragging) {
      final offset = _scrollController.hasClients
          ? _scrollController.offset
          : 0.0;
      _lensTargetX = (_fingerX + offset - _lensWidth / 2).clamp(
        6.0,
        6 + widget.labels.length * (_buttonWidth + _gap) - _gap - _lensWidth,
      );
      setState(() {});
    }
  }

  void _tick() {
    if (!mounted || !_dragging) return;
    final now = DateTime.now();
    final dt = now.difference(_lastFrame ?? now).inMilliseconds.clamp(1, 40);
    _lastFrame = now;
    final blend = 1 - math.exp(-dt / 42);
    _lensX += (_lensTargetX - _lensX) * blend;
    if (_scrollController.hasClients) {
      final edge = _fingerX < 32
          ? -((32 - _fingerX) / 32).clamp(0, 1) * 9
          : _fingerX > _viewportWidth - 32
          ? ((_fingerX - (_viewportWidth - 32)) / 32).clamp(0, 1) * 9
          : 0.0;
      if (edge != 0) {
        final next = (_scrollController.offset + edge).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController.jumpTo(next);
        _lensTargetX = (_fingerX + next - _lensWidth / 2).clamp(
          6.0,
          6 + widget.labels.length * (_buttonWidth + _gap) - _gap - _lensWidth,
        );
      }
    }
    setState(() {});
  }

  void _onUp(PointerUpEvent event) {
    final start = _start;
    if (start == null) return;
    final wasDragging = _dragging;
    final index = _nearest(event.localPosition.dx);
    _endGesture();
    if (wasDragging) {
      _ignoreTapUntil = DateTime.now().add(const Duration(milliseconds: 350));
    }
    widget.onSelected(index);
  }

  void _endGesture() {
    _frameTimer?.cancel();
    _frameTimer = null;
    _start = null;
    setState(() {
      _dragging = false;
      _pressed = false;
      _pressedIndex = null;
    });
  }

  void _onCancel(PointerCancelEvent event) => _endGesture();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportWidth = constraints.maxWidth;
        _buttonWidth = (constraints.maxWidth - 12 - _gap * 2) / 3;
        _lensWidth = math.min(72, _buttonWidth - 8);
        final lift = _dragging && _start != null
            ? ((_start!.dy - _fingerY) * .28).clamp(-3.0, 12.0)
            : 0.0;
        final lensLeft = _dragging ? _lensX : _selectedLensX();
        final accent = widget.primary;
        return Semantics(
          label: context.l10n.studentUiNavigation,
          explicitChildNodes: true,
          child: SizedBox(
            height: 76,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: _dockShadow,
                    blurRadius: 28,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .48),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: AppColors.text.withValues(alpha: .065),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _onDown,
                      onPointerMove: _onMove,
                      onPointerUp: _onUp,
                      onPointerCancel: _onCancel,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        physics: const NeverScrollableScrollPhysics(),
                        child: SizedBox(
                          width: constraints.maxWidth,
                          height: 76,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedPositioned(
                                duration: _dragging
                                    ? Duration.zero
                                    : _duration(350),
                                curve: Curves.easeOutBack,
                                left: lensLeft,
                                top: 12 - lift,
                                width: _lensWidth,
                                height: 52,
                                child: AnimatedScale(
                                  scale: _pressed ? 1.18 : 1.08,
                                  duration: _duration(180),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(26),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 12,
                                        sigmaY: 12,
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: .22,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            26,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: .3,
                                            ),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: _dragging ? .11 : .07,
                                              ),
                                              blurRadius: _dragging ? 16 : 10,
                                              offset: Offset(
                                                0,
                                                _dragging ? 5 : 3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 6,
                                top: 6,
                                right: 6,
                                height: _buttonHeight,
                                child: Row(
                                  children: [
                                    for (var i = 0; i < 3; i++) ...[
                                      if (i != 0) const SizedBox(width: _gap),
                                      SizedBox(
                                        width: _buttonWidth,
                                        child: _tab(i, lift, accent),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tab(int index, double lift, Color primary) {
    final active = index == widget.selectedIndex;
    final center = _centerFor(index);
    final distance =
        (_fingerX +
                (_scrollController.hasClients ? _scrollController.offset : 0) -
                center)
            .abs();
    final proximity = _dragging
        ? math
              .pow(math.max(0.0, 1 - distance / (_buttonWidth * 1.1)), 2)
              .toDouble()
        : 0.0;
    final scale = _dragging
        ? 1 + proximity * .34
        : _pressedIndex == index
        ? 1.18
        : active
        ? 1.06
        : 1.0;
    final offsetY = _dragging ? -proximity * (3 + lift) : 0.0;
    return Semantics(
      key: Key(
        [
          'student-tab-home',
          'student-tab-schedule',
          'student-tab-profile',
        ][index],
      ),
      button: true,
      selected: active,
      label: widget.labels[index],
      onTap: () => widget.onSelected(index),
      child: FocusableActionDetector(
        onShowFocusHighlight: (focused) =>
            setState(() => _focused = focused ? index : null),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onSelected(index);
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = index),
          onExit: (_) => setState(() => _hovered = null),
          child: AnimatedContainer(
            duration: _duration(200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: _focused == index
                  ? Border.all(color: primary, width: 2)
                  : null,
              color: !active && _hovered == index
                  ? Colors.white.withValues(alpha: .20)
                  : Colors.transparent,
            ),
            child: Center(
              child: AnimatedContainer(
                duration: _duration(_dragging ? 100 : 560),
                curve: Curves.easeOutCubic,
                transformAlignment: Alignment.center,
                transform: Matrix4.translationValues(0, offsetY, 0)
                  ..scaleByDouble(scale, scale, 1, 1),
                child: SizedBox(
                  height: 44,
                  width: math.min(72, _buttonWidth - 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _DockIcon(
                              index: index,
                              color: active
                                  ? primary
                                  : AppColors.text.withValues(alpha: .62),
                              stroke: active ? 2.2 : 1.8,
                            ),
                            if (widget.badgeCounts[index] > 0)
                              Positioned(
                                top: -8,
                                right: -8,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primary,
                                    border: Border.all(color: Colors.white),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    widget.badgeCounts[index] >= 100
                                        ? '99+'
                                        : widget.badgeCounts[index] >= 10
                                        ? '9+'
                                        : '${widget.badgeCounts[index]}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.onPrimary,
                                      fontSize: 9,
                                      height: 1.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 12,
                        child: Text(
                          widget.labels[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontFamilyFallback: const ['Inter', 'Arial'],
                            fontSize: 10,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? primary
                                : AppColors.text.withValues(alpha: .62),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockIcon extends StatelessWidget {
  const _DockIcon({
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
    painter: _DockIconPainter(index, color, stroke),
  );
}

class _DockIconPainter extends CustomPainter {
  static const _viewBoxSize = 24.0;
  const _DockIconPainter(this.index, this.color, this.stroke);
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
  bool shouldRepaint(covariant _DockIconPainter oldDelegate) =>
      index != oldDelegate.index ||
      color != oldDelegate.color ||
      stroke != oldDelegate.stroke;
}
