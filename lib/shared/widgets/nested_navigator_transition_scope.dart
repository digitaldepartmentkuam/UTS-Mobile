// Use the Material transition builders already used by the app's routes.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Gives an outer route priority over predictive gestures in its child navigator.
class NestedNavigatorTransitionScope extends StatelessWidget {
  const NestedNavigatorTransitionScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCurrent = ModalRoute.isCurrentOf(context) ?? true;
    final builders = theme.pageTransitionsTheme.builders;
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
