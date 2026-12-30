import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';

const _dockShadow = AppColors.dockShadow;

typedef GlassDockIconBuilder = Widget Function(Color color, double stroke);

/// One destination in [FloatingGlassDock].
class GlassDockTab {
  const GlassDockTab({
    required this.label,
    required this.icon,
    this.semanticsKey,
    this.badgeCount = 0,
  });

  final String label;
  final GlassDockIconBuilder icon;
  final Key? semanticsKey;
  final int badgeCount;
}

/// Floating glass navigation used by the student shell and admissions home.
///
/// Colors can be changed through [primary].
class FloatingGlassDock extends StatefulWidget {
  static const barHeight = 76.0;
  static const _bottomGap = 10.0;
  static const _contentGap = 16.0;

  static double bottomOffset(BuildContext context) =>
      _bottomGap + MediaQuery.paddingOf(context).bottom;

  /// Fills the stack with the route content that sits behind the dock.
  static Widget positionedContent({required Widget child}) =>
      Positioned.fill(child: _DockScope(child: child));

  /// Bottom inset that keeps the last scroll item above this dock.
  ///
  /// Use the scroll view's context so any inset consumed by an enclosing
  /// SafeArea is excluded. Both the content and dock resize with the shell
  /// when the keyboard opens.
  static double clearance(
    BuildContext context, {
    double spacing = _contentGap,
  }) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final hasDock =
        context.dependOnInheritedWidgetOfExactType<_DockScope>() != null;
    return safeBottom +
        (hasDock ? barHeight + _bottomGap + _contentGap : spacing);
  }

  const FloatingGlassDock({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.primary = AppColors.primary,
    this.swipe,
  }) : assert(tabs.length >= 2);

  final List<GlassDockTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color primary;

  /// Where a swipe over the pages is between the tabs; the highlight goes along with it.
  /// Null: it stands at [selectedIndex].
  final ValueListenable<double?>? swipe;

  @override
  State<FloatingGlassDock> createState() => _FloatingGlassDockState();
}

class _DockScope extends InheritedWidget {
  const _DockScope({required super.child});

  @override
  bool updateShouldNotify(_DockScope oldWidget) => false;
}

class _FloatingGlassDockState extends State<FloatingGlassDock> {
  static const _buttonHeight = 64.0;
  static const _gap = 4.0;
  static const _noSwipe = AlwaysStoppedAnimation<double?>(null);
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

  double _centerFor(num index) =>
      6 + index * (_buttonWidth + _gap) + _buttonWidth / 2;
  double _selectedLensX() => _centerFor(widget.selectedIndex) - _lensWidth / 2;
  double _maxLensX() =>
      6 + widget.tabs.length * (_buttonWidth + _gap) - _gap - _lensWidth;

  int _nearest(double x) {
    final contentX =
        x + (_scrollController.hasClients ? _scrollController.offset : 0);
    final slot = ((contentX - 6) / (_buttonWidth + _gap)).floor();
    return slot.clamp(0, widget.tabs.length - 1);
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
        _maxLensX(),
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
          _maxLensX(),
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
        final count = widget.tabs.length;
        _viewportWidth = constraints.maxWidth;
        _buttonWidth = (constraints.maxWidth - 12 - _gap * (count - 1)) / count;
        _lensWidth = math.min(72, _buttonWidth - 8);
        final lift = _dragging && _start != null
            ? ((_start!.dy - _fingerY) * .28).clamp(-3.0, 12.0)
            : 0.0;
        final accent = widget.primary;
        return Semantics(
          label: context.l10n.studentUiNavigation,
          explicitChildNodes: true,
          child: SizedBox(
            height: FloatingGlassDock.barHeight,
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
                          height: FloatingGlassDock.barHeight,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              ValueListenableBuilder<double?>(
                                valueListenable: widget.swipe ?? _noSwipe,
                                builder: (context, swipe, lens) =>
                                    AnimatedPositioned(
                                      duration: _dragging || swipe != null
                                          ? Duration.zero
                                          : _duration(350),
                                      curve: Curves.easeOutBack,
                                      left: _dragging
                                          ? _lensX
                                          : swipe != null
                                          ? _centerFor(swipe) - _lensWidth / 2
                                          : _selectedLensX(),
                                      top: 12 - lift,
                                      width: _lensWidth,
                                      height: 52,
                                      child: lens!,
                                    ),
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
                                    for (var i = 0; i < count; i++) ...[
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
    final tab = widget.tabs[index];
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
    final color = active ? primary : AppColors.text.withValues(alpha: .62);
    return Semantics(
      key: tab.semanticsKey,
      button: true,
      selected: active,
      label: tab.label,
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
                            tab.icon(color, active ? 2.2 : 1.8),
                            if (tab.badgeCount > 0)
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
                                    tab.badgeCount >= 100
                                        ? '99+'
                                        : tab.badgeCount >= 10
                                        ? '9+'
                                        : '${tab.badgeCount}',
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
                        height: 16,
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.3,
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Geist',
                              fontFamilyFallback: const ['Inter', 'Arial'],
                              fontSize: 10,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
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
