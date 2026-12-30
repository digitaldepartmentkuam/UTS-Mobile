import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;

/// A page slides in from the right and follows the finger back, as on iOS. On Android the
/// system owns the edge of the screen when it is navigated by gestures and reports the
/// swipe; with buttons the page sees the swipe itself.
class SwipeBackPageTransitionsBuilder extends PageTransitionsBuilder {
  const SwipeBackPageTransitionsBuilder({this.enabled = true});

  /// False: something above takes the system's swipe.
  final bool enabled;

  static const _slide = CupertinoPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 350);

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _slide.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _SystemBackSwipe(
    route: route,
    enabled: enabled,
    child: _slide.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    ),
  );
}

class _SystemBackSwipe extends StatefulWidget {
  const _SystemBackSwipe({
    required this.route,
    required this.enabled,
    required this.child,
  });

  final PageRoute<dynamic> route;
  final bool enabled;
  final Widget child;

  @override
  State<_SystemBackSwipe> createState() => _SystemBackSwipeState();
}

class _SystemBackSwipeState extends State<_SystemBackSwipe>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    final route = widget.route;
    if (!widget.enabled ||
        backEvent.isButtonEvent ||
        !route.isCurrent ||
        !route.popGestureEnabled) {
      return false;
    }
    route.handleStartBackGesture(progress: 1 - backEvent.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) => widget
      .route
      .handleUpdateBackGestureProgress(progress: 1 - backEvent.progress);

  @override
  void handleCancelBackGesture() => widget.route.handleCancelBackGesture();

  @override
  void handleCommitBackGesture() {
    final route = widget.route;
    final navigator = route.navigator;
    if (navigator == null) return;
    // The route's own commit starts the leaving over from the full page: a jump back under
    // the finger. A plain pop goes on from where the page is.
    if (route.isCurrent) navigator.pop();
    final animation = route.animation;
    if (animation == null || !animation.isAnimating) {
      navigator.didStopUserGesture();
      return;
    }
    late final AnimationStatusListener stopped;
    stopped = (status) {
      if (status.isAnimating) return;
      animation.removeStatusListener(stopped);
      navigator.didStopUserGesture();
    };
    animation.addStatusListener(stopped);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
