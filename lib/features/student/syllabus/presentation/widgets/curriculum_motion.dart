part of '../curriculum_screen.dart';

const _cardExpansionDuration = Duration(milliseconds: 250);
const _arrowRotationDuration = Duration(milliseconds: 200);
const _semesterTransitionDuration = Duration(milliseconds: 200);

class _CurriculumSize extends StatelessWidget {
  const _CurriculumSize({required this.duration, required this.child});

  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      alignment: Alignment.topCenter,
      duration: duration,
      curve: Curves.easeInOut,
      child: child,
    );
  }
}

class _CurriculumArrow extends StatelessWidget {
  const _CurriculumArrow({required this.expanded, required this.color});

  final bool expanded;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      Icons.keyboard_arrow_down_rounded,
      size: 24,
      color: color,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return RotatedBox(quarterTurns: expanded ? 2 : 0, child: icon);
    }
    return AnimatedRotation(
      turns: expanded ? 0.5 : 0,
      duration: _arrowRotationDuration,
      curve: Curves.easeInOut,
      child: icon,
    );
  }
}

class _CurriculumReveal extends StatelessWidget {
  const _CurriculumReveal({required this.expanded, required this.child});

  final bool expanded;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return expanded ? child : const SizedBox.shrink();
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(end: expanded ? 1 : 0),
      duration: _cardExpansionDuration,
      curve: Curves.easeInOut,
      builder: (context, factor, child) {
        if (factor == 0) return const SizedBox.shrink();
        return ClipRect(
          child: Align(
            alignment: Alignment.topLeft,
            heightFactor: factor,
            child: child,
          ),
        );
      },
      child: ExcludeFocus(
        excluding: !expanded,
        child: ExcludeSemantics(
          excluding: !expanded,
          child: IgnorePointer(ignoring: !expanded, child: child),
        ),
      ),
    );
  }
}
