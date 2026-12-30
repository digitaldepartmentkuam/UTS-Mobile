import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;

import 'universal_app_bar.dart';

/// Keeps every tab alive, like an [IndexedStack], and slides between them: with the finger
/// on a swipe, by itself when [index] changes.
class SwipeTabStack extends StatefulWidget {
  const SwipeTabStack({
    super.key,
    required this.index,
    required this.tabs,
    this.sectionTab = 0,
    this.takesBack,
    this.swipe,
    this.sectionSlot = 1,
    this.header,
    required this.onPeek,
    required this.onChanged,
    this.onSettled,
    required this.children,
  });

  final int index;

  /// Children a swipe goes through, left to right. Any other child is a section opened from
  /// a tab: it has sideways lists of its own, so only a swipe from the left edge leaves it,
  /// for [sectionTab].
  final List<int> tabs;

  /// The tab the open section came from.
  final int sectionTab;

  /// Whether the system's Back goes between the tabs now: false when something above them
  /// takes it, null when it never does.
  final ValueGetter<bool>? takesBack;

  /// While a swipe moves the tabs, where it is between them, in places of [tabs]: 0.5 is
  /// halfway from the first to the second. Null when nothing is swiped.
  final ValueNotifier<double?>? swipe;

  /// The place in [tabs] that [swipe] gives a section.
  final int sectionSlot;

  /// One header for all [tabs], given the tab it is for now. It stays while they slide and
  /// leaves with them for a section, which has its own. Null: each has its own.
  final PreferredSizeWidget Function(int tab)? header;

  /// The child starts to show under the finger; it is not chosen yet.
  final ValueChanged<int> onPeek;
  final ValueChanged<int> onChanged;

  /// Only [index] is on the screen again.
  final VoidCallback? onSettled;
  final List<Widget> children;

  @override
  State<SwipeTabStack> createState() => _SwipeTabStackState();
}

