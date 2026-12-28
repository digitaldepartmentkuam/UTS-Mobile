import 'package:flutter/material.dart';

/// Removes the Android overscroll stretch.
///
/// The stretch paints the scroll view into a separate transparent layer. Glass
/// cards inside it (BackdropFilter) then lose the page background they blur, so
/// they change colour while the list is pulled past its edge.
/// Pull-to-refresh does not depend on this effect.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
