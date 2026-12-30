import 'package:material_ui/material_ui.dart';

/// Separates expansion state (bool) from descendant scroll offsets (double).
/// Unkeyed scrollables such as SelectableText otherwise inherit the tile's
/// PageStorageKey and try to restore its expansion flag as a scroll offset.
class AppExpansionTile extends StatefulWidget {
  const AppExpansionTile({
    super.key,
    required this.title,
    this.children = const [],
    this.leading,
    this.subtitle,
    this.initiallyExpanded = false,
    this.visualDensity,
    this.shape = const Border(),
    this.collapsedShape = const Border(),
    this.tilePadding,
    this.childrenPadding,
    this.iconColor,
    this.collapsedIconColor,
    this.expandedCrossAxisAlignment,
    this.expansionAnimationStyle,
  });

  final Widget title;
  final List<Widget> children;
  final Widget? leading, subtitle;
  final bool initiallyExpanded;
  final VisualDensity? visualDensity;
  final ShapeBorder shape, collapsedShape;
  final EdgeInsetsGeometry? tilePadding, childrenPadding;
  final Color? iconColor, collapsedIconColor;
  final CrossAxisAlignment? expandedCrossAxisAlignment;
  final AnimationStyle? expansionAnimationStyle;

  @override
  State<AppExpansionTile> createState() => _AppExpansionTileState();
}

class _AppExpansionTileState extends State<AppExpansionTile> {
  // Owned by the tile, so body disposal does not discard keyed scroll offsets
  // or the expansion state of nested tiles.
  final _bodyStorage = PageStorageBucket();

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: widget.title,
    leading: widget.leading,
    subtitle: widget.subtitle,
    initiallyExpanded: widget.initiallyExpanded,
    visualDensity: widget.visualDensity,
    shape: widget.shape,
    collapsedShape: widget.collapsedShape,
    tilePadding: widget.tilePadding,
    childrenPadding: widget.childrenPadding,
    iconColor: widget.iconColor,
    collapsedIconColor: widget.collapsedIconColor,
    expandedCrossAxisAlignment: widget.expandedCrossAxisAlignment,
    expansionAnimationStyle: widget.expansionAnimationStyle,
    children: [
      PageStorage(
        bucket: _bodyStorage,
        child: Column(
          crossAxisAlignment:
              widget.expandedCrossAxisAlignment ?? CrossAxisAlignment.center,
          children: widget.children,
        ),
      ),
    ],
  );
}
