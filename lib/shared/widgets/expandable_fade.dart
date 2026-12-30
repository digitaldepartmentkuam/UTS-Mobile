import 'package:material_ui/material_ui.dart';

/// The part of a card that opens and closes; [child] keeps its state while closed.
class ExpandableFade extends StatelessWidget {
  const ExpandableFade({
    super.key,
    required this.expanded,
    required this.child,
  });

  final bool expanded;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Not a fade of no length: the AnimatedSize inside it would end while it is being
    // laid out, which is an error.
    if (MediaQuery.disableAnimationsOf(context)) {
      return Visibility(visible: expanded, maintainState: true, child: child);
    }
    return AnimatedCrossFade(
      firstChild: child,
      secondChild: const SizedBox(width: double.infinity),
      crossFadeState: expanded
          ? CrossFadeState.showFirst
          : CrossFadeState.showSecond,
      duration: const Duration(milliseconds: 220),
      sizeCurve: Curves.easeInOut,
    );
  }
}