class _SwipeTabStackState extends State<SwipeTabStack>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _edge = 20.0;
  static const _flick = 600.0;

  /// Where the current child stands, in widths of the screen; 0 is its place.
  late final _position = AnimationController.unbounded(vsync: this);

  /// The child beside the current one, and its side: -1 on the left, 1 on the right.
  int? _other;
  int _side = 1;

  /// The slide began under a finger, not by a choice in the dock.
  bool _swiped = false;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  int? _neighbour(int side) {
    final at = widget.tabs.indexOf(widget.index);
    if (at < 0) return side < 0 ? widget.sectionTab : null;
    final next = at + side;
    return next < 0 || next >= widget.tabs.length ? null : widget.tabs[next];
  }

  /// A section stands just to the right of the tab it is opened from.
  double _rank(int index) {
    final at = widget.tabs.indexOf(index);
    return at < 0 ? widget.tabs.indexOf(widget.sectionTab) + .5 : at.toDouble();
  }

  @override
  void didUpdateWidget(SwipeTabStack old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    if (_other == widget.index) {
      // The finger has already brought it: go on from there.
      _position.value += _side;
      _side = -_side;
    } else {
      if (_swiped) {
        _swiped = false;
        // Not now: the dock listens, and this is a build.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_swiped) widget.swipe?.value = null;
        });
      }
      // A page above that is leaving is motion enough.
      final covered =
          !(ModalRoute.of(context)?.secondaryAnimation?.isDismissed ?? true);
      final step = _rank(widget.index).compareTo(_rank(old.index));
      if (covered || step == 0) {
        _position.value = 0;
        _other = null;
        _settledAfterFrame();
        return;
      }
      _side = -step;
      _position.value = step.toDouble();
    }
    _other = old.index;
    _settle();
  }

  void _settledAfterFrame() =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _other == null) _settled();
      });

  void _settled() {
    _swiped = false;
    widget.swipe?.value = null;
    widget.onSettled?.call();
  }

  int _slot(int index) {
    final at = widget.tabs.indexOf(index);
    return at < 0 ? widget.sectionSlot : at;
  }

  void _reportSwipe() {
    final other = _other;
    if (!_swiped || other == null) return;
    final from = _slot(widget.index);
    widget.swipe?.value =
        from + (_slot(other) - from) * _position.value.abs().clamp(0.0, 1.0);
  }

  void _onSlide() {
    if (_position.isAnimating) _reportSwipe();
  }

  void _settle() {
    if (_reduceMotion) {
      _position.value = 0;
      _other = null;
      _settledAfterFrame();
      return;
    }
    _position
        .animateTo(
          0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        )
        .then((_) {
          if (!mounted) return;
          setState(() => _other = null);
          _settled();
        });
  }

  /// Where the system's Back leads; null on the first tab, where it closes the app.
  int? get _backTo {
    if (!widget.tabs.contains(widget.index)) return widget.sectionTab;
    return widget.index == widget.tabs.first ? null : widget.tabs.first;
  }

  // Android, navigated by gestures: the edge of the screen is the system's, and it reports
  // the swipe. What is behind follows the finger as it does behind a page.
  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent ||
        _backTo == null ||
        !(widget.takesBack?.call() ?? false) ||
        ModalRoute.of(context)?.isCurrent == false) {
      return false;
    }
    _stop();
    _moveTo(backEvent.progress, _backTo);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) =>
      _moveTo(backEvent.progress, _backTo);

  @override
  void handleCancelBackGesture() => _dragCancel();

  @override
  void handleCommitBackGesture() {
    final to = _backTo;
    if (to != null) widget.onChanged(to);
  }

  void _dragStart(DragStartDetails _) => _stop();

  void _stop() {
    _position.stop();
    if (_other == null) return;
    // Caught on the way: the new swipe starts from where this one was to end.
    setState(() => _other = null);
    _position.value = 0;
    _settled();
  }

  void _dragUpdate(DragUpdateDetails details) {
    final width = context.size?.width ?? 0;
    if (width == 0) return;
    final next = (_position.value + details.primaryDelta! / width).clamp(
      -1.0,
      1.0,
    );
    final side = next < 0 ? 1 : -1;
    _moveTo(next, next == 0 ? null : _neighbour(side));
  }

  /// Puts the current child [position] away from its place, with [neighbour] beside it.
  void _moveTo(double position, int? neighbour) {
    final side = position < 0 ? 1 : -1;
    _position.value = neighbour == null ? 0 : position;
    _swiped = neighbour != null;
    if (neighbour != _other) {
      setState(() {
        _other = neighbour;
        _side = side;
      });
      if (neighbour != null) widget.onPeek(neighbour);
    }
    if (neighbour == null) {
      widget.swipe?.value = null;
    } else {
      _reportSwipe();
    }
  }

  void _dragEnd(DragEndDetails details) {
    final other = _other;
    if (other == null) return;
    // Towards the neighbour is positive.
    final speed = -(details.primaryVelocity ?? 0) * _side;
    final far = _position.value.abs() > 0.35;
    if (speed > _flick || far && speed > -_flick) {
      widget.onChanged(other);
    } else {
      setState(_settle);
    }
  }

  void _dragCancel() {
    if (_other != null && !_position.isAnimating) setState(_settle);
  }

  @override
  void initState() {
    super.initState();
    _position.addListener(_onSlide);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _position.dispose();
    super.dispose();
  }

  /// The tab the header speaks for: past the middle of a swipe it is the next one.
  int get _headerTab {
    final other = _other;
    if (!widget.tabs.contains(widget.index)) return other ?? widget.sectionTab;
    return other != null &&
            widget.tabs.contains(other) &&
            _position.value.abs() > 0.5
        ? other
        : widget.index;
  }

  Widget _header(PreferredSizeWidget Function(int tab) header) {
    // Built once for a tab, not on every step of the slide.
    int? built;
    late PreferredSizeWidget bar;
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: AnimatedBuilder(
        animation: _position,
        builder: (context, _) {
          final other = _other;
          final onTab = widget.tabs.contains(widget.index);
          final besideTab = other != null && widget.tabs.contains(other);
          final tab = _headerTab;
          if (built != tab) {
            built = tab;
            bar = header(tab);
          }
          final shift = onTab
              ? (other == null || besideTab ? 0.0 : _position.value)
              : (besideTab ? _position.value + _side : 0.0);
          return Offstage(
            offstage: !onTab && !besideTab,
            child: IgnorePointer(
              ignoring: other != null,
              child: FractionalTranslation(
                translation: Offset(shift, 0),
                child: SizedBox(
                  height:
                      MediaQuery.paddingOf(context).top +
                      bar.preferredSize.height,
                  child: bar,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _child(int index) {
    final page = widget.children[index];
    final current = index == widget.index;
    final shown = current || index == _other;
    return Offstage(
      offstage: !shown,
      child: ExcludeFocus(
        excluding: !current,
        child: IgnorePointer(
          ignoring: _other != null,
          child: AnimatedBuilder(
            animation: _position,
            builder: (context, child) => FractionalTranslation(
              translation: Offset(
                shown ? _position.value + (current ? 0 : _side) : 0,
                0,
              ),
              child: child,
            ),
            child: RepaintBoundary(
              child: widget.header != null && widget.tabs.contains(index)
                  ? SharedHeaderScope(child: page)
                  : page,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTab = widget.tabs.contains(widget.index);
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragStart: isTab ? _dragStart : null,
      onHorizontalDragUpdate: isTab ? _dragUpdate : null,
      onHorizontalDragEnd: isTab ? _dragEnd : null,
      onHorizontalDragCancel: isTab ? _dragCancel : null,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < widget.children.length; i++) _child(i),
            if (widget.header case final header?) _header(header),
            if (!isTab)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: _edge,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onHorizontalDragStart: _dragStart,
                  onHorizontalDragUpdate: _dragUpdate,
                  onHorizontalDragEnd: _dragEnd,
                  onHorizontalDragCancel: _dragCancel,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The title of a header that stays while the tabs below it slide: it changes when the
/// swipe is halfway to the next tab.
class SwipeTabTitle extends StatelessWidget {
  const SwipeTabTitle({
    super.key,
    required this.titles,
    required this.index,
    required this.swipe,
  });

  final List<String> titles;
  final int index;
  final ValueNotifier<double?> swipe;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double?>(
      valueListenable: swipe,
      builder: (context, at, _) => FadingTitle(titles[at?.round() ?? index]),
    );
  }
}

/// A title that fades into the next one.
class FadingTitle extends StatelessWidget {
  const FadingTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final title = Text(text, key: ValueKey(text));
    if (MediaQuery.disableAnimationsOf(context)) return title;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: title,
    );
  }
}
