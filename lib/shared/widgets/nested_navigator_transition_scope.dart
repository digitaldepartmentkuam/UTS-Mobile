// Use the Material transition builders already used by the app's routes.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'swipe_back_page_transitions_builder.dart';

/// Gives an outer route priority over predictive gestures in its child navigator.
class NestedNavigatorTransitionScope extends StatelessWidget {
  const NestedNavigatorTransitionScope({
    super.key,
    required this.child,
    this.swipeBack = false,
  });

  /// Android pages slide and follow the finger back, as they do on iOS.
  final bool swipeBack;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCurrent = ModalRoute.isCurrentOf(context) ?? true;
    final builders = theme.pageTransitionsTheme.builders;
    if (swipeBack && theme.platform == TargetPlatform.android) {
      return Theme(
        data: theme.copyWith(
          pageTransitionsTheme: PageTransitionsTheme(
            builders: {
              ...builders,
              // Constants: a new instance would be a new theme for every page below.
              TargetPlatform.android: isCurrent
                  ? const SwipeBackPageTransitionsBuilder()
                  : const SwipeBackPageTransitionsBuilder(enabled: false),
            },
          ),
        ),
        child: child,
      );
    }
    // A child route can still be current in its own navigator under a root modal.
    final coveredPredictiveRoute =
        !isCurrent &&
        theme.platform == TargetPlatform.android &&
        builders[TargetPlatform.android]
            is PredictiveBackPageTransitionsBuilder;
    return Theme(
      data: coveredPredictiveRoute
          ? theme.copyWith(
              pageTransitionsTheme: PageTransitionsTheme(
                builders: {
                  ...builders,
                  TargetPlatform.android:
                      const FadeForwardsPageTransitionsBuilder(),
                },
              ),
            )
          : theme,
      child: child,
    );
  }
}
